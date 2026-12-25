#!/usr/bin/env bash
# Build the personal X4 Pro firmware on this machine and publish it as the update
# the device finds under Check for Updates. Needs only Docker, git and gh.
#
#   ./scripts/publish_local.sh            dry run: test and build HEAD, publish nothing
#   ./scripts/publish_local.sh --publish  also push HEAD to `personal` and release it
#
# The version tag is pushed together with the branch, and the cloud workflow skips
# a commit that already has one. Without Docker, push to `personal` instead and
# GitHub tests, builds and publishes it.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

REPO="splady/crosspoint-reader"
URL="https://github.com/${REPO}.git"
IMAGE="crosspoint-personal-build"
VOLUME="crosspoint-personal-cache"

publish=false
case "${1:-}" in
  "") ;;
  --publish) publish=true ;;
  *) echo "Usage: ./scripts/publish_local.sh [--publish]" >&2; exit 2 ;;
esac

die() { echo "$*" >&2; exit 1; }

# HEAD must contain everything on `personal`, or the push would drop commits.
check_personal() {
  git fetch --quiet "$URL" personal
  git merge-base --is-ancestor FETCH_HEAD HEAD ||
    die "personal has commits that HEAD doesn't. Merge it first: git pull $URL personal"
}

docker info >/dev/null 2>&1 || die "Docker isn't running."
[[ -z "$(git status --porcelain --ignore-submodules=none)" ]] ||
  { $publish && die "Commit or stash your changes first; only a clean commit can be published."
    echo "Note: this dry run includes uncommitted changes."; }
sdk="$(git submodule status --recursive)"
if grep -q '^[-+U]' <<<"$sdk"; then
  die "Submodules don't match this commit. Run: git submodule update --init --recursive"
fi
commit="$(git rev-parse HEAD)"
if $publish; then
  gh auth status >/dev/null 2>&1 || die "Log in to GitHub first: gh auth login"
  check_personal
  published="$(git ls-remote --tags --refs "$URL" 'refs/tags/*-splady' | awk -v c="$commit" '$1 == c { print $2 }')"
  [[ -z "$published" ]] || die "This commit is already published as ${published#refs/tags/}."
fi
version="$(./scripts/personal/next_version.sh "$URL")"

out="$PWD/build/personal/$version"
rm -rf "$out" && mkdir -p "$out"
echo "Testing and building $version from ${commit:0:9} (logs in build/personal/$version)..."
docker build --quiet -t "$IMAGE" scripts/personal >/dev/null
# Send only tracked files, so local overrides and generated files can't get in.
git ls-files -z --recurse-submodules |
  COPYFILE_DISABLE=1 tar --null --format ustar -cf - -T - |
  docker run --rm -i -e CROSSPOINT_PERSONAL_VERSION="$version" -e BUILD_JOBS="${BUILD_JOBS:-5}" \
    -v "$VOLUME:/cache" -v "$out:/out" "$IMAGE"

asset="$out/crosspoint-${version}-x4pro.bin"
if ! $publish; then
  echo "Dry run: nothing was pushed or released. Publish with ./scripts/publish_local.sh --publish"
  exit 0
fi

[[ "$(git rev-parse HEAD)" == "$commit" && -z "$(git status --porcelain --ignore-submodules=none)" ]] ||
  die "The checkout changed during the build. Nothing was published; run this again."
# Atomic: the tag and the branch land together, and neither lands if the version was
# taken or `personal` moved during the build.
git push --atomic "$URL" "$commit:refs/heads/personal" "$commit:refs/tags/$version" ||
  die "Push refused; nothing was published. Fetch personal and run this again."
git log -1 --format=%B "$commit" |
  gh release create "$version" "$asset" --repo "$REPO" --verify-tag --title "$version" --notes-file - --latest ||
  die "Pushed $version, but creating its release failed. Finish it with:
  gh release create $version '$asset' --repo $REPO --verify-tag --title $version --notes '' --latest"
echo "Published $version. The X4 Pro finds it under Check for Updates."
