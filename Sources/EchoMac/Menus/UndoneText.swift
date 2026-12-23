import AppKit

/// Tells the field being typed in what Undo and Redo put back in it: AppKit's text views change it then without a word
/// to their field (measured on macOS 27.0.1), which would show one name while Echo keeps, and saves, another. A
/// password's field keeps nothing to put back, so one that was sent never comes back into it.
final class UndoneText: NSObject {
  private let typing: () -> NSResponder?

  /// Starts telling it, for as long as this is kept.
  ///
  /// - Parameter typing: What takes the keys now; what does in the key window unless given.
  init(typing: @escaping () -> NSResponder? = { NSApplication.shared.keyWindow?.firstResponder }) {
    self.typing = typing
    super.init()
    for name in [Notification.Name.NSUndoManagerDidUndoChange, .NSUndoManagerDidRedoChange] {
      NotificationCenter.default.addObserver(self, selector: #selector(changed), name: name, object: nil)
    }
    let begins = NSControl.textDidBeginEditingNotification
    NotificationCenter.default.addObserver(self, selector: #selector(began), name: begins, object: nil)
  }

  @objc private func changed(_ notification: Notification) {
    let text = typing() as? NSTextView
    text?.didChangeText()
  }

  // Heard before the first letter is kept. Forgetting what is kept as the password is sent would miss the emptying of
  // the field, which Undo turns back.
  @objc private func began(_ notification: Notification) {
    let password = notification.object as? NSSecureTextField
    let text = password?.currentEditor() as? NSTextView
    text?.allowsUndo = false
  }
}
