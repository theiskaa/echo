#if os(iOS)
  import UIKit

  /// A view that is first responder while the control shortcut records, so the keys typed come to it, and hands each
  /// press to the recorder; the presses it doesn't take go on. It draws nothing and takes no touch. A debug build
  /// traces what reaches it (``StageTrace``): each press, each action the system looks for a target for, as a key
  /// command's is, and whether it has the keys.
  final class ShortcutResponderView: UIView {
    private let recorder: MobileShortcutRecorder

    /// Creates the view.
    ///
    /// - Parameter recorder: The recorder it hands the presses to.
    init(recorder: MobileShortcutRecorder) {
      self.recorder = recorder
      super.init(frame: .zero)
      isUserInteractionEnabled = false
      isAccessibilityElement = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    override var canBecomeFirstResponder: Bool {
      recorder.isRecording
    }

    /// Takes the keys while the recorder records, and gives them up once it stops.
    ///
    /// - Parameter recording: Whether it records.
    func follow(recording: Bool) {
      if recording, !isFirstResponder {
        let took = becomeFirstResponder()
        #if DEBUG
          StageTrace.write("recorder: asked for the keys, \(took ? "has them" : "refused")")
        #endif
      } else if !recording, isFirstResponder {
        resignFirstResponder()
        #if DEBUG
          StageTrace.write("recorder: gave the keys up")
        #endif
      }
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      follow(recording: recorder.isRecording)
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = presses.filter { press in
        KeyPress(press)
          .map { !recorder.began($0) } ?? true
      }
      #if DEBUG
        trace("began", presses, passing: passing)
      #endif
      if !passing.isEmpty {
        super.pressesBegan(passing, with: event)
      }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = presses.filter { press in
        KeyPress(press)
          .map { !recorder.ended($0) } ?? true
      }
      #if DEBUG
        trace("ended", presses, passing: passing)
      #endif
      if !passing.isEmpty {
        super.pressesEnded(passing, with: event)
      }
    }

    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = presses.filter { press in
        KeyPress(press)
          .map { !recorder.ended($0) } ?? true
      }
      #if DEBUG
        trace("cancelled", presses, passing: passing)
      #endif
      if !passing.isEmpty {
        super.pressesCancelled(passing, with: event)
      }
    }

    #if DEBUG
      override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        let can = super.canPerformAction(action, withSender: sender)
        StageTrace.write("recorder: can perform \(NSStringFromSelector(action)): \(can)")
        return can
      }

      override func target(forAction action: Selector, withSender sender: Any?) -> Any? {
        let target = super.target(forAction: action, withSender: sender)
        let found = target.map { String(describing: type(of: $0)) } ?? "none"
        StageTrace.write("recorder: target for \(NSStringFromSelector(action)): \(found)")
        return target
      }

      // A line for each press: the key as UIKit gave it, whether the recorder took it or it went on, and whether the
      // recorder still waits. Only a shortcut being recorded comes here, never text.
      private func trace(_ phase: String, _ presses: Set<UIPress>, passing: Set<UIPress>) {
        for press in presses {
          let key =
            KeyPress(press)
            .map { "usage \($0.usage) flags \($0.flags) characters \($0.characters.debugDescription)" }
          let went = passing.contains(press) ? "passed on" : "taken"
          StageTrace.write("recorder: press \(phase), \(key ?? "no key"), \(went), recording \(recorder.isRecording)")
        }
      }
    #endif
  }
#endif
