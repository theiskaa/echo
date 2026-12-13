import SwiftUI

/// The pad's own places drawn on it (``PadPlaces``): the corner whose tap right-clicks as a soft quarter in the pad's
/// own corner, and the strip where a stroke scrolls as a hairline capsule with a chevron at each end. Each shows
/// faintly until it is first used, then fades to nearly nothing. They are on the side the person chose, and VoiceOver
/// hears of the corner as the stage's Right Click.
struct PadPlacesView: View {
  /// On which side they stand, and which were used.
  let state: PadPlacesState

  var body: some View {
    GeometryReader { pad in
      let places = PadPlaces(pad: CGRect(origin: .zero, size: pad.size), leftHanded: state.leftHanded)
      corner
        .frame(width: places.corner.width, height: places.corner.height)
        .offset(x: places.corner.minX, y: places.corner.minY)
        .opacity(state.cornerUsed ? TouchLayout.padPlaceUsed : TouchLayout.padPlaceNew)
      strip
        .frame(width: places.strip.width, height: places.strip.height)
        .offset(x: places.strip.minX, y: places.strip.minY)
        .opacity(state.stripUsed ? TouchLayout.padPlaceUsed : TouchLayout.padPlaceNew)
    }
    .animation(Motion.strong(Motion.placeFade), value: state)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  // The corner: the pad's own corner at its outer foot, and a wide curve toward the pad's middle.
  private var corner: some View {
    let inner = TouchLayout.padCornerPlace.height
    let outer = TouchLayout.padCorner
    return UnevenRoundedRectangle(
      topLeadingRadius: state.leftHanded ? .zero : inner,
      bottomLeadingRadius: state.leftHanded ? outer : .zero,
      bottomTrailingRadius: state.leftHanded ? .zero : outer,
      topTrailingRadius: state.leftHanded ? inner : .zero,
      style: .continuous
    )
    .fill(Palette.padPlace)
  }

  // The strip: a hairline capsule down its middle, a chevron at each end saying it scrolls.
  private var strip: some View {
    Capsule(style: .continuous)
      .strokeBorder(Palette.padPlaceLine, lineWidth: ControlLayout.hairline)
      .frame(width: TouchLayout.padStripLine)
      .overlay(alignment: .top) {
        chevron("chevron.up")
      }
      .overlay(alignment: .bottom) {
        chevron("chevron.down")
      }
      .padding(.vertical, TouchLayout.padStripInset)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
  }

  private func chevron(_ name: String) -> some View {
    Image(systemName: name)
      .font(.system(size: TouchLayout.padStripChevron, weight: .semibold))
      .foregroundStyle(Palette.padPlaceLine)
      .padding(.vertical, TouchLayout.padStripInset)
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
