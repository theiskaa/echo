import AppKit
import EchoTestSupport
import SwiftUI
import Testing

@testable import EchoMac
@testable import EchoUI

@MainActor
struct UndoneTextTests {
  @Test("what Undo and Redo put back in a field reaches what it changes, so Echo keeps the name it shows")
  func tellsTheField() throws {
    let kept = Recorder<String>()
    let name = Binding(get: { kept.last ?? "Studio" }, set: { kept.record($0) })
    let (window, editor) = try typing(in: TextField("Name", text: name))
    let telling = UndoneText { [weak window] in window?.firstResponder }
    editor.selectAll(nil)
    editor.insertText("Desk", replacementRange: editor.selectedRange())
    withExtendedLifetime((window, telling)) {
      editor.undoManager?.undo()
      #expect(kept.last == "Studio")
      editor.undoManager?.redo()
      #expect(kept.last == "Desk")
    }
  }

  @Test("a password that was sent never comes back into its field with Undo")
  func forgetsPasswords() throws {
    let sent = Recorder<ViewerEvent>()
    let field = UnlockField(entry: PreviewStates.unlockReady) { sent.record($0) }
    let (window, editor) = try typing(in: field)
    let telling = UndoneText { [weak window] in window?.firstResponder }
    withExtendedLifetime((window, telling)) {
      editor.insertText("secret", replacementRange: editor.selectedRange())
      editor.doCommand(by: #selector(NSResponder.insertNewline))
      window.contentView?.layoutSubtreeIfNeeded()
      #expect(sent.all == [.unlock(HiddenText("secret"))])
      editor.undoManager?.undo()
      #expect(editor.string.isEmpty)
    }
  }

  // The field of `view` taking the keys in a window that is never shown, and what is typed into there.
  private func typing(in view: some View) throws -> (window: NSWindow, editor: NSTextView) {
    let host = NSHostingView(rootView: view)
    let window = NSWindow(contentRect: .zero, styleMask: .titled, backing: .buffered, defer: true)
    window.isReleasedWhenClosed = false
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    window.makeFirstResponder(Self.field(in: host))
    return (window, try #require(window.firstResponder as? NSTextView))
  }

  private static func field(in view: NSView) -> NSTextField? {
    (view as? NSTextField) ?? view.subviews.lazy.compactMap { field(in: $0) }.first
  }
}
