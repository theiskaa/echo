import AppKit
import EchoTestSupport
import SwiftUI
import Testing

@testable import EchoMac

@MainActor
struct UndoneTextTests {
  @Test("what Undo and Redo put back in a field reaches what it changes, so Echo keeps the name it shows")
  func tellsTheField() throws {
    let kept = Recorder<String>()
    let host = NSHostingView(
      rootView: TextField("Name", text: Binding(get: { kept.last ?? "Studio" }, set: { kept.record($0) }))
    )
    let window = NSWindow(contentRect: .zero, styleMask: .titled, backing: .buffered, defer: true)
    window.isReleasedWhenClosed = false
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    window.makeFirstResponder(Self.field(in: host))
    let editor = try #require(window.firstResponder as? NSTextView)
    let telling = UndoneText { [weak window] in window?.firstResponder }
    editor.selectAll(nil)
    editor.insertText("Desk", replacementRange: editor.selectedRange())
    withExtendedLifetime(telling) {
      editor.undoManager?.undo()
      #expect(kept.last == "Studio")
      editor.undoManager?.redo()
      #expect(kept.last == "Desk")
    }
  }

  private static func field(in view: NSView) -> NSTextField? {
    (view as? NSTextField) ?? view.subviews.lazy.compactMap { field(in: $0) }.first
  }
}
