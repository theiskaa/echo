import SwiftUI

/// The four arrows as one key of the keys row, a joystick, drawn at rest as a ring with four arrowheads round a dot
/// (``ArrowsGlyph``). Its quarters would be under the touch minimum, so it isn't tapped but slid on: it tells where the
/// finger is from the stick's middle (``JoystickPull``), and the stage presses the arrow the slide points at. While a
/// finger is on it the key shows pressed, as any key, and a dial above the thumb shows the knob following the finger
/// and the arrow going lit (``ArrowDial``), as the finger hides the key; the row's other keys stay as they are. An
/// arrow that goes with no finger on the key, as VoiceOver sends one, lights the key. Its touch is a gesture state, as
/// a key's is (``KeyRowKeyFace``).
struct ArrowJoystickFace: View {
  /// The joystick, with its four arrows as its parts.
  let cap: KeyRowCap
  /// Its cell across, as every key's.
  let width: CGFloat
  /// Its height, as every key's.
  let height: CGFloat
  /// The arrow going to the Mac; nil while none is.
  let lit: KeyRowKey?
  /// How many arrows have gone, each repeat counted.
  let count: Int
  let send: (KeyRowEvent) -> Void
  // Where the finger is from the stick's middle, while one is on the key, and the middle, which trails it.
  @State private var slide: CGSize?
  @State private var pull = JoystickPull()
  // Whether the dial is still going, after the finger lifted.
  @State private var leaves = false
  private let leaving = Wait.dialLeaves()
  @Environment(\.keyRowPressFeed) private var presses
  @Environment(\.isEnabled) private var isEnabled
  @Environment(\.onPicture) private var onPicture
  #if DEBUG
    @Environment(\.arrowsHeld) private var shownHeld
  #endif

  var body: some View {
    KeyRowGlyph(face: cap.face)
      .modifier(KeyRowPressed(pressed: held))
      .foregroundStyle(ink)
      .frame(width: width, height: height)
      .keyRowFill(latch: nil, pressed: held, circle: KeyRowFit.highlight(key: height))
      .animation(Motion.strong(lit == nil ? Motion.lightOut : Motion.lightIn), value: lit)
      // The whole cell takes the finger, its corners too.
      .contentShape(Rectangle())
      .modifier(KeyRowPressing(feed: presses, cap: cap, slack: nil, tell: touched))
      .anchorPreference(key: KeyRowPopups.self, value: .bounds) { anchor in
        held || leaves
          ? [KeyRowPopup(kind: .dial(lit: lit, count: count, knob: knob, leaves: !held), anchor: anchor)] : []
      }
      .task(id: leaves) {
        if leaves, await leaving.lasts() {
          leaves = false
        }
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

  // Lit while an arrow goes with no finger on it, as the dial shows it lit under one; quiet by its ink, as a key's is,
  // while it sends nothing.
  private var ink: Color {
    if lit != nil, !held {
      return Color.accentColor
    }
    return cap.quiet || !isEnabled
      ? Color.primary.opacity(KeyRowLayout.quiet(onPicture: onPicture)) : Color.primary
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

  // The touch lands, then each move says how far it is from the stick's middle.
  private func touched(_ change: KeyRowPressChange) {
    switch change {
    case .landed:
      send(.press(cap.key))
      send(.slide(.zero))
      leaves = false
      pull = JoystickPull()
      slide = .zero
    case .moved(_, let translation):
      let pulled = pull.pull(translation)
      send(.slide(pulled))
      slide = pulled
    case .lifted:
      send(.lift(cap.key))
      send(.cancel(cap.key))
      letGo()
    case .taken:
      send(.cancel(cap.key))
      letGo()
    }
  }

  private func letGo() {
    slide = nil
    leaves = true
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
            lit: lit,
            count: 1
          ) { _ in }
          .environment(\.arrowsHeld, lit != nil)
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
