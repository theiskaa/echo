import CoreGraphics
import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

struct CommandPanelTests {
  // Undo, Redo and Cut side by side, 90 points wide, with a gap of 10 between them.
  private let frames: [MacCommand: CGRect] = [
    .undo: CGRect(x: 0, y: -100, width: 90, height: 70),
    .redo: CGRect(x: 100, y: -100, width: 90, height: 70),
    .cut: CGRect(x: 200, y: -100, width: 90, height: 70),
  ]

  private func opened(following: Bool = true) -> CommandPanel {
    var panel = CommandPanel(commands: [.undo, .redo, .cut], following: following)
    panel.laidOut(frames)
    return panel
  }

  @Test("the command under the finger is the one whose tile holds it, and none in the gap between tiles")
  func under() {
    var panel = opened()
    panel.moved(to: CGPoint(x: 120, y: -60))
    #expect(panel.under == .redo)
    panel.moved(to: CGPoint(x: 95, y: -60))
    #expect(panel.under == nil)
    panel.moved(to: CGPoint(x: 10, y: 20))
    #expect(panel.under == nil)
  }

  @Test("a command the panel doesn't show is never under the finger, wherever its tile was")
  func onlyItsCommands() {
    var panel = CommandPanel(commands: [.undo], following: true)
    panel.laidOut(frames)
    panel.moved(to: CGPoint(x: 120, y: -60))
    #expect(panel.under == nil)
  }

  @Test("the finger's lift picks the command under it and leaves nothing followed")
  func liftPicks() {
    var panel = opened()
    panel.moved(to: CGPoint(x: 250, y: -40))
    #expect(panel.lift() == .cut)
    #expect(!panel.following)
    #expect(panel.under == nil)
    #expect(panel.lift() == nil)
  }

  @Test("a lift on no command picks nothing, and the panel waits for a tap")
  func liftOnNothing() {
    var panel = opened()
    panel.moved(to: CGPoint(x: 50, y: 40))
    #expect(panel.lift() == nil)
    #expect(!panel.following)
  }

  @Test("a finger on its way up from ⌘ never picks Quit App; one that comes back down to it does")
  func quitApp() {
    var panel = CommandPanel(commands: [.undo, .quitApp], following: true)
    let quit = CGPoint(x: 50, y: -10)
    panel.laidOut([
      .undo: CGRect(x: 0, y: -100, width: 90, height: 70), .quitApp: CGRect(x: 0, y: -25, width: 290, height: 24),
    ])
    panel.moved(to: quit)
    #expect(panel.under == nil)
    var early = panel
    #expect(early.lift() == nil)
    panel.moved(to: CGPoint(x: 50, y: -60))
    #expect(panel.under == .undo)
    panel.moved(to: quit)
    #expect(panel.lift() == .quitApp)
  }

  @Test("a finger whose touch the system took picks nothing")
  func lost() {
    var panel = opened()
    panel.moved(to: CGPoint(x: 50, y: -60))
    panel.lost()
    #expect(panel.under == nil)
    #expect(panel.lift() == nil)
  }

  @Test("a panel opened with no finger, as VoiceOver opens it, follows none")
  func noFinger() {
    var panel = opened(following: false)
    panel.moved(to: CGPoint(x: 50, y: -60))
    #expect(panel.under == nil)
    #expect(panel.lift() == nil)
  }

  @Test("a finger told before the panel laid out finds its command once it has")
  func layoutAfterFinger() {
    var panel = CommandPanel(commands: [.undo, .redo, .cut], following: true)
    panel.moved(to: CGPoint(x: 50, y: -60))
    #expect(panel.under == nil)
    panel.laidOut(frames)
    #expect(panel.under == .undo)
  }

  @Test("each command's keys are written as a Mac's menu writes them")
  func written() {
    #expect(MacCommandKeys.written(.undo) == "⌘Z")
    #expect(MacCommandKeys.written(.redo) == "⇧⌘Z")
    #expect(MacCommandKeys.written(.switchApp) == "⌘⇥")
    #expect(MacCommandKeys.written(.quitApp) == "⌘Q")
  }
}
