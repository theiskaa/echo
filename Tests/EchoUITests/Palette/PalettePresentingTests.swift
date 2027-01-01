#if os(macOS)
  import AppKit
  import EchoModel
  import EchoTestClock
  import SwiftUI
  import Testing

  @testable import EchoUI

  @Suite(.timeLimit(.minutes(1)))
  @MainActor
  struct PalettePresentingTests {
    @Test("a palette comes into sight as it opens, and the keys that bring the on-screen keyboard go to it after")
    func comesAtOnce() async {
      let clock = ManualClock()
      let (changes, tell) = AsyncStream.makeStream(of: Bool.self)
      var risen = changes.makeAsyncIterator()
      var state = PreviewStates.paletteWatching
      state.softKeyboard = true
      let hosting = NSHostingView(rootView: Room(state: state, keysAfter: .paletteKeys(on: clock)) { tell.yield($0) })
      hosting.frame = CGRect(x: 0, y: 0, width: 402, height: 874)
      // Never shown: SwiftUI still updates what it draws in it.
      let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: true)
      window.isReleasedWhenClosed = false
      window.contentView = hosting
      hosting.layoutSubtreeIfNeeded()
      #expect(await risen.next() == false)
      #expect(await risen.next() == true)
      await clock.untilSleeping()
      #expect(clock.sleeping == 1)
      clock.advance(by: Motion.paletteKeysAfter)
      #expect(clock.sleeping == 0)
      window.close()
    }

    @Test("the page keeps the room its keyboard had as the palette opened, whatever keyboard comes for the palette")
    func pageKeyboard() {
      for room: CGFloat in [.zero, 301] {
        var kept: [CGFloat?] = []
        let view = Room(state: PreviewStates.paletteWatching, keysAfter: .paletteKeys(on: ManualClock())) { _ in
        } keeps: {
          kept.append($0)
        }
        let rooms = [room, 328].map { view.environment(\.keyboardRoom, $0) }
        _ = UnseenWindow.drawings(rooms, size: CGSize(width: 402, height: 874))
        #expect(kept.last == room)
      }
    }

    @Test("once the palette is gone the page waits for its keyboard only so long, then gives up the room")
    func keyboardStaysAway() async {
      let clock = ManualClock()
      let (rooms, tell) = AsyncStream.makeStream(of: CGFloat?.self)
      var kept = rooms.makeAsyncIterator()
      func room(_ state: PaletteState?) -> some View {
        Room(state: state, keysAfter: .paletteKeys(on: clock), keyboardBack: .pageKeyboard(on: clock)) { _ in
        } keeps: {
          tell.yield($0)
        }
        .environment(\.keyboardRoom, 301)
      }
      let hosting = NSHostingView(rootView: room(PreviewStates.paletteWatching))
      hosting.frame = CGRect(x: 0, y: 0, width: 402, height: 874)
      // Never shown: SwiftUI still updates what it draws in it.
      let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: true)
      window.isReleasedWhenClosed = false
      window.contentView = hosting
      hosting.layoutSubtreeIfNeeded()
      #expect(await kept.next() == .some(nil))
      #expect(await kept.next() == 301)
      hosting.rootView = room(nil)
      await clock.untilSleeping()
      clock.advance(by: Motion.pageKeyboardWithin)
      #expect(await kept.next() == .some(nil))
      window.close()
    }
  }

  // A window with the palette open over it, telling whether that is in sight, and the room the page keeps for its
  // keyboard.
  private struct Room: View {
    let state: PaletteState?
    let keysAfter: Wait
    var keyboardBack = Wait.pageKeyboard()
    let tell: (Bool) -> Void
    var keeps: (CGFloat?) -> Void = { _ in }
    @State private var risen = false
    @State private var pageKeyboard: CGFloat?

    var body: some View {
      Color.clear
        .modifier(
          PalettePresenting(
            state: state,
            risen: $risen,
            pageKeyboard: $pageKeyboard,
            keysAfter: keysAfter,
            keyboardBack: keyboardBack
          ) { _ in }
        )
        .onChange(of: risen, initial: true) { _, risen in
          tell(risen)
        }
        .onChange(of: pageKeyboard, initial: true) { _, kept in
          keeps(kept)
        }
    }
  }
#endif
