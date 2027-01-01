import SwiftUI

/// Echo's buttons: capsules, plain on a control face or filled with the accent, or quiet in a pane of glass; a circle
/// for a symbol alone.
struct CapsuleButtonStyle: ButtonStyle {
  enum Kind {
    /// The control face with a hairline: an action beside another, on the window.
    case plain
    /// Filled with the accent: the one thing to do, on the window.
    case primary
    /// A faint wash of the text's colour, for a button on glass, such as the transfer card's or the switch prompt's:
    /// it sits in the glass, where a control face or the accent would sit on it.
    case quiet
    /// A faint wash of the accent with the accent's words in semibold: the one thing to do on glass, such as Bring,
    /// or the answer Return gives.
    case quietDefault
    /// The neutral fill with faint words: a button that is off, where it is not drawn as its own kind faded
    /// (``whenOff``).
    case off

    /// A button on a page's ground that isn't the one thing to do, beside it or alone: the control face on the Mac's
    /// card, and on iOS's grey ground a quiet wash.
    static let secondary = Platform.pick(mac: Kind.plain, mobile: .quiet)
    /// What a button that is off is drawn as: on the Mac its own kind, faded; on iOS ``off`` at full strength, whose
    /// words read at 3:1 on its fill.
    static let whenOff: Kind? = Platform.pick(mac: nil, mobile: .off)
  }

  enum Size {
    /// A circle beside a small title.
    case mini
    /// In a row, a banner or a card.
    case small
    /// In a message, a prompt or a page.
    case large
    /// A page's one main action, such as opening the Mac it shows, always in its own weight.
    case page
    /// The main button at the foot of an introduction page.
    case introduction

    var height: CGFloat {
      switch self {
      case .mini: ControlLayout.miniButton
      case .small: ControlLayout.smallButton
      case .large: ControlLayout.largeButton
      case .page: ControlLayout.pageButton
      case .introduction: ControlLayout.introductionButton
      }
    }

    var padding: CGFloat {
      switch self {
      case .mini, .small: ControlLayout.smallButtonPadding
      case .large: ControlLayout.largeButtonPadding
      case .page, .introduction: ControlLayout.pageButtonPadding
      }
    }

    var minWidth: CGFloat? {
      switch self {
      case .mini, .small: nil
      case .large: ControlLayout.largeButtonMinWidth
      case .page, .introduction: ControlLayout.pageButtonMinWidth
      }
    }

    /// How far past its edge it takes a touch: a small one, where a finger needs more than its height.
    var touchRoom: CGFloat {
      switch self {
      case .mini: ControlLayout.miniTouchRoom
      case .small: ControlLayout.touchRoom
      case .large, .page, .introduction: .zero
      }
    }

    func font(strong: Bool) -> Font {
      switch self {
      case .mini: Typography.miniButton
      case .small: strong ? Typography.calloutTitle : Typography.callout
      case .large: strong ? Typography.headline : Typography.name
      case .page: Typography.pageButton
      case .introduction: Typography.introductionMain
      }
    }
  }

  /// The shape around the label.
  enum Outline {
    /// A capsule around words, as wide as they need or, filling, as wide as it is offered, however little.
    case pill(fills: Bool)
    /// A circle the capsule's height across, for a symbol alone, such as a card's ✕.
    case circle
  }

  var kind = Kind.plain
  var size = Size.small
  var outline = Outline.pill(fills: false)
  /// How wide a capsule is, whatever its words and its size's least, or a circle's side; nil for as its outline says.
  var width: CGFloat?

