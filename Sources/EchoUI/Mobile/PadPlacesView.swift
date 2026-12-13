import SwiftUI

/// The pad's own places engraved in it (``PadPlaces``): the strip where a stroke scrolls as a groove down its inner
/// side, a dark cut with a lit side beside it that fades out at both ends, and the corner whose tap right-clicks as an
/// arc cut across the pad's corner. Until each is first used, the groove has a chevron at each end and the corner the
/// Mac's picture of a secondary click; after, each fades to nearly nothing and its marks go. They are on the side the
/// person chose, and stronger where Increase Contrast asks. VoiceOver hears of the corner as the stage's Right Click.
struct PadPlacesView: View {
  /// On which side they stand, and which were used.
  let state: PadPlacesState
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    GeometryReader { pad in
      let places = PadPlaces(pad: CGRect(origin: .zero, size: pad.size), leftHanded: state.leftHanded)
      groove(places)
        .opacity(state.stripUsed ? TouchLayout.padPlaceUsed : TouchLayout.padPlaceNew)
      corner(places)
        .opacity(state.cornerUsed ? TouchLayout.padPlaceUsed : TouchLayout.padPlaceNew)
    }
    .animation(Motion.strong(Motion.placeFade), value: state)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  // The groove, and its chevrons until the strip is first used: a dark cut and its lit side beside it, toward the
  // pad's middle, fading out at both ends.
  private func groove(_ places: PadPlaces) -> some View {
    let (top, foot) = places.groove
    let width = TouchLayout.padLine
    let inward = state.leftHanded ? -width : width
    return ZStack(alignment: .topLeading) {
      side(cut, from: top, to: foot, x: top.x - width / 2)
      side(Palette.padGrooveLit, from: top, to: foot, x: top.x - width / 2 + inward)
      if !state.stripUsed {
        chevron("chevron.up", at: CGPoint(x: places.strip.midX, y: top.y))
        chevron("chevron.down", at: CGPoint(x: places.strip.midX, y: foot.y))
      }
    }
  }

  // One side of the groove, fading out at both ends.
  private func side(_ color: Color, from top: CGPoint, to foot: CGPoint, x: CGFloat) -> some View {
    let fade = TouchLayout.padGrooveFade
    return Rectangle()
      .fill(
        LinearGradient(
          stops: [
            .init(color: color.opacity(0), location: 0),
            .init(color: color, location: fade),
            .init(color: color, location: 1 - fade),
            .init(color: color.opacity(0), location: 1),
          ],
          startPoint: .top,
          endPoint: .bottom
        )
      )
      .frame(width: TouchLayout.padLine, height: max(0, foot.y - top.y))
      .offset(x: x, y: top.y)
  }

  // The arc, and the picture of a secondary click inside it until the corner is first used.
  private func corner(_ places: PadPlaces) -> some View {
    ZStack(alignment: .topLeading) {
      places.arc
        .stroke(contrast == .increased ? Palette.padPlaceStrong : Palette.padArc, lineWidth: TouchLayout.padLine)
      if !state.cornerUsed {
        SecondaryClickMark()
          .frame(width: places.cornerMark.width, height: places.cornerMark.height)
          .offset(x: places.cornerMark.minX, y: places.cornerMark.minY)
      }
    }
  }

  private var cut: Color {
    contrast == .increased ? Palette.padPlaceStrong : Palette.padGroove
  }

  private func chevron(_ name: String, at point: CGPoint) -> some View {
    Image(systemName: name)
      .font(.system(size: TouchLayout.padStripChevron, weight: .semibold))
      .foregroundStyle(Palette.padPlaceInk)
      .position(point)
  }
}

#if DEBUG
  #Preview("New and used, right and left, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach([PadPlacesState(), PadPlacesState(leftHanded: true, cornerUsed: true, stripUsed: true)], id: \.self) {
          TrackpadSurface(presses: 0, places: $0)
            .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck * 2)
        }
      }
      .padding()
      .background(Palette.page)
    }
  }
#endif
