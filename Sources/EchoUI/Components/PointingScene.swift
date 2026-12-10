import SwiftUI

/// Ways to point on a Mac, drawn small for a choice's tile: the Mac's screen with a finger tapping it for Touch; with
/// the pointer on it, and under it a trackpad with the fingertip that moves the pointer, for Trackpad; with both for
/// both. The screen and the trackpad are drawn as an icon's face is, grey, or in the accent for the choice chosen. The
/// scene is as large with a trackpad as without one, the screen taller where it stands alone, and grows with text,
/// less than words do.
struct PointingScene: View {
  let ways: [ChoiceTilesState.Way]
  let isChosen: Bool
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var scale: CGFloat = 1

  var body: some View {
    VStack(spacing: MobileLayout.scenePadGap * scale) {
      HStack(spacing: MobileLayout.sceneSymbolGap * scale) {
        ForEach(ways, id: \.self) { way in
          Image(systemName: way.symbol)
        }
      }
      .iconSymbol(size: MobileLayout.sceneSymbol * scale)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background {
        RoundedRectangle(cornerRadius: MobileLayout.sceneRadius * scale, style: .continuous)
          .iconFace(colour)
      }
      if ways.contains(.trackpad) {
        Image(systemName: "circle")
          .iconSymbol(size: MobileLayout.scenePadTouch * scale)
          .frame(width: MobileLayout.scenePad.width * scale, height: MobileLayout.scenePad.height * scale)
          .background {
            RoundedRectangle(cornerRadius: MobileLayout.scenePadRadius * scale, style: .continuous)
              .iconFace(colour)
          }
      }
    }
    .frame(width: MobileLayout.scene.width * scale, height: MobileLayout.scene.height * scale)
    .accessibilityHidden(true)
  }

  private var colour: Color {
    isChosen ? .accentColor : Palette.device
  }
}

#if DEBUG
  #Preview("Both, Touch and Trackpad, chosen and not, light and dark") {
    VStack(spacing: 0) {
      ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
        HStack(spacing: Spacing.xl) {
          ForEach(PreviewStates.mobileSettings.touch.pointing.choices, id: \.title) { choice in
            PointingScene(ways: choice.ways, isChosen: false)
            PointingScene(ways: choice.ways, isChosen: true)
          }
        }
        .padding(Spacing.xl)
        .background(Palette.card)
        .environment(\.colorScheme, scheme)
      }
    }
  }
#endif