  @Environment(\.isEnabled) private var isEnabled
  @Environment(\.colorScheme) private var colorScheme

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(size.font(strong: kind == .quietDefault))
      // One line on the Mac. Where a capsule grows with its words, they wrap before they are cut.
      .lineLimit(ControlLayout.growsWithText ? nil : 1)
      .multilineTextAlignment(.center)
      .foregroundStyle(ink)
      .padding(.horizontal, padding)
      .padding(.vertical, isPill ? ControlLayout.wrappedButtonPadding : .zero)
      .frame(minWidth: width ?? minWidth, maxWidth: width ?? maxWidth, minHeight: height, maxHeight: maxHeight)
      .background {
        shape
          .fill(fill(pressed: configuration.isPressed))
          // A pressed primary darkens its fill only, as a native prominent button does; its label stays white.
          .brightness(configuration.isPressed && drawn == .primary ? ControlLayout.pressedDarken : 0)
          .overlay {
            if drawn == .plain {
              shape
                .strokeBorder(Colors.controlStroke, lineWidth: ControlLayout.hairline)
              if configuration.isPressed {
                shape
                  .fill(Colors.fillPressed)
              }
            }
          }
          .shadow(
            color: Colors.shadow.opacity(drawn == .plain && colorScheme == .light ? ControlLayout.buttonShadow : 0),
            radius: ControlLayout.buttonShadowRadius,
            y: ControlLayout.shadowDrop
          )
      }
      .opacity(isEnabled || drawn == .off ? 1 : ControlLayout.disabled)
      // A button that becomes usable, or stops being, says so in one soft step; a press answers at once.
      .animation(Motion.strong(Motion.crossFade), value: isEnabled)
      .modifier(HeldScale(isHeld: configuration.isPressed))
      .contentShape(touchShape)
      // The keyboard's focus ring follows the capsule, not the frame around it.
      #if os(macOS)
        .contentShape(.focusEffect, shape)
      #endif
      .modifier(PointerLight(outline: shape))
  }

  // A capsule, or a circle, at one line. Where its words wrap it keeps the corners of one line, so they stay clear of
  // its round ends rather than it rounding into a ball.
  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: height / 2)
  }

  // One line's height, or a circle's side.
  private var height: CGFloat {
    isPill ? size.height : width ?? size.height
  }

  // The kind it is drawn as: its own, or while it is off, the kind for that where there is one.
  private var drawn: Kind {
    isEnabled ? kind : Kind.whenOff ?? kind
  }

  // Under the label: the control face or the accent, or on glass a faint wash that deepens a step while held.
  private func fill(pressed: Bool) -> Color {
    switch drawn {
    case .plain: Colors.segment
    case .primary: Color.accentColor
    case .quiet: pressed ? Colors.fillPressed : Colors.fill
    case .quietDefault: pressed ? Colors.accentHeld : Colors.accentSoft
    case .off: Colors.fill
    }
  }

  private var ink: Color {
    switch drawn {
    case .plain, .quiet: Color.primary
    case .primary: Colors.onAccent
    case .quietDefault: Colors.accentInk
    case .off: Colors.secondaryLabel
    }
  }

  private var isPill: Bool {
    if case .pill = outline { true } else { false }
  }

  private var padding: CGFloat {
    switch outline {
    case .pill: size.padding
    case .circle: .zero
    }
  }

  private var minWidth: CGFloat? {
    switch outline {
    case .pill(let fills): fills ? nil : size.minWidth
    case .circle: size.height
    }
  }

  private var maxWidth: CGFloat? {
    switch outline {
    case .pill(let fills): fills ? .infinity : nil
    case .circle: size.height
    }
  }

  // A capsule's height is the least it takes where buttons grow with their words; a circle keeps its side.
  private var maxHeight: CGFloat? {
    switch outline {
    case .pill: ControlLayout.growsWithText ? nil : height
    case .circle: height
    }
  }

  // What takes a click or a touch: the capsule, and the room past its edge where it has any.
  private var touchShape: some Shape {
    shape
      .inset(by: -size.touchRoom)
  }
}

extension ButtonStyle where Self == CapsuleButtonStyle {
  /// A small plain capsule.
  static var capsule: CapsuleButtonStyle {
    CapsuleButtonStyle()
  }

  /// A capsule of a given kind and size, as wide as its words, as wide as it is offered where it fills, or `width`
  /// wide where one is given.
  static func capsule(
    _ kind: CapsuleButtonStyle.Kind,
    _ size: CapsuleButtonStyle.Size,
    fills: Bool = false,
    width: CGFloat? = nil
  ) -> CapsuleButtonStyle {
    CapsuleButtonStyle(kind: kind, size: size, outline: .pill(fills: fills), width: width)
  }

  /// A circle of a given kind and size, for a symbol alone, `side` across where one is given.
  static func circle(
    _ kind: CapsuleButtonStyle.Kind,
    _ size: CapsuleButtonStyle.Size,
    side: CGFloat? = nil
  ) -> CapsuleButtonStyle {
    CapsuleButtonStyle(kind: kind, size: size, outline: .circle, width: side)
  }
}

#if DEBUG
  #Preview("On the window, and in glass over a picture") {
    VStack(spacing: Spacing.l) {
      HStack(spacing: Spacing.s) {
        Button(PreviewStates.stayWord) {}
          .buttonStyle(.capsule(.plain, .large))
        Button(PreviewStates.bringWord) {}
          .buttonStyle(.capsule(.primary, .large))
        Button(PreviewStates.openWord) {}
          .buttonStyle(.capsule(.primary, .page))
      }
      .sampleOver(Colors.card)
      HStack(spacing: Spacing.s) {
        Button(PreviewStates.bringWord) {}
          .buttonStyle(.capsule(.quietDefault, .small))
        Button {
        } label: {
          Image(systemName: "xmark")
        }
        .buttonStyle(.circle(.quiet, .small))
        Button(PreviewStates.stayWord) {}
          .buttonStyle(.capsule(.quiet, .large))
        Button(PreviewStates.bringWord) {}
          .buttonStyle(.capsule(.quietDefault, .large))
      }
      .padding(CornerCardLayout.padding)
      .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Radius.cornerCard, style: .continuous))
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
