#if DEBUG && os(iOS)
  import SwiftUI
  import UIKit

  /// A text input of UIKit's, unseen, that takes the keyboard as it joins the window, for a debug build launched as a
  /// sample with `-keyboard YES`: the soft keyboard, or a hardware keyboard's shortcuts bar, comes up over the sample
  /// as a text input of UIKit's beside the stage will bring it up, so the keys row can be seen riding on top of it.
  /// With `-keyboard cycle` it takes the keyboard and gives it back every few seconds, so what moves with the
  /// keyboard can be seen coming and going.
  struct KeyboardProbe: UIViewRepresentable {
    /// Whether it takes the keyboard and gives it back again and again, rather than once for good.
    var cycles = false

    /// The input, which asks for the keyboard once it is in a window.
    final class Field: UITextField {
      /// Whether it takes the keyboard and gives it back again and again.
      var cycles = false
      // The keyboard's coming and going, while it cycles.
      private var cycle: Task<Void, Never>?

      override func didMoveToWindow() {
        super.didMoveToWindow()
        cycle?.cancel()
        cycle = nil
        guard window != nil else {
          return
        }
        guard cycles else {
          becomeFirstResponder()
          return
        }
        // Unstructured: lives as long as the field is in a window, and goes as it leaves.
        cycle = Task { [weak self] in
          while !Task.isCancelled {
            try? await Task.sleep(for: Self.turn)
            guard let self, !Task.isCancelled else {
              return
            }
            if isFirstResponder {
              resignFirstResponder()
            } else {
              becomeFirstResponder()
            }
          }
        }
      }

      // How long the keyboard stays up, and down, as it cycles.
      private static let turn = Duration.seconds(3)
    }

    func makeUIView(context: Context) -> Field {
      let field = Field()
      field.alpha = .zero
      field.cycles = cycles
      return field
    }

    func updateUIView(_ field: Field, context: Context) {}

    // A point at the window's corner: a text input as large as the window has the window moved to keep it in sight.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: Field, context: Context) -> CGSize? {
      CGSize(width: 1, height: 1)
    }
  }
#endif
