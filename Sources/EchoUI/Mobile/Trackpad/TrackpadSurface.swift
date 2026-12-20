import SwiftUI

/// The trackpad under the picture: one flat surface as wide as the picture and with its corner, flush with it, its
/// face plain (``PadFace``) and nothing printed on it. It is the trackpad while the person controls in Trackpad mode,
/// and what the watching card stands on before. A click leaves it as it is: the finger's own mark and the haptic say
/// it. While it is the trackpad its corner is engraved in its face (``PadPlacesView``).
struct TrackpadSurface: View {
  /// Its corner; nil while it shows none, as under the watching card.
  var places: PadPlacesState?

  var body: some View {
    PadFace()
      .overlay {
        if let places {
          PadPlacesView(state: places)
            .clipShape(PadFaceLayout.shape)
            .transition(.opacity)
        }
      }
      .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      TrackpadSurface(places: PadPlacesState())
        .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck)
        .padding()
        .background(Colors.page)
    }
  }
#endif
