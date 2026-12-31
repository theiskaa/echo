import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct PictureGroundTests {
  // How bright the glass alone is, of white, at its worst for each look: in dark over a white page, and in light over a
  // black one, as filmed on an iPhone 17 Pro's simulator.
  private static let glass: [ColorScheme: Double] = [.dark: 0.66, .light: 0.6]

  @Test("on the Mac's picture keys stand at least 7 to 1 on their ground, and quiet ones 4.5, whatever page is under")
  func keysReadOverAnyPage() {
    for (scheme, bright) in Self.glass {
      var look = EnvironmentValues()
      look.colorScheme = scheme
      let ink = scheme == .dark ? Color.white : Color.black
      // iOS's page, as the Mac has no keys on a picture.
      let ground = Color(white: bright)
        .mix(with: Colors.groundRecessed, by: KeyRowLayout.pictureGround, in: .device)
      let quiet = ground.mix(with: ink, by: KeyRowLayout.quiet(onPicture: true), in: .device)
      let under = ground.resolve(in: look)
      #expect(under.contrast(with: ink.resolve(in: look)) >= 7)
      #expect(under.contrast(with: quiet.resolve(in: look)) >= 4.5)
    }
  }
}
