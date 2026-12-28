import SwiftUI

/// The colours the system has no name for, each in light and dark, and an edge or a hovered row's stronger where the
/// person asks for more contrast. Everything else is a system colour: labels, separators, the accent, green, orange and
/// red.
public enum Colors {
  /// Tiles and hovered rows.
  static let fill = adaptive(light: .black.withAlphaComponent(0.065), dark: .white.withAlphaComponent(0.09))
  /// A row or button while pressed.
  static let fillPressed = adaptive(light: .black.withAlphaComponent(0.1), dark: .white.withAlphaComponent(0.13))
  /// A plain button's outline, and a name's field's, strong enough to show on a white group.
  static let controlStroke = adaptive(
    light: .black.withAlphaComponent(0.11),
    dark: .white.withAlphaComponent(0.08),
    strong: .secondaryLabelColor
  )
  /// Behind the prompt's code.
  static let fillSoft = adaptive(light: .black.withAlphaComponent(0.04), dark: .white.withAlphaComponent(0.06))
  /// A group of rows.
  static let group = adaptive(light: .white, dark: .white.withAlphaComponent(0.05))
  /// A group's edge.
  static let groupStroke = adaptive(
    light: .black.withAlphaComponent(0.065),
    dark: .white.withAlphaComponent(0.06),
    strong: .secondaryLabelColor
  )
  /// A selected segment, and a name's field.
  static let segment = adaptive(light: .white, dark: .white.withAlphaComponent(0.17))
  /// The person using this Mac, in the panel; and the one thing to do on glass.
  static let accentSoft = adaptive(
    light: PlatformColor.controlAccentColor.withAlphaComponent(0.10),
    dark: PlatformColor.controlAccentColor.withAlphaComponent(0.18)
  )
  /// The one thing to do on glass while pressed, a step past ``accentSoft``.
  static let accentHeld = adaptive(
    light: PlatformColor.controlAccentColor.withAlphaComponent(0.18),
    dark: PlatformColor.controlAccentColor.withAlphaComponent(0.28)
  )
  /// Words in the accent that are a button, on a wash of the accent or of grey, or on none: the accent, darker in light
  /// and lighter in dark, as alone it is hard to read there.
  static let accentInk = adaptive(
    light: PlatformColor(Color.accentColor.mix(with: .black, by: ControlLayout.accentInkDark, in: .device)),
    dark: PlatformColor(Color.accentColor.mix(with: .white, by: ControlLayout.accentInkLight, in: .device))
  )
  /// The stats and notes drawn on the picture: solid, never blurred.
  static let overlay = Color(platform: ink.withAlphaComponent(0.82))
  /// Text on an overlay.
  static let overlayText = Color(hex: 0xF5F5F7)

