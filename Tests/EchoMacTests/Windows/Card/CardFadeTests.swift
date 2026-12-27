import AppKit
import EchoTestSupport
import Testing

@testable import EchoMac

@MainActor
struct CardFadeTests {
  // A card's window that is up as far as anyone asks, though never on the screen: its alpha reads 1, as it does for a
  // moment after a fade begins, and what each fade goes to is kept.
  private final class UpWindow: NSWindow {
    var asked: [CGFloat] = []

    override var isVisible: Bool {
      true
    }

    override var alphaValue: CGFloat {
      get { 1 }
      set { asked.append(newValue) }
    }

    override func animator() -> Self {
      self
    }

    override func orderFrontRegardless() {}
    override func orderOut(_ sender: Any?) {}
  }

  private let window = UpWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: true)

  @Test("a card shown again in the moment it starts to fade out comes back")
  func shownAsItLeaves() {
    let fade = CardFade(window)
    fade.hide()
    fade.show()
    #expect(window.asked == [0, 1])
  }

  @Test("a card shown again in the moment it starts to change comes back")
  func shownAsItChanges() {
    let fade = CardFade(window)
    fade.swap {}
    fade.show()
    #expect(window.asked == [0, 1])
  }

  @Test("a card that is up and stays isn't faded in again")
  func shownWhileUp() {
    let fade = CardFade(window)
    fade.show()
    #expect(window.asked.isEmpty)
  }
}
