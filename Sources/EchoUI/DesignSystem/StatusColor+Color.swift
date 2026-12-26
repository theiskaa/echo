import SwiftUI

extension StatusColor {
  /// The colour itself.
  var fill: Color {
    platform.map { Color(platform: $0) } ?? .accentColor
  }

  /// Behind the person using this Mac, in the panel: a wash of ``fill``.
  var soft: Color {
    guard let platform else {
      return Colors.accentSoft
    }
    return Colors.adaptive(light: platform.withAlphaComponent(0.10), dark: platform.withAlphaComponent(0.18))
  }

  /// Words and symbols on ``fill``: white, or dark where white on it would be under 3:1, as on orange, yellow and
  /// green. Chosen as it is drawn, so it is right in light and in dark, under Increase Contrast, which brightens the
  /// colours in dark, and for macOS's own accent as the person has it then.
  var ink: Color {
    Self.inks[self] ?? Colors.onAccent
  }

  // One for each colour, so a view that reads it twice has the same colour both times.
  private static let inks = Dictionary(uniqueKeysWithValues: allCases.map { ($0, Color(platform: $0.inkPlatform)) })

  /// ``ink``, as the platform's colour.
  var inkPlatform: PlatformColor {
    let under = fillPlatform
    #if os(macOS)
      return NSColor(name: nil) { appearance in
        var white = true
        appearance.performAsCurrentDrawingAppearance {
          white = Self.whiteReads(on: under.usingColorSpace(.sRGB) ?? under)
        }
        return white ? .white : Colors.ink
      }
    #else
      return UIColor { Self.whiteReads(on: under.resolvedColor(with: $0)) ? .white : Colors.ink }
    #endif
  }

  /// ``fill``, as the platform's colour.
  var fillPlatform: PlatformColor {
    platform ?? .controlAccentColor
  }

  // Whether white reads at 3:1 or more, by WCAG's contrast, on a colour already settled for an appearance.
  private static func whiteReads(on settled: PlatformColor) -> Bool {
    let drawn = Color(platform: settled)
      .resolve(in: EnvironmentValues())
    let luminance = 0.2126 * drawn.linearRed + 0.7152 * drawn.linearGreen + 0.0722 * drawn.linearBlue
    return 1.05 / (Double(luminance) + 0.05) >= 3
  }

  /// Its swatch in Settings: every colour at once for the one macOS chooses, as macOS draws its own.
  var swatch: AnyShapeStyle {
    self == .system
      ? AnyShapeStyle(AngularGradient(colors: Self.wheel.map(\.fill), center: .center)) : AnyShapeStyle(fill)
  }

  /// Echo's mark on that swatch: its ``ink``, or white on the one macOS chooses, which is every colour at once.
  var markInk: Color {
    self == .system ? Colors.onAccent : ink
  }

  private static let wheel: [StatusColor] = [.blue, .purple, .pink, .red, .orange, .yellow, .green, .blue]

  #if os(macOS)
    /// The capsule behind the menu bar mark while Macs are connected.
    public var capsule: NSColor {
      fillPlatform
    }

    /// The mark on that capsule (``ink``).
    public var capsuleInk: NSColor {
      inkPlatform
    }
  #endif

  // The system's own colour, which follows light and dark; nil for the accent.
  private var platform: PlatformColor? {
    switch self {
    case .system: nil
    case .blue: .systemBlue
    case .purple: .systemPurple
    case .pink: .systemPink
    case .red: .systemRed
    case .orange: .systemOrange
    case .yellow: .systemYellow
    case .green: .systemGreen
    case .graphite: .systemGray
    }
  }
}