  /// A status that is live: sharing, watching.
  static let live = Color.green
  /// A status of the person's own doing: controlling.
  static let acting = Color.accentColor
  /// A status that waits: connecting, reconnecting, not answering. Also a viewer state's badge when it waits on
  /// someone or asks for care.
  static let waiting = Color.orange
  /// Behind a problem with a way forward, under this Mac's switch: a wash of ``waiting``.
  static let waitingSoft = adaptive(
    light: PlatformColor.systemOrange.withAlphaComponent(0.14),
    dark: PlatformColor.systemOrange.withAlphaComponent(0.18)
  )
  /// A viewer state's badge when it ended and nothing is pending. White on it is 3.3:1 in light, 5.2:1 in dark.
  static let badge = adaptive(light: PlatformColor(hex: 0x8E8E93), dark: PlatformColor(hex: 0x6C6C70))
  /// Symbols on the waiting orange: dark, as white on it is 2.3:1 and this is 7.8:1 in light, 8.1:1 in dark.
  static let onWaiting = Color(platform: ink)
  /// What can't be undone, such as forgetting a Mac.
  static let destructive = Color.red
  /// Words that do what can't be undone: the red, darker in light, where alone it is 3.6:1 on white and 3.2:1 on a
  /// list's ground, and this is 5.3 and 4.7:1.
  static let destructiveInk = adaptive(
    light: PlatformColor(destructive.mix(with: .black, by: ControlLayout.destructiveInkDark, in: .device)),
    dark: PlatformColor(destructive)
  )
  /// A status at rest.
  static let resting = Color(platform: .tertiaryLabelColor)
  /// The mark that says the device saves by the person's own choice, as in Low Power Mode: the state line's own quiet
  /// ink, so it reads as part of the state and not as a warning, and never as the green of a live picture.
  static let saving = secondaryLabel
  /// A tile's symbol: the system's label colour as a colour of its own. A symbol in SwiftUI's primary goes blank in an
  /// iOS sheet the moment the sheet starts to leave, while its words stay.
  static let label = Color(platform: .labelColor)
  /// Quiet words: the system's second label colour in dark, and a stronger one in light, as the system's is 3.1 to
  /// 3.9:1 on Echo's grounds there and this is at least 4.5:1 on each. SwiftUI's secondary is also drawn vibrant over a
  /// sheet's glass, so in a sheet that is glass at one height and opaque at another its words changed colour as it was
  /// dragged between them; this stays one colour at every height.
  static let secondaryLabel = Platform.pick(
    mac: adaptive(
      light: .black.withAlphaComponent(0.56),
      dark: .white.withAlphaComponent(0.55),
      strong: .black.withAlphaComponent(0.72),
      strongDark: .white.withAlphaComponent(0.72)
    ),
    mobile: adaptive(
      light: quietInk.withAlphaComponent(0.76),
      dark: .secondaryLabelColor,
      strong: .secondaryLabelColor
    )
  )
  /// A note with something to do about it: on iOS in the main text's colour, as the system's grey is 3.4:1 on white.
  static let noteToActOn = Platform.pick(mac: secondaryLabel, mobile: label)
  /// Quieter still, as a dimmed row's symbol: the system's third label colour, for the same reason.
  static let tertiaryLabel = Color(platform: .tertiaryLabelColor)
  /// The dimming over a paused picture.
  static let pausedDim = Color.black.opacity(ViewerLayout.paused)
  /// The picture's tint while files dragged over it would go there.
  static let dropTint = Color.accentColor.opacity(ViewerLayout.dropTint)
  /// The words under a paused picture's chip.
  static let pausedText = Color.white.opacity(ViewerLayout.pausedText)
  /// Words and symbols on the accent colour.
  static let onAccent = Color.white
  /// A key cap's face in a line of words: a fill that follows the appearance.
  static let keyCapFill = HierarchicalShapeStyle.quaternary
  /// A key of the keys row while a finger presses it.
  static let keyPressed = HierarchicalShapeStyle.tertiary
  /// A control's small drop shadow, its strength set where it is used.
  static let shadow = Color.black
  /// Dark words and symbols on a light colour.
  static let ink = PlatformColor(hex: 0x161618)
  // The colour of the system's second label on iOS in light, at the system's own strength 60%.
  private static let quietInk = PlatformColor(hex: 0x3C3C43)

  /// A colour of its own in light and in dark, and `strong`, where there is one, while the person asks for more
  /// contrast: in both, or in dark `strongDark` where that is its own. Each is made anew as it is drawn, as a system
  /// colour given an alpha is a plain colour from then on: made once, a tint of the accent would stay the old one after
  /// the person picks another.
  static func adaptive(
    light: @autoclosure @escaping @Sendable () -> PlatformColor,
    dark: @autoclosure @escaping @Sendable () -> PlatformColor,
    strong: @autoclosure @escaping @Sendable () -> PlatformColor? = nil,
    strongDark: @autoclosure @escaping @Sendable () -> PlatformColor? = nil
  ) -> Color {
    #if os(macOS)
      Color(
        nsColor: NSColor(name: nil) { appearance in
          switch appearance.bestMatch(from: appearances) {
          case .accessibilityHighContrastAqua: strong() ?? light()
          case .accessibilityHighContrastDarkAqua: strongDark() ?? strong() ?? dark()
          case .darkAqua: dark()
          default: light()
          }
        }
      )
    #else
      Color(
        uiColor: UIColor { traits in
          let isDark = traits.userInterfaceStyle == .dark
          if traits.accessibilityContrast == .high, let strong = (isDark ? strongDark() : nil) ?? strong() {
            return strong
          }
          return isDark ? dark() : light()
        }
      )
    #endif
  }

  #if os(macOS)
    private static let appearances: [NSAppearance.Name] = [
      .aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua,
    ]
  #endif
}
