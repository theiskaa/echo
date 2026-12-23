import SwiftUI

/// An iPad or an iPhone with this Mac's screen in Echo on it, drawn with plain shapes.
struct DrawnVisitor: View {
  let look: DrawnDeviceLook
  let width: CGFloat
  /// Where this Mac's screen stands on it, in shares of its screen, and its corner by the screen's width.
  let place: CGRect
  let corner: CGFloat
  /// The trackpad under that, on a phone.
  var touch: CGRect?

  /// An iPad on its side.
  static func iPad(width: CGFloat) -> DrawnVisitor {
    DrawnVisitor(look: .iPad, width: width, place: DrawnLayout.padScreen, corner: DrawnLayout.padCorner)
  }

  /// An iPhone.
  static func iPhone(width: CGFloat) -> DrawnVisitor {
    DrawnVisitor(
      look: .iPhone,
      width: width,
      place: DrawnLayout.phoneScreen,
      corner: DrawnLayout.phoneCorner,
      touch: DrawnLayout.phoneTouch
    )
  }

  var body: some View {
    DrawnDevice(look: look, width: width) {
      GeometryReader { screen in
        DrawnDesktop.here
          .clipShape(rounded(in: screen.size))
          .placed(place, in: screen.size)
        if let touch {
          rounded(in: screen.size)
            .fill(Colors.fill)
            .placed(touch, in: screen.size)
        }
      }
      .background(Colors.plate)
    }
  }

  private func rounded(in screen: CGSize) -> RoundedRectangle {
    RoundedRectangle(cornerRadius: screen.width * corner, style: .continuous)
  }
}

extension View {
  /// Stands the view where a share of a screen says, from the screen's top leading corner.
  fileprivate func placed(_ share: CGRect, in screen: CGSize) -> some View {
    frame(width: screen.width * share.width, height: screen.height * share.height)
      .offset(x: screen.width * share.minX, y: screen.height * share.minY)
  }
}

#if DEBUG
  #Preview("An iPad and an iPhone, light and dark") {
    LightAndDark {
      HStack(alignment: .bottom, spacing: Spacing.l) {
        DrawnVisitor.iPad(width: IntroductionLayout.codePad)
        DrawnVisitor.iPhone(width: IntroductionLayout.codePhone)
      }
      .padding()
      .background(Colors.plate)
    }
  }
#endif
