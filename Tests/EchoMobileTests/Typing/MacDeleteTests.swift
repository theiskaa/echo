import Testing

@testable import EchoMobile

struct MacDeleteTests {
  @Test(
    "as many Deletes take a text as a Mac's text view took: one a character, or one a mark in Thai, Hindi and Arabic",
    arguments: [
      ("Tiếng Việt", 10), ("안녕하세요", 5), ("👨‍👩‍👧", 1), ("👍🏽", 1), ("สวัสดีครับ", 10), ("नमस्ते", 6), ("مَرْحَبًا", 9),
    ]
  )
  func takes(text: String, deletes: Int) {
    #expect(MacDelete.count(text) == deletes)
    #expect(!MacDelete.left(of: text, after: deletes - 1).isEmpty)
    #expect(MacDelete.left(of: text, after: deletes).isEmpty)
  }
}
