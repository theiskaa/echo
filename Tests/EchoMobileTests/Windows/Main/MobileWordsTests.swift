import CoreGraphics
import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

@MainActor
struct MobileWordsTests {
  // Every sentence the window and Settings on iOS say differently for the device in hand.
  private let sentences: [(Here) -> String] = [
    { MobileWords.keyUnreadable($0) },
    { MobileWords.ownName($0) },
    { MobileWords.seesAs("Studio", here: $0) },
    { MobileWords.sheetAsks($0) },
    { MobileWords.cameraRestricted($0) },
    { MobileWords.forgetDetail("Studio", here: $0) },
  ]

  @Test("every sentence that names an iPad has an iPhone's, the same but for the device and its system, never a Mac")
  func iPhoneHasItsOwn() {
    for sentence in sentences {
      let said = sentence(.iPhone)
      let iPad = sentence(.iPad)
        .replacing("iPadOS", with: "iOS")
        .replacing("iPad", with: "iPhone")
      #expect(said == iPad)
      #expect(!said.localizedCaseInsensitiveContains("this Mac"))
    }
  }

  @Test("each sentence says the iPad's words exactly, and on a Mac, which never shows them, says the same")
  func iPadWords() {
    let iPad = [
      "Echo couldn’t read or make this iPad’s key. Restart this iPad, then open Echo again.",
      "This iPad’s name",
      "Studio will see this iPad as",
      "The sheet that showed the code now asks to allow this iPad. No numbers to compare.",
      "The camera is off on this iPad.",
      "To open it again, pair again while you’re near it. On Studio, remove this iPad too.",
    ]
    #expect(sentences.map { $0(.iPad) } == iPad)
    #expect(sentences.map { $0(.mac) } == iPad)
  }

  @Test("the scan sheet says to share the Mac and what to choose there, in bold and never broken across lines")
  func scanAim() throws {
    let aim = MobileWords.scanAim
    let share = "Share this Mac".inSentence
    let pair = "Pair iPhone or iPad".inSentence
    let said = "On the device you want to see, open Echo’s menu, turn on \(share) and choose \(pair)."
    #expect(String(aim.characters) == said)
    for name in ["Echo’s menu", share, pair] {
      let place = try #require(aim.range(of: name))
      #expect(aim[place].inlinePresentationIntent == .stronglyEmphasized)
    }
  }

  @Test("photos the picker hands over are counted in words, one and several, with no markup")
  func photos() {
    #expect(MobileWords.photos(1) == "1 photo")
    #expect(MobileWords.photos(3) == "3 photos")
  }
}
