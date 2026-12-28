import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct AccentInkTests {
  // The system's blue, which a Mac's person may have changed for another accent.
  private nonisolated static var isBlue: Bool {
    let accent = Color.accentColor.resolve(in: EnvironmentValues())
    return accent.blue > 0.9 && accent.red < 0.1
  }

  @Test(
    "the blue words of a button on the accent's wash stand at least 4.5 to 1 on a card, held or not, light and dark",
    .enabled(if: isBlue)
  )
  func reads() {
    for scheme in [ColorScheme.light, .dark] {
      var environment = EnvironmentValues()
      environment.colorScheme = scheme
      let ink = Colors.accentInk.resolve(in: environment)
      let card = Colors.card.resolve(in: environment)
      for wash in [Colors.accentSoft, Colors.accentHeld] {
        let ground = over(card, wash.resolve(in: environment))
        #expect(ink.contrast(with: ground) >= 4.5)
      }
    }
  }

  // A wash as it is drawn on a ground, its channels mixed as they are stored.
  private func over(_ ground: Color.Resolved, _ wash: Color.Resolved) -> Color.Resolved {
    let (kept, laid) = (1 - wash.opacity, wash.opacity)
    return Color.Resolved(
      red: ground.red * kept + wash.red * laid,
      green: ground.green * kept + wash.green * laid,
      blue: ground.blue * kept + wash.blue * laid
    )
  }
}
