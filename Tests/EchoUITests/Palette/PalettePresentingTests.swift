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
    @Test("a palette whose keyboard never comes stands unseen for its whole wait, then comes into sight alone")
    func comesAlone() async {
      let clock = ManualClock()
      let (changes, tell) = AsyncStream.makeStream(of: Bool.self)
      var risen = changes.makeAsyncIterator()
      var state = PreviewStates.paletteWatching
      state.softKeyboard = true
      let hosting = NSHostingView(rootView: Room(state: state, wait: .paletteKeyboard(on: clock)) { tell.yield($0) })
      hosting.frame = CGRect(x: 0, y: 0, width: 402, height: 874)
      // Never shown: SwiftUI still updates what it draws in it.
      let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: true)
      window.isReleasedWhenClosed = false
      window.contentView = hosting
      hosting.layoutSubtreeIfNeeded()
      #expect(await risen.next() == false)
      await clock.untilSleeping()
      clock.advance(by: Motion.paletteKeyboardWait - .milliseconds(1))
      #expect(clock.sleeping == 1)
      clock.advance(by: .milliseconds(1))
      #expect(await risen.next() == true)
      window.close()
    }
  }

  // A window with the palette open over it, telling whether that is in sight.
  private struct Room: View {
    let state: PaletteState
    let wait: Wait
    let tell: (Bool) -> Void
    @State private var risen = false

    var body: some View {
      Color.clear
        .modifier(PalettePresenting(state: state, risen: $risen, wait: wait) { _ in })
        .onChange(of: risen, initial: true) { _, risen in
          tell(risen)
        }
    }
  }
#endif
