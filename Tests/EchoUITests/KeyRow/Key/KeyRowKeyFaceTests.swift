#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import EchoUI

  @Suite(.timeLimit(.minutes(1)))
  @MainActor
  struct KeyRowKeyFaceTests {
    @Test("a key that goes with no finger on it sends nothing, as a finger may hold it where it stands by then")
    func goesUntouched() async {
      let (going, tell) = AsyncStream.makeStream(of: Void.self)
      var gone = going.makeAsyncIterator()
      var sent: [KeyRowEvent] = []
      let place = { (shows: Bool) in
        Place(shows: shows, send: { sent.append($0) }, gone: { tell.yield() })
      }
      let hosting = NSHostingView(rootView: place(true))
      hosting.frame = CGRect(x: 0, y: 0, width: Place.side * 2, height: Place.side)
      // Never shown: SwiftUI still updates what it draws in it.
      let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: true)
      window.isReleasedWhenClosed = false
      window.contentView = hosting
      hosting.layoutSubtreeIfNeeded()
      hosting.rootView = place(false)
      hosting.layoutSubtreeIfNeeded()
      // The row tells that it went before its keys do, all in one turn, so what they sent is there as this goes on.
      await gone.next()
      #expect(sent.isEmpty)
      window.close()
    }

    @Test("a command's key only tells the landing until the finger lifts, and one the finger slid off sends nothing")
    func commandAtTheLift() {
      let feed = KeyRowPressFeed()
      var sent: [KeyRowEvent] = []
      let undo = KeyRowKey.macCommand(.undo)
      let face = KeyRowKeyFace(
        cap: PreviewStates.keyRowCap(undo),
        width: Place.side,
        height: Place.side,
        panel: false
      ) { sent.append($0) }
      let hosting = NSHostingView(rootView: face.environment(\.keyRowPressFeed, feed))
      hosting.frame = CGRect(x: 0, y: 0, width: Place.side, height: Place.side)
      hosting.layoutSubtreeIfNeeded()
      let middle = CGPoint(x: Place.side / 2, y: Place.side / 2)
      feed.land(1, at: middle)
      #expect(sent == [.landed(undo)])
      feed.lift(1)
      #expect(sent == [.landed(undo), .press(undo), .lift(undo), .cancel(undo)])
      sent = []
      feed.land(2, at: middle)
      feed.move(2, to: CGPoint(x: middle.x, y: middle.y + Place.side * 10))
      feed.lift(2)
      #expect(sent == [.landed(undo), .cancel(undo)])
    }
  }

  // A key and the arrows' joystick, which go together, and what tells that they went.
  private struct Place: View {
    static let side: CGFloat = 44
    let shows: Bool
    let send: (KeyRowEvent) -> Void
    let gone: () -> Void

    var body: some View {
      Group {
        if shows {
          HStack(spacing: .zero) {
            KeyRowKeyFace(
              cap: PreviewStates.keyRowCap(.shift),
              width: Self.side,
              height: Self.side,
              panel: false,
              send: send
            )
            ArrowJoystickFace(
              cap: PreviewStates.keyRowCap(.arrows),
              width: Self.side,
              height: Self.side,
              lit: nil,
              count: 0,
              send: send
            )
          }
          .onDisappear(perform: gone)
        }
      }
      .frame(width: Self.side * 2, height: Self.side)
    }
  }
#endif
