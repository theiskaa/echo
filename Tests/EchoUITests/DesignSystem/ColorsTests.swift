import SwiftUI
import Synchronization
import Testing

@testable import EchoUI

@MainActor
struct ColorsTests {
  // The system's accent colour, as the person picks another.
  private final class Accent: Sendable {
    let color = Mutex(PlatformColor.red)
  }

  @Test("a tint of the accent is made anew each time it is drawn, so it follows the accent the person picks")
  func followsTheAccent() {
    let accent = Accent()
    let tint = Colors.adaptive(light: accent.color.withLock { $0 }, dark: accent.color.withLock { $0 })
    let before = tint.resolve(in: EnvironmentValues())
    accent.color.withLock { $0 = .blue }
    #expect(tint.resolve(in: EnvironmentValues()) != before)
  }
}
