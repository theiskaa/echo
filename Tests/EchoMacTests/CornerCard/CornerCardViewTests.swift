import AppKit
import EchoTestSupport
import EchoUI
import Testing

@testable import EchoMac

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct CornerCardViewTests {
  @Test("the card fills its bounds exactly after its frame is set to fractional sizes, and takes no click while empty")
  func resizing() throws {
    let card = CornerCardView()
    let hosted = try #require(card.subviews.first)
    for (width, height) in [(245.0, 36.0), (300, 36), (243.2, 36.4), (298.2, 36.4), (250, 48)] {
      card.frame = CGRect(x: 1120 - width, y: 12, width: width, height: height)
      card.layoutSubtreeIfNeeded()
    }
    #expect(hosted.frame == card.bounds)
    #expect(card.hitTest(CGPoint(x: card.frame.midX, y: card.frame.midY)) == nil)
  }

  @Test("an empty corner hides once its card has faded, so nothing of it takes the pointer, and shows with a card")
  func hidesWhenEmpty() async {
    let (fades, fade) = AsyncStream<Void>.makeStream()
    let corner = CornerCardView { _ in
      for await _ in fades { return }
    }
    #expect(corner.isHidden)
    corner.show(CornerCardState(line: "Echo 1.2.0", mark: .offered), primary: {}, cancel: {})
    #expect(!corner.isHidden)
    corner.show(nil, primary: {}, cancel: {})
    #expect(!corner.isHidden)
    fade.yield()
    await eventually { corner.isHidden }
    corner.show(CornerCardState(line: "Echo 1.2.0", mark: .offered), primary: {}, cancel: {})
    #expect(!corner.isHidden)
    fade.finish()
  }

  @Test("a card shown just as the empty corner's fade ran out stays in sight")
  func shownAsTheFadeRanOut() async {
    let pauses = HeldPauses()
    // Each fade whose time passed, told in the turn the corner takes it up again.
    let faded = Told<Duration>()
    let corner = CornerCardView { [pauses, faded] time in
      try await pauses.pause(time)
      faded.record(time)
    }
    defer { pauses.cancelAll() }
    let card = CornerCardState(line: "Echo 1.2.0", mark: .offered)
    corner.show(card, primary: {}, cancel: {})
    corner.show(nil, primary: {}, cancel: {})
    await pauses.asked(for: CornerCardView.faded)
    // The fade's time runs out, and a card shows before the wait that ran out takes its turn.
    pauses.end(CornerCardView.faded)
    corner.show(card, primary: {}, cancel: {})
    await faded.until { [faded] in !faded.all.isEmpty }
    #expect(!corner.isHidden)
  }
}
