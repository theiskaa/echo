import SwiftUI

/// This Mac at the head of its page: macOS's own picture of its model. Where macOS has none, and on iOS, the icon the
/// person chose for it, as glass. VoiceOver passes it by: the name beside it says what it is.
struct ThisMacPicture: View {
  /// The icon the person chose, drawn where there is no picture.
  let symbol: String
  #if os(macOS)
    private static let model = NSImage(named: NSImage.computerName)
  #endif

  var body: some View {
    #if os(macOS)
      if let model = Self.model {
        Image(nsImage: model)
          .resizable()
          .interpolation(.high)
          .frame(width: SettingsLayout.macPicture, height: SettingsLayout.macPicture)
          .accessibilityHidden(true)
      } else {
        tile
      }
    #else
      tile
    #endif
  }

  private var tile: some View {
    IconTile(symbol: symbol, look: SettingsSection.general.tile, side: SettingsLayout.macPicture)
  }
}

#if DEBUG
  #Preview("This Mac, light and dark") {
    LightAndDark {
      ThisMacPicture(symbol: PreviewStates.settingsThisMac.symbol)
        .sampleOver(Colors.settingsGroup)
    }
  }
#endif
