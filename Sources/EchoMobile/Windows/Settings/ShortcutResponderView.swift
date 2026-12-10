#if os(iOS)
  import UIKit

  /// A view that is first responder while the control shortcut records, so the keys typed come to it, and hands each
  /// press to the recorder; the presses it doesn't take go on. It draws nothing and takes no touch.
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
        becomeFirstResponder()
      } else if !recording, isFirstResponder {
        resignFirstResponder()
      }
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      follow(recording: recorder.isRecording)
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = presses.filter { press in
        StagePress(press)
          .map { !recorder.began($0) } ?? true
      }
      if !passing.isEmpty {
        super.pressesBegan(passing, with: event)
      }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = presses.filter { press in
        StagePress(press)
          .map { !recorder.ended($0) } ?? true
      }
      if !passing.isEmpty {
        super.pressesEnded(passing, with: event)
      }
    }

    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = presses.filter { press in
        StagePress(press)
          .map { !recorder.ended($0) } ?? true
      }
      if !passing.isEmpty {
        super.pressesCancelled(passing, with: event)
      }
    }
  }
#endif
