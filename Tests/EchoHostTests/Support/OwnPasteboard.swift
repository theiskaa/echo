import AppKit
import Foundation

@testable import EchoLink

/// A clipboard over a pasteboard of the test's own, read as this Mac's is, which a test copies onto.
@MainActor
final class OwnPasteboard {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let clipboard: Clipboard

  /// A clipboard Echo may always read, what is on it now never going.
  init() {
    clipboard = Clipboard(pasteboard, skipsCurrent: true) { .alwaysAllow }
  }

  isolated deinit {
    pasteboard.releaseGlobally()
  }

  /// The person copies text here, concealed as a password manager marks it, or not.
  ///
  /// - Parameters:
  ///   - text: The text.
  ///   - concealed: Whether it is marked concealed.
  func copy(_ text: String, concealed: Bool = false) {
    pasteboard.clearContents()
    pasteboard.setString(text, forType: .string)
    if concealed {
      pasteboard.setData(Data(), forType: NSPasteboard.PasteboardType(ClipboardMarkers.concealed))
    }
  }

  /// The clipboard's change count.
  func count() -> Int {
    clipboard.count
  }

  /// What a look that isn't a paste reads, as a session's does.
  func copied() -> ClipboardCopy? {
    clipboard.copied(asking: false, files: true)
  }
}
