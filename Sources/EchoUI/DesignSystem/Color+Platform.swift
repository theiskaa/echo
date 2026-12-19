import SwiftUI

extension Color {
  init(platform color: PlatformColor) {
    #if os(macOS)
      self.init(nsColor: color)
    #else
      self.init(uiColor: color)
    #endif
  }
}
