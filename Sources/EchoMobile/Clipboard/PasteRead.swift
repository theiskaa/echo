import EchoFront
import EchoWire

/// What a paste read of the copy on this device, to go ahead of its own ⌘V. Two reads are alike when they read the same
/// text, or both read files or a picture for their ⌘V to take.
enum PasteRead: Equatable {
  /// Text, which goes with the ⌘V at once.
  case text(ClipboardText)
  /// Files or a picture, the ⌘V's own, which it takes in its turn and waits for until they are on the Mac's clipboard.
  case transfer(HeldCopy)

  static func == (left: PasteRead, right: PasteRead) -> Bool {
    switch (left, right) {
    case (.text(let left), .text(let right)): left == right
    case (.transfer, .transfer): true
    case (.text, _), (.transfer, _): false
    }
  }
}
