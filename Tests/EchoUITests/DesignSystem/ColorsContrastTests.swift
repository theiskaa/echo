#if os(iOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct ColorsContrastTests {
    @Test(
      "edges and a hovered row are stronger where the person asks for more contrast, in light and dark",
      arguments: [UIUserInterfaceStyle.light, .dark]
    )
    func strongerWithMoreContrast(style: UIUserInterfaceStyle) {
      let colors = [
        Colors.controlStroke, Colors.groupStroke, Colors.cardStroke, Colors.cardStrokeOnStage, Colors.rowHover,
      ]
      for color in colors {
        #expect(strength(color, style, .high) > strength(color, style, .normal) * 2)
      }
    }

    private func strength(
      _ color: Color,
      _ style: UIUserInterfaceStyle,
      _ contrast: UIAccessibilityContrast
    ) -> CGFloat {
      let look = UITraitCollection { traits in
        traits.userInterfaceStyle = style
        traits.accessibilityContrast = contrast
      }
      return UIColor(color)
        .resolvedColor(with: look)
        .cgColor
        .alpha
    }
  }
#endif
