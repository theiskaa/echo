#if DEBUG && os(iOS)
  import SwiftUI
  import UIKit

  /// A text input of UIKit's, unseen, that takes the keyboard as it joins the window, for a debug build launched as a
  /// sample with `-keyboard YES`: the soft keyboard, or a hardware keyboard's shortcuts bar, comes up over the sample
  /// as a text input of UIKit's beside the stage will bring it up, so the keys row can be seen riding on top of it.
  struct KeyboardProbe: UIViewRepresentable {
    /// The input, which asks for the keyboard once it is in a window.
    final class Field: UITextField {
      override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
          becomeFirstResponder()
        }
      }
    }

    func makeUIView(context: Context) -> Field {
      let field = Field()
      field.alpha = .zero
      return field
    }

    func updateUIView(_ field: Field, context: Context) {}

    // A point at the window's corner: a text input as large as the window has the window moved to keep it in sight.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: Field, context: Context) -> CGSize? {
      CGSize(width: 1, height: 1)
    }
  }
#endif
