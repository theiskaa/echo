import SwiftUI

/// The pad's own place engraved in it (``PadPlaces``): the corner whose tap right-clicks, as an arc cut across the
/// pad's corner. Until it is first used it holds the Mac's picture of a secondary click; after, it fades to nearly
/// nothing and its picture goes. It is on the side the person chose, and stronger where Increase Contrast asks.
/// VoiceOver hears of the corner as the stage's Right Click.
struct PadPlacesView: View {
  /// On which side it stands, and whether it was used.
  let state: PadPlacesState
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    GeometryReader { pad in
      let places = PadPlaces(pad: CGRect(origin: .zero, size: pad.size), leftHanded: state.leftHanded)
      corner(places)
        .opacity(state.cornerUsed ? TouchLayout.padPlaceUsed : TouchLayout.padPlaceNew)
    }
    .animation(Motion.strong(Motion.placeFade), value: state)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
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
}

#if DEBUG
  #Preview("New and used, right and left, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach([PadPlacesState(), PadPlacesState(leftHanded: true, cornerUsed: true)], id: \.self) {
          TrackpadSurface(presses: 0, places: $0)
            .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck * 2)
        }
      }
      .padding()
      .background(Palette.page)
    }
  }
#endif
