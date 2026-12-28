import SwiftUI

/// Where the status colour shows, each drawn small in the colour chosen, with its name under it: Echo's mark in the
/// menu bar, the edge round a Mac the person controls, Control in the switch beside Watch, and the row of who is using
/// this Mac. Nothing here can be pressed; VoiceOver reads the four as one sentence.
struct StatusColorPlaces: View {
  let places: StatusColorPlacesState
  let color: StatusColor

  var body: some View {
    HStack(alignment: .top, spacing: .zero) {
      place(places.menuBar) { menuBar }
      place(places.controlled) { picture }
      place(places.mode) { mode }
      place(places.inUse) { person }
    }
    .padding(.vertical, SettingsLayout.placesInset)
    .settingsInset()
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(places.spoken)
    .animation(Motion.strong(Motion.crossFade), value: color)
  }

  // A drawing over its name, each drawing as tall as the tallest, so the names stand on one line.
  private func place(_ name: String, @ViewBuilder drawing: () -> some View) -> some View {
    VStack(spacing: SettingsLayout.placeGap) {
      drawing()
        .frame(height: SettingsLayout.placePicture.height)
      Text(name)
        .font(Typography.settingsCaption)
        .foregroundStyle(Colors.secondaryLabel)
        .lineLimit(2)
        .multilineTextAlignment(.center)
    }
    .padding(.horizontal, Spacing.xs)
    .frame(maxWidth: .infinity)
  }

  private var menuBar: some View {
    HStack(spacing: SettingsLayout.barGap) {
      ForEach(SettingsLayout.barMenus, id: \.self) { width in
        Capsule()
          .fill(.tertiary)
          .frame(width: width, height: SettingsLayout.barMenu)
      }
      StatusMark(height: PanelLayout.glyphCapsuleMark, ink: color.ink)
        .padding(.horizontal, PanelLayout.glyphCapsulePadding)
        .frame(height: PanelLayout.glyphCapsule)
        .background(color.fill, in: Capsule())
      Circle()
        .fill(.tertiary)
        .frame(width: SettingsLayout.barDot, height: SettingsLayout.barDot)
    }
    .padding(.horizontal, SettingsLayout.barInset)
    .frame(height: SettingsLayout.barHeight)
    .background(Colors.fill, in: RoundedRectangle(cornerRadius: SettingsLayout.barRadius, style: .continuous))
  }

  private var picture: some View {
    RoundedRectangle(cornerRadius: SettingsLayout.placePictureRadius, style: .continuous)
      .fill(Colors.fill)
      .strokeBorder(color.fill, lineWidth: ViewerLayout.ring)
      .frame(width: SettingsLayout.placePicture.width, height: SettingsLayout.placePicture.height)
  }

  private var mode: some View {
    HStack(spacing: .zero) {
      Text(places.watch)
        .font(Typography.settingsPlace)
        .foregroundStyle(Colors.secondaryLabel)
        .padding(.horizontal, SettingsLayout.placeSegmentInset)
        .frame(height: SettingsLayout.placeSegment)
      Text(places.control)
        .font(Typography.settingsPlaceChosen)
        .foregroundStyle(color.ink)
        .padding(.horizontal, SettingsLayout.placeSegmentInset)
        .frame(height: SettingsLayout.placeSegment)
        .background(color.fill, in: Capsule())
    }
    .lineLimit(1)
    .padding(Spacing.xxs)
    .background(Colors.fill, in: Capsule())
  }

  private var person: some View {
    HStack(spacing: SettingsLayout.placeTileGap) {
      DeviceSymbol(name: places.deviceSymbol)
        .font(Typography.settingsPlaceSymbol)
        .foregroundStyle(color.ink)
        .frame(width: SettingsLayout.placeTile, height: SettingsLayout.placeTile)
        .background(
          color.fill,
          in: RoundedRectangle(cornerRadius: SettingsLayout.placeTileRadius, style: .continuous)
        )
      Text(places.device)
        .font(Typography.settingsPlace)
        .lineLimit(1)
    }
    .padding(.horizontal, SettingsLayout.placeRowInset)
    .frame(height: SettingsLayout.placeRow)
    .background(color.soft, in: RoundedRectangle(cornerRadius: SettingsLayout.placeRowRadius, style: .continuous))
  }
}

#if DEBUG
  #Preview("In macOS's colour, purple and yellow, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.m) {
        ForEach([StatusColor.system, .purple, .yellow], id: \.self) { color in
          StatusColorPlaces(places: PreviewStates.statusColor.places, color: color)
        }
      }
      .sampleSettings()
    }
  }
#endif
