#if os(iOS)
  import UIKit

  extension StageTyping: UITextInput {
    private var buffer: TypingBuffer {
      pane?.input.words.buffer ?? TypingBuffer()
    }

    var hasText: Bool {
      documentStart < buffer.length
    }

    func insertText(_ text: String) {
      pane?.input.type(text)
    }

    func deleteBackward() {
      pane?.input.typeDelete()
    }

    func text(in range: UITextRange) -> String? {
      guard let range = range as? TypingRange else {
        return nil
      }
      // What comes before the text here, the Mac's own (``StageInput/keyboardStart``), reads as spaces, one a unit.
      let before = max(.zero, min(range.range.upperBound, .zero) - range.range.lowerBound)
      return String(repeating: " ", count: before) + buffer.text(in: range.range)
    }

    func replace(_ range: UITextRange, withText text: String) {
      guard let range = range as? TypingRange else {
        return
      }
      pane?.input.typeReplacing(range.range, with: text)
    }

    var selectedTextRange: UITextRange? {
      get {
        TypingRange(buffer.selection)
      }
      set {
        if let range = newValue as? TypingRange {
          pane?.input.selectTyped(range.range)
        }
      }
    }

    var markedTextRange: UITextRange? {
      buffer.marked.map(TypingRange.init)
    }

    func setMarkedText(_ markedText: String?, selectedRange: NSRange) {
      let selected = selectedRange.location..<(selectedRange.location + selectedRange.length)
      pane?.input.compose(markedText ?? "", selected: selected)
    }

    func unmarkText() {
      pane?.input.commitComposing()
    }

    // Without a stand-in of its own for a dictation's last words, the keyboard types ten spaces there until they come.
    var insertDictationResultPlaceholder: Any {
      TypingRange(buffer.selection)
    }

    func frame(forDictationResultPlaceholder placeholder: Any) -> CGRect {
      caretRect(for: endOfDocument)
    }

    func removeDictationResultPlaceholder(_ placeholder: Any, willInsertResult: Bool) {}

    var beginningOfDocument: UITextPosition {
      TypingPosition(documentStart)
    }

    var endOfDocument: UITextPosition {
      TypingPosition(buffer.length)
    }

    func textRange(from fromPosition: UITextPosition, to toPosition: UITextPosition) -> UITextRange? {
      guard let from = offset(fromPosition), let to = offset(toPosition) else {
        return nil
      }
      return TypingRange(min(from, to)..<max(from, to))
    }

    func position(from position: UITextPosition, offset: Int) -> UITextPosition? {
      guard let start = self.offset(position) else {
        return nil
      }
      let moved = start + offset
      let inside = documentStart...buffer.length
      return inside.contains(moved) ? TypingPosition(moved) : nil
    }

    // The text is one line, so up goes back and down goes on, as left and right do.
    func position(
      from position: UITextPosition,
      in direction: UITextLayoutDirection,
      offset: Int
    ) -> UITextPosition? {
      self.position(from: position, offset: Self.backwards(direction) ? -offset : offset)
    }

    func compare(_ position: UITextPosition, to other: UITextPosition) -> ComparisonResult {
      let first = offset(position) ?? .zero
      let second = offset(other) ?? .zero
      return first < second ? .orderedAscending : first > second ? .orderedDescending : .orderedSame
    }

    func offset(from: UITextPosition, to toPosition: UITextPosition) -> Int {
      (offset(toPosition) ?? .zero) - (offset(from) ?? .zero)
    }

    func position(within range: UITextRange, farthestIn direction: UITextLayoutDirection) -> UITextPosition? {
      Self.backwards(direction) ? range.start : range.end
    }

    func characterRange(
      byExtending position: UITextPosition,
      in direction: UITextLayoutDirection
    ) -> UITextRange? {
      Self.backwards(direction)
        ? textRange(from: beginningOfDocument, to: position) : textRange(from: position, to: endOfDocument)
    }

    func baseWritingDirection(
      for position: UITextPosition,
      in direction: UITextStorageDirection
    ) -> NSWritingDirection {
      .natural
    }

    func setBaseWritingDirection(_ writingDirection: NSWritingDirection, for range: UITextRange) {}

    // Every rect is the place the person works, where the keyboard's marks show.
    func firstRect(for range: UITextRange) -> CGRect {
      bounds
    }

    func caretRect(for position: UITextPosition) -> CGRect {
      bounds
    }

    func selectionRects(for range: UITextRange) -> [UITextSelectionRect] {
      []
    }

    func closestPosition(to point: CGPoint) -> UITextPosition? {
      endOfDocument
    }

    func closestPosition(to point: CGPoint, within range: UITextRange) -> UITextPosition? {
      range.end
    }

    func characterRange(at point: CGPoint) -> UITextRange? {
      nil
    }

    // Where the text starts for the keyboard (``StageInput/keyboardStart``).
    private var documentStart: Int {
      pane?.input.keyboardStart ?? .zero
    }

    private func offset(_ position: UITextPosition) -> Int? {
      guard let position = position as? TypingPosition else {
        return nil
      }
      return position.offset
    }

    private static func backwards(_ direction: UITextLayoutDirection) -> Bool {
      direction == .left || direction == .up
    }
  }
#endif
