#if os(macOS)
  import AppKit
  import EchoTestClock
  import SwiftUI
  import Testing

  @testable import EchoUI

  @Suite(.timeLimit(.minutes(1)))
  @MainActor
  struct KeysSettleTests {
    @Test("a key that comes in Take Control's place takes a finger only after a moment, so a double tap presses none")
    func keysSettle() async {
      let clock = ManualClock()
      let feed = KeyRowPressFeed()
      let (changes, tell) = AsyncStream.makeStream(of: Bool.self)
      var settling = changes.makeAsyncIterator()
      let place = { (watching: Bool) in
        Place(watching: watching, feed: feed, wait: .keysSettle(on: clock)) { tell.yield($0) }
      }
      let hosting = NSHostingView(rootView: place(true))
      hosting.frame = CGRect(x: 0, y: 0, width: Place.side, height: Place.side)
      // Never shown: SwiftUI still updates what it draws in it.
      let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: true)
      window.isReleasedWhenClosed = false
      window.contentView = hosting
      hosting.layoutSubtreeIfNeeded()
      let finger = CGPoint(x: Place.side / 2, y: Place.side / 2)
      hosting.rootView = place(false)
      hosting.layoutSubtreeIfNeeded()
      #expect(await settling.next() == true)
      #expect(!feed.takes(finger))
      await clock.untilSleeping()
      clock.advance(by: KeyRowLayout.settle)
      #expect(await settling.next() == false)
      #expect(feed.takes(finger))
      window.close()
    }
  }

  // Take Control's place with one key of the row, pressed as a finger lands on it, telling whether the keys settle.
  private struct Place: View {
    static let side: CGFloat = 44
    let watching: Bool
    let feed: KeyRowPressFeed
    let wait: Wait
    let tell: (Bool) -> Void

    var body: some View {
      Group {
        if watching {
          Color.clear
        } else {
          Key(tell: tell)
            .modifier(KeyRowPressing(feed: feed, cap: PreviewStates.keyRowCap(.escape), takesBack: false) { _ in })
        }
      }
      .frame(width: Self.side, height: Self.side)
      .modifier(KeysSettle(watching: watching, wait: wait))
    }
  }

  private struct Key: View {
    let tell: (Bool) -> Void
    @Environment(\.keysSettle) private var settles

    var body: some View {
      Color.clear
        .onChange(of: settles) { _, settles in
          tell(settles)
        }
    }
  }
#endif
