#include <PageEstimate.h>
#include <gtest/gtest.h>

using pageEstimate::isChapterFile;
using pageEstimate::pagesForBook;

TEST(PageEstimate, CountsOnlyChapterFiles) {
  EXPECT_TRUE(isChapterFile("OEBPS/ch1.xhtml"));
  EXPECT_TRUE(isChapterFile("text/part0001.HTML"));
  EXPECT_TRUE(isChapterFile("ch1.htm"));
  EXPECT_TRUE(isChapterFile("OEBPS/chapter01.xml"));
  EXPECT_FALSE(isChapterFile("META-INF/container.xml"));
  EXPECT_FALSE(isChapterFile("OEBPS/content.opf"));
  EXPECT_FALSE(isChapterFile("OEBPS/toc.ncx"));
  EXPECT_FALSE(isChapterFile("OEBPS/cover.jpg"));
}

TEST(PageEstimate, RoundsToTwoSignificantDigits) {
  // 14 pt at 1.2 spacing on a 470x760 text area holds about 700 bytes a page.
  EXPECT_EQ(pagesForBook(700 * 8, 470, 760, 14, 1.2f), 8);
  EXPECT_EQ(pagesForBook(700 * 43, 470, 760, 14, 1.2f), 43);
  EXPECT_EQ(pagesForBook(700 * 384, 470, 760, 14, 1.2f), 380);
  EXPECT_EQ(pagesForBook(700 * 1559, 470, 760, 14, 1.2f), 1600);
}

TEST(PageEstimate, FollowsReaderSettings) {
  const int normal = pagesForBook(500000, 470, 760, 14, 1.2f);
  EXPECT_LT(pagesForBook(500000, 470, 760, 12, 1.2f), normal);
  EXPECT_GT(pagesForBook(500000, 470, 760, 18, 1.2f), normal);
  EXPECT_GT(pagesForBook(500000, 470, 760, 14, 1.6f), normal);
  EXPECT_GT(pagesForBook(500000, 400, 700, 14, 1.2f), normal);
}

TEST(PageEstimate, HandlesMissingAndExtremeInput) {
  EXPECT_EQ(pagesForBook(0, 470, 760, 14, 1.2f), 0);
  EXPECT_EQ(pagesForBook(1000, 0, 760, 14, 1.2f), 0);
  EXPECT_EQ(pagesForBook(1000, 470, -5, 14, 1.2f), 0);
  EXPECT_EQ(pagesForBook(1000, 470, 760, 0, 1.2f), 0);
  EXPECT_EQ(pagesForBook(1, 470, 760, 14, 1.2f), 1);
  EXPECT_EQ(pagesForBook(UINT64_MAX, 470, 760, 14, 1.2f), 99000);
}
