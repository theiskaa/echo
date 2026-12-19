#if os(iOS)
  import UIKit

  /// The text input the on-screen keyboard types into, beside the stage. It takes the keys in the stage's place only
  /// while the person asks for the keyboard with the keys row's Keyboard key, or focus on the Mac enters a field, and
  /// the keyboard comes; it hands them back as the keyboard goes, by that key, its own, or focus leaving the field. It
  /// answers the keyboard from ``TypingBuffer``, the input's, and keeps nothing of its own. Its settings keep the
  /// keyboard from changing what is typed: no corrections, no capitals, no smart quotes or dashes, no predictions or
  /// Writing Tools, except in Line, where corrections, predictions and capitals help write the line; for a password
  /// field, the keyboard's own secure entry. It draws nothing and takes no touch; it
  /// stands at the place the person works on the picture, where the keyboard's own marks show. A hardware keyboard's
  /// presses go to the Mac as keys, as on the stage, never as text.
  final class StageTyping: StageResponder {
    weak var inputDelegate: (any UITextInputDelegate)?
    var markedTextStyle: [NSAttributedString.Key: Any]?
    private(set) lazy var tokenizer: any UITextInputTokenizer = UITextInputStringTokenizer(textInput: self)

    /// Whether the person writes a line in Line, where the keyboard corrects, predicts and starts sentences with
    /// capitals; it still changes no quote, dash or space.
    var line = false
    var autocorrectionType: UITextAutocorrectionType {
      get { line ? .yes : .no }
      set {}
    }
    var spellCheckingType: UITextSpellCheckingType {
      get { line ? .yes : .no }
      set {}
    }
    var autocapitalizationType: UITextAutocapitalizationType {
      get { line ? .sentences : .none }
      set {}
    }
    var smartQuotesType = UITextSmartQuotesType.no
    var smartDashesType = UITextSmartDashesType.no
    var smartInsertDeleteType = UITextSmartInsertDeleteType.no
    var inlinePredictionType: UITextInlinePredictionType {
      get { line ? .yes : .no }
      set {}
    }
    var mathExpressionCompletionType = UITextMathExpressionCompletionType.no
    var writingToolsBehavior = UIWritingToolsBehavior.none
    /// For a password field on the Mac: no dictation, predictions or key previews, and the keyboard learns nothing.
    var isSecureTextEntry = false
    /// Genmoji and stickers are pictures, which text can't carry.
    var supportsAdaptiveImageGlyph = false

    @available(iOS 27, *)
    var grammarCheckingType: UITextGrammarCheckingType {
      get { .no }
      set {}
    }

    override init(pane: StagePane?) {
      super.init(pane: pane)
      isUserInteractionEnabled = false
      NotificationCenter.default.addObserver(
        self,
        selector: #selector(inputModeChanged),
        name: UITextInputMode.currentInputModeDidChangeNotification,
        object: nil
      )
    }

    /// Only while the on-screen keyboard is asked for.
    override var canBecomeFirstResponder: Bool {
      pane?.input.takesKeys == true && pane?.input.typing == true
    }

    /// The keyboard came: VoiceOver reaches the input only while it takes the keys, so it never stands over the
    /// picture otherwise.
    override func becomeFirstResponder() -> Bool {
      let became = super.becomeFirstResponder()
      isAccessibilityElement = isFirstResponder
      return became
    }

    /// The keyboard went by its own key, or the stage took the keys back: once it has, the person is no longer typing,
    /// and nothing more is dictated.
    override func resignFirstResponder() -> Bool {
      let resigned = super.resignFirstResponder()
      isAccessibilityElement = isFirstResponder
      if resigned {
        pane?.input.dictating(false)
        pane?.input.keyboardHidden()
      }
      return resigned
    }

    /// The text changed by itself, outside what the keyboard asked: the keyboard reads it again, so it never fixes
    /// text that is no longer there.
    func reread() {
      inputDelegate?.selectionWillChange(self)
      inputDelegate?.textWillChange(self)
      inputDelegate?.textDidChange(self)
      inputDelegate?.selectionDidChange(self)
    }

    // Dictation begins as the input mode becomes dictation's, and ends as it becomes another; what it writes waits in
    // the strip until Send. Where the mode doesn't say, dictation goes as it commits, as typing does.
    @objc private func inputModeChanged() {
      guard isFirstResponder else {
        return
      }
      pane?.input.dictating(textInputMode?.primaryLanguage == Self.dictation)
    }

    // The language the input mode has while the person dictates.
    private static let dictation = "dictation"
  }
#endif
