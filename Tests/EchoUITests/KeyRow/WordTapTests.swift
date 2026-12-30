#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import EchoUI

  /// Taps on words as they stand on the screen, found by where they drew.
  @MainActor
  struct WordTapTests {
    private let size = CGSize(width: 300, height: 260)

    // What was told, across the views' closures.
    private final class Told<Event> {
      var events: [Event] = []
    }

    @Test(
      "a tap on the card tells the word under it, the newest too once the first ones have gone, and beside them none"
    )
    func card() throws {
      for talk in [PreviewStates.talkWords, PreviewStates.talkLong] {
        let told = Told<KeyRowEvent>()
        let card = TalkTranscript(talk: talk, look: .card(lines: 3)) { told.events.append($0) }
        try tap(everywhereIn: card)
        let letters = told.events.compactMap { if case .fixWord(let letter?) = $0 { letter } else { nil } }
        #expect(letters.count == told.events.count)
        // Not every point is on a letter, but every line is met, the last one's end as well.
        #expect(letters.count < points.count && letters.count > 20)
        #expect(try #require(letters.max()) > talk.said.count - 8)
        #expect(try #require(letters.min()) < 8 || talk == PreviewStates.talkLong)
      }
    }

    @Test("before any word is heard a tap on the card tells nothing")
    func nothingHeard() throws {
      let told = Told<KeyRowEvent>()
      try tap(
        everywhereIn: TalkTranscript(talk: PreviewStates.talkListening, look: .card(lines: 3)) {
          told.events.append($0)
        }
      )
      #expect(told.events.isEmpty)
    }

    @Test("on the pad the words are found by where they stand in the window, and no longer once they are gone")
    func pad() throws {
      let touch = TalkTouch()
      let pad = { (talk: TalkState) in
        TalkTranscript(talk: talk, look: .pad)
          .environment(\.talkTouch, touch)
      }
      // The first word stands in from the pad's corner by its padding.
      let first = CGPoint(x: TalkLayout.padding + 4, y: TalkLayout.padding + 14)
      try window(pad(PreviewStates.talkWords)) { window, show in
        #expect(touch.letter(at: first) == 0)
        #expect(touch.letter(at: CGPoint(x: first.x, y: 4)) == nil)
        show(pad(PreviewStates.talkListening))
        #expect(touch.letter(at: first) == nil)
        show(pad(PreviewStates.talkWords))
        #expect(touch.letter(at: first) == 0)
        show(nil)
        #expect(touch.words == nil)
      }
    }

    @Test("a tap in the typing row's field tells the letter it is on, and past the words none")
    func field() throws {
      let told = Told<TypingStripEvent>()
      let field = TypingField(state: PreviewStates.stripFixingLong, text: 16) { told.events.append($0) }
      try tap(everywhereIn: field)
      let letters = told.events.compactMap { if case .tapped(let letter) = $0 { letter } else { nil } }
      // The word being fixed is early in the text, so what shows is its start, not its end.
      let word = try #require(PreviewStates.stripFixingLong.selected)
      #expect(letters.contains { word.contains($0) })
      #expect(!letters.contains { $0 > PreviewStates.stripFixingLong.waiting.count / 2 })
    }

    // A grid over the view, fine enough to meet each word.
    private var points: [CGPoint] {
      let across = Array(stride(from: 6, to: size.width, by: 12))
      return stride(from: 6, to: size.height, by: 12)
        .flatMap { y in across.map { CGPoint(x: $0, y: y) } }
    }

    private func tap(everywhereIn view: some View) throws {
      try window(view) { window, _ in
        for point in points {
          try send(.leftMouseDown, at: point, in: window)
          try send(.leftMouseUp, at: point, in: window)
        }
      }
    }

    // In a window far off every screen, as SwiftUI hears a touch only in one that is up. `body` is given the window,
    // and what shows another view in it, or none.
    private func window<Shown: View>(
      _ view: Shown,
      _ body: (NSWindow, (Shown?) -> Void) throws -> Void
    ) throws {
      let window = NSWindow(
        contentRect: NSRect(origin: CGPoint(x: -20_000, y: -20_000), size: size),
        styleMask: [.borderless],
        backing: .buffered,
        defer: false
      )
      let room = { (view: Shown?) in view.frame(width: size.width, height: size.height) }
      let hosting = NSHostingView(rootView: room(view))
      window.isReleasedWhenClosed = false
      window.contentView = hosting
      window.orderBack(nil)
      defer { window.close() }
      settle(window)
      try body(window) { view in
        hosting.rootView = room(view)
        settle(window)
      }
    }

    private func send(_ type: NSEvent.EventType, at point: CGPoint, in window: NSWindow) throws {
      let event = NSEvent.mouseEvent(
        with: type,
        location: CGPoint(x: point.x, y: size.height - point.y),
        modifierFlags: [],
        timestamp: .zero,
        windowNumber: window.windowNumber,
        context: nil,
        eventNumber: 0,
        clickCount: 1,
        pressure: 1
      )
      window.sendEvent(try #require(event))
      settle(window)
    }

    private func settle(_ window: NSWindow) {
      window.contentView?.needsLayout = true
      window.contentView?.layoutSubtreeIfNeeded()
    }
  }
#endif
