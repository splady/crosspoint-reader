#!/usr/bin/env bash
# Runs inside the container: source tar on stdin, firmware and logs in /out.
# The tests and the firmware build run side by side, as in the cloud workflow.
set -euo pipefail

version="$CROSSPOINT_PERSONAL_VERSION"
jobs="${BUILD_JOBS:-5}"
tar xf - -C /work

run_tests() {
  cmake -S test -B build/test -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache
  cmake --build build/test -j "$jobs"
  ctest --test-dir build/test --output-on-failure -j "$jobs"
}

build_firmware() {
  pio pkg install -e x4pro-personal
  uv pip install --python "$PLATFORMIO_CORE_DIR/penv/bin/python" "pioarduino==6.1.19"
  pio run -e x4pro-personal -j "$jobs"
}

# `set -e` is ignored in a function called from a condition, so use subshells.
(set -e; SECONDS=0; run_tests; echo "tests took ${SECONDS}s") >/out/tests.log 2>&1 &
tests=$!
(set -e; SECONDS=0; build_firmware; echo "firmware took ${SECONDS}s") >/out/firmware.log 2>&1 &
firmware=$!

failed=0
wait "$tests" || { failed=1; echo "Tests FAILED:"; tail -40 /out/tests.log; }
wait "$firmware" || { failed=1; echo "Firmware build FAILED:"; tail -40 /out/firmware.log; }
[[ "$failed" == 0 ]] || exit 1
grep -E 'tests passed|took ' /out/tests.log
grep -E '^(RAM|Flash):|took ' /out/firmware.log

# A bad image needs a USB flash to recover, so check it before it can be published.
image=.pio/build/x4pro-personal/firmware.bin
"$PLATFORMIO_CORE_DIR/penv/bin/python" -m esptool --chip esp32s3 image-info "$image" >/out/image.log 2>&1 ||
  { echo "The firmware image is not valid:"; tail -20 /out/image.log; exit 1; }
if grep -qiE '(checksum|hash).*invalid' /out/image.log; then
  echo "The firmware image has a bad checksum:"; tail -20 /out/image.log; exit 1
fi
size="$(stat -c %s "$image")"
slot="$(($(awk -F, '$1 == "app0" { gsub(/ /, "", $5); print $5 }' partitions.csv)))"
((size <= slot)) || { echo "Firmware is $size bytes; the update slot holds $slot."; exit 1; }
grep -qaF "$version" "$image" || { echo "Version $version is missing from the firmware."; exit 1; }

cp "$image" "/out/crosspoint-${version}-x4pro.bin"
echo "Built crosspoint-${version}-x4pro.bin ($size of $slot bytes)"
