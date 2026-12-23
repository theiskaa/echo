import SwiftUI

/// The four arrows as one key of the keys row, a joystick, drawn at rest as the system's ring of four arrowheads round
/// a dot, at the row's one symbol size and weight. Its quarters would be under the touch minimum, so it isn't tapped
/// but slid on: it tells where the finger is from where it landed, and the stage presses the arrow the slide points at.
/// While a finger is on it the symbol lights in the accent on the accent's round highlight, as while an arrow goes, the
/// row dims its other keys, and a dial above the thumb shows the joystick larger with its knob following the finger
/// (``ArrowDial``), as the finger hides the key. Its touch is a gesture state, as a key's is (``KeyRowKeyFace``).
struct ArrowJoystickFace: View {
  /// The joystick, with its four arrows as its parts.
  let cap: KeyRowCap
  /// Its cell across, as every key's.
  let width: CGFloat
  /// Its height, as every key's.
  let height: CGFloat
  /// The arrow going to the Mac; nil while none is.
  let lit: KeyRowKey?
  let send: (KeyRowEvent) -> Void
  // Where the finger is from where it landed, while one is on the key.
  @State private var slide: CGSize?
  @Environment(\.keyRowPressFeed) private var presses
  @Environment(\.isEnabled) private var isEnabled
  #if DEBUG
    @Environment(\.arrowsHeld) private var shownHeld
  #endif

  var body: some View {
    KeyRowGlyph(face: cap.face)
      .foregroundStyle(ink)
      .frame(width: width, height: height)
      .background {
        Circle()
          .fill(Colors.accentHeld)
          .frame(width: KeyRowFit.highlight(key: height), height: KeyRowFit.highlight(key: height))
          .opacity(held ? 1 : 0)
      }
      .animation(Motion.strong(lit == nil ? Motion.lightOut : Motion.lightIn), value: lit)
      .animation(Motion.strong(held ? Motion.lightIn : Motion.lightOut), value: held)
      // The whole cell takes the finger, its corners too; the highlight alone is round.
      .contentShape(Rectangle())
      .modifier(KeyRowPressing(feed: presses, cap: cap, takesBack: false, tell: touched))
      .onDisappear { send(.cancel(cap.key)) }
      .preference(key: ArrowsHeld.self, value: held)
      .anchorPreference(key: KeyRowPopups.self, value: .bounds) { anchor in
        held ? [KeyRowPopup(kind: .dial(lit: lit, knob: knob), anchor: anchor)] : []
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(cap.name)
      .accessibilityHint(cap.hint ?? "")
      .accessibilityAddTraits(.isButton)
      .accessibilityActions {
        ForEach(cap.parts, id: \.key) { arrow in
          Button(arrow.name) { send(.activate(arrow.key)) }
        }
      }
      .accessibilityShowsLargeContentViewer {
        Label(cap.name, systemImage: KeyRowSymbols.arrows)
      }
  }

  // Lit while a finger holds it or an arrow goes; quiet by its ink, as a key's is, while it sends nothing.
  private var ink: Color {
    if held || lit != nil {
      return Color.accentColor
    }
    return cap.quiet || !isEnabled ? Color.primary.opacity(KeyRowLayout.quiet) : Color.primary
  }

  // Whether a finger is on it, or a sample shows it so.
  private var held: Bool {
    #if DEBUG
      slide != nil || shownHeld
    #else
      slide != nil
    #endif
  }

  // The knob's lean while a finger holds it.
  private var knob: CGSize? {
    slide.map(JoystickLook.knob)
  }

  // The touch lands, then each move says how far it is from where it landed.
  private func touched(_ change: KeyRowPressChange) {
    switch change {
    case .landed:
      slide = .zero
      send(.press(cap.key))
      send(.slide(.zero))
    case .moved(_, let translation):
      slide = translation
      send(.slide(translation))
    case .lifted:
      send(.lift(cap.key))
      send(.cancel(cap.key))
      slide = nil
    case .taken:
      send(.cancel(cap.key))
      slide = nil
    }
  }
}

#if DEBUG
  #Preview("At rest, and held with the up arrow going, light and dark") {
    LightAndDark {
      HStack(spacing: .zero) {
        ForEach([nil, PreviewStates.keyRowLitBeat.lit], id: \.self) { lit in
          ArrowJoystickFace(
            cap: PreviewStates.keyRowCap(.arrows),
            width: KeyRowFit.cell(KeyRowLayout.key),
            height: KeyRowFit.key(KeyRowLayout.key),
            lit: lit
          ) { _ in }
          .environment(\.arrowsHeld, lit != nil)
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
