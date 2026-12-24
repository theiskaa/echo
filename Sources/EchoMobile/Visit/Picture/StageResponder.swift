#if os(iOS)
  import UIKit

  /// A view on the stage that takes the keys: the stage itself, or the text input the on-screen keyboard types into
  /// (``StageTyping``). Each hands every press to the input, which sends it to the Mac as the key it is, and passes on
  /// to the system only those the input leaves, as the ⌘V it pastes with. No editing gestures or menus of the system's
  /// show, and while controlling only the paste answers, so nothing above the stage performs the system's Quit, Copy or
  /// Undo for a key meant for the Mac. Scribble never writes into either, so writing on the Mac's picture never turns
  /// into text.
  class StageResponder: UIView, UIScribbleInteractionDelegate {
    /// Where the visit's picture shows; the view is empty once it is gone.
    private(set) weak var pane: StagePane?

    /// Creates the view over its pane.
    ///
    /// - Parameter pane: Where the visit's picture shows.
    init(pane: StagePane?) {
      self.pane = pane
      super.init(frame: .zero)
      addInteraction(UIScribbleInteraction(delegate: self))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// No editing gestures or menus of the system's: the stage is the Mac's screen, not text.
    override var editingInteractionConfiguration: UIEditingInteractionConfiguration {
      .none
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = pane?.input.began(presses) ?? presses
      if !passing.isEmpty {
        super.pressesBegan(passing, with: event)
      }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = pane?.input.ended(presses) ?? presses
      if !passing.isEmpty {
        super.pressesEnded(passing, with: event)
      }
    }

    // A press the system cancelled, as when the scene left with its key held, ends as one let go, so its up goes.
    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = pane?.input.ended(presses) ?? presses
      if !passing.isEmpty {
        super.pressesCancelled(passing, with: event)
      }
    }

    // While the keys are the Mac's, only the paste is the stage's, and that only while controlling, so nothing of the
    // system's answers a press meant for the Mac, over a paused picture too; while watching, the paste isn't, as
    // nothing here takes it.
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
      let refuses = ResponderActions.refuses(
        isPaste: action == #selector(UIResponderStandardEditActions.paste(_:)),
        controlling: pane?.input.controlling == true,
        keysAreTheirs: pane?.input.keysAreTheirs == true
      )
      guard !refuses else {
        return false
      }
      return super.canPerformAction(action, withSender: sender)
    }

    // While the keys are the Mac's, every one of the system's actions but the paste stops here, so nothing above the
    // stage, the hosting controller, the scene or the app, performs the system's Quit, Copy or Undo for a key meant for
    // the Mac, and the key reaches the stage. While watching, the search goes on as ever.
    override func target(forAction action: Selector, withSender sender: Any?) -> Any? {
      let keysAreTheirs = pane?.input.keysAreTheirs == true
      guard !ResponderActions.stops(action: NSStringFromSelector(action), keysAreTheirs: keysAreTheirs) else {
        return nil
      }
      return super.target(forAction: action, withSender: sender)
    }

    func scribbleInteraction(_ interaction: UIScribbleInteraction, shouldBeginAt location: CGPoint) -> Bool {
      false
    }

    /// The ⌘V that went on to the system, made its paste: what was copied here is read inside it, and goes to the Mac
    /// ahead of the ⌘V.
    override func paste(_ sender: Any?) {
      pane?.input.paste()
    }
  }
#endif
