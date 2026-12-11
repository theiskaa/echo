#if os(iOS)
  import UIKit

  /// The text input the on-screen keyboard types into, beside the stage. It takes the keys in the stage's place only
  /// while the person asks for the keyboard with the keys row's Keyboard key, and the keyboard comes; it hands them
  /// back as the keyboard goes, by that key or its own. It answers the keyboard from ``TypingBuffer``, the input's, and
  /// keeps nothing of its own. Its settings keep the keyboard from changing what is typed: no corrections, no capitals,
  /// no smart quotes or dashes, no predictions or Writing Tools. It draws nothing and takes no touch; it stands at the
  /// place the person works on the picture, where the keyboard's own marks show. A hardware keyboard's presses go to
  /// the Mac as keys, as on the stage, never as text, and Scribble never writes into it.
  final class StageTyping: StageResponder, UIScribbleInteractionDelegate {
    /// Its size: a caret's, at about a line of text on the Mac.
    static let caret = CGSize(width: 2, height: 20)

    weak var inputDelegate: (any UITextInputDelegate)?
    var markedTextStyle: [NSAttributedString.Key: Any]?
    private(set) lazy var tokenizer: any UITextInputTokenizer = UITextInputStringTokenizer(textInput: self)

    var autocorrectionType = UITextAutocorrectionType.no
    var spellCheckingType = UITextSpellCheckingType.no
    var autocapitalizationType = UITextAutocapitalizationType.none
    var smartQuotesType = UITextSmartQuotesType.no
    var smartDashesType = UITextSmartDashesType.no
    var smartInsertDeleteType = UITextSmartInsertDeleteType.no
    var inlinePredictionType = UITextInlinePredictionType.no
    var mathExpressionCompletionType = UITextMathExpressionCompletionType.no
    var writingToolsBehavior = UIWritingToolsBehavior.none
    var keyboardType = UIKeyboardType.default
    var keyboardAppearance = UIKeyboardAppearance.default
    var returnKeyType = UIReturnKeyType.default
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
      isAccessibilityElement = true
      addInteraction(UIScribbleInteraction(delegate: self))
      NotificationCenter.default.addObserver(
        self,
        selector: #selector(inputModeChanged),
        name: UITextInputMode.currentInputModeDidChangeNotification,
        object: nil
      )
    }

    /// Only while the person asked for the on-screen keyboard.
    override var canBecomeFirstResponder: Bool {
      pane?.input.takesKeys == true && pane?.input.typing == true
    }

    /// The keyboard went by its own key, or the stage took the keys back: once it has, the person is no longer typing,
    /// and nothing more is dictated.
    override func resignFirstResponder() -> Bool {
      let resigned = super.resignFirstResponder()
      if resigned {
        pane?.input.dictating(false)
        pane?.input.keyboardHidden()
      }
      return resigned
    }

    func scribbleInteraction(_ interaction: UIScribbleInteraction, shouldBeginAt location: CGPoint) -> Bool {
      false
    }

    /// The text changed outside the keyboard's own calls: the keyboard reads it again, so it never fixes text that
    /// is no longer there.
    func reread() {
      inputDelegate?.selectionWillChange(self)
      inputDelegate?.textWillChange(self)
      inputDelegate?.textDidChange(self)
      inputDelegate?.selectionDidChange(self)
    }

    /// The text changed by itself in the keyboard's call, as the tail was cut: the keyboard is told once its call has
    /// returned, never inside it.
    func told() {
      guard pane?.input.buffer.changedItself == true else {
        return
      }
      // Unstructured: the keyboard is told after its own call returns; it reads the text as it stands then.
      Task { [weak self] in
        self?.reread()
      }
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
