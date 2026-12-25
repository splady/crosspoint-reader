#pragma once

#include <EpdFontData.h>
#include <FsHelpers.h>

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <string_view>

namespace pageEstimate {

// Whether an EPUB archive member holds book text. A few books name chapters .xml.
inline bool isChapterFile(const std::string_view path) {
  return FsHelpers::checkFileExtension(path, ".xhtml") || FsHelpers::checkFileExtension(path, ".html") ||
         FsHelpers::checkFileExtension(path, ".htm") ||
         (FsHelpers::checkFileExtension(path, ".xml") && !path.starts_with("META-INF/"));
}

// Approximate page count from the uncompressed size of the chapter files and the
// reader's text area, rounded to two significant digits. 0 means unknown.
// Font family, word spacing, and images are not modeled. Text in scripts with
// multi-byte letters, such as Cyrillic or Chinese, reads 30-70% high.
inline int pagesForBook(const uint64_t chapterBytes, const int textWidth, const int textHeight, const int pointSize,
                        const float lineCompression) {
  if (chapterBytes == 0 || textWidth <= 0 || textHeight <= 0 || pointSize <= 0 || lineCompression <= 0) return 0;
  // Average chapter bytes, markup included, per em of line width. Measured on 37 English
  // books in Noto Sans at 14 pt, 1.2 line spacing, and a 470x760 text area.
  constexpr float BYTES_PER_EM = 2.0f;
  const float em = pointSize * FONT_RASTER_DPI / 72.0f;
  const float bytesPerPage = BYTES_PER_EM * (textWidth / em) * (textHeight / (em * lineCompression));
  const float raw = std::clamp(static_cast<float>(chapterBytes) / bytesPerPage, 1.0f, 99000.0f);
  int step = 1;
  while (raw / step >= 99.5f) step *= 10;
  return static_cast<int>(std::lround(raw / step)) * step;
}

}  // namespace pageEstimate
