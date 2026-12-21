import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

/// A ⌘V on a Mac whose copy here can't go: the note over the picture says why, in the other Mac's name.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitPasteTests {
  private let clock = ManualClock()

  @Test(
    "a ⌘V of a copy here that can't go pastes nothing there and says why over the picture",
    .enabled(if: Frame.pictureDecodes)
  )
  func pasteMissedSaysWhy() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let front = try await RecordedFront.paired(over: link)
    let visit = front.openStudio(on: clock)
    try await mac.letInWithPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    front.clipboard.copy(.unusable(.marked))
    let input = try #require(visit.input)
    input.paste(try #require(Key(code: 9, down: true, modifiers: .command)))
    let why = ViewerWords.pasteMissed(.marked, here: .mac, mac: "Studio")
    await eventually { visit.shown?.chrome.note == why }
    #expect(visit.shown?.chrome.note == why)
    #expect(why == "Your copy is private, so nothing was pasted on Studio.")
  }
}
