#if DEBUG && os(iOS)
  import UIKit

  /// Another app's keyboard, as iPadOS tells every app in sight of it, for a debug build launched as a sample with
  /// `-keyboard other`: the notifications a keyboard brought up in an app beside Echo sends, its frame across the
  /// screen's foot and `keyboardIsLocal` false, with no text input of Echo's taking it.
  enum ForeignKeyboard {
    // The height of an iPad's docked keyboard with its shortcuts bar, in points, as the simulator draws it.
    private static let height: CGFloat = 380
    // How long the system's keyboard takes to come up, in seconds.
    private static let duration = 0.25

    /// Posts another app's keyboard coming up.
    static func comesUp() {
      guard
        let screen = UIApplication.shared.connectedScenes
          .compactMap({ $0 as? UIWindowScene })
          .first?
          .screen
      else {
        return
      }
      let bounds = screen.bounds
      let up = CGRect(x: .zero, y: bounds.height - height, width: bounds.width, height: height)
      let down = CGRect(x: .zero, y: bounds.height, width: bounds.width, height: height)
      let info: [AnyHashable: Any] = [
        UIResponder.keyboardFrameBeginUserInfoKey: NSValue(cgRect: down),
        UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: up),
        UIResponder.keyboardAnimationDurationUserInfoKey: duration,
        UIResponder.keyboardAnimationCurveUserInfoKey: UIView.AnimationCurve.easeOut.rawValue,
        UIResponder.keyboardIsLocalUserInfoKey: false,
      ]
      let center = NotificationCenter.default
      for name in [
        UIResponder.keyboardWillShowNotification, UIResponder.keyboardWillChangeFrameNotification,
        UIResponder.keyboardDidShowNotification, UIResponder.keyboardDidChangeFrameNotification,
      ] {
        center.post(name: name, object: nil, userInfo: info)
      }
    }
  }
#endif
