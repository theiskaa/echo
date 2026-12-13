import SwiftUI

/// The four arrows as one key of the keys row, a joystick (``ArrowJoystick``). Its quarters would be under the touch
/// minimum, so it isn't tapped but slid on: it tells where the finger is from where it landed, and the stage presses
/// the arrow the slide points at. While a finger is on it the key takes the accent's tint, its knob follows the finger
/// on a spring to the rim, where a haptic marks the edge, the row dims its other keys, and a dial above the thumb
/// shows the joystick larger, as the finger hides the key. Each arrow sent ticks too, from the row (``KeyRowBeat``).
/// Its touch is a gesture state, as a key's is (``KeyRowKeyFace``).
struct ArrowJoystickFace: View {
  /// The joystick, with its four arrows as its parts.
  let cap: KeyRowCap
  /// Its cell across, as every key's.
  let width: CGFloat
  /// Its height, as every key's.
  let height: CGFloat
  /// The arrow going to the Mac; nil while none is.
  let lit: KeyRowKey?
  /// Whether a touch landing plays a haptic.
  let haptics: Bool
  let send: (KeyRowEvent) -> Void
  // Where the finger is from where it landed, while one is on the key.
  @GestureState private var slide: CGSize?
  #if DEBUG
    @Environment(\.arrowsHeld) private var shownHeld
  #endif

  var body: some View {
    ArrowJoystick(lit: lit, held: held, knob: knob)
      .frame(width: KeyRowFit.highlight(key: height), height: KeyRowFit.highlight(key: height))
      .frame(width: width, height: height)
      // The whole cell takes the finger, its corners too; the well alone is round.
      .contentShape(Rectangle())
      .gesture(sliding)
      .onChange(of: slide == nil) { _, lifted in
        if lifted {
          send(.cancel(cap.key))
        }
      }
      .onDisappear { send(.cancel(cap.key)) }
      .preference(key: ArrowsHeld.self, value: held)
      .anchorPreference(key: KeyRowPopups.self, value: .bounds) { anchor in
        held ? [KeyRowPopup(kind: .dial(lit: lit, knob: knob), anchor: anchor)] : []
      }
      .sensoryFeedback(.impact(weight: .light), trigger: slide == nil) { _, lifted in
        haptics && !lifted
      }
      .sensoryFeedback(.impact(flexibility: .rigid), trigger: atEdge) { _, edge in
        haptics && edge
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(cap.name)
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

  // Whether the finger has taken the knob to the rim.
  private var atEdge: Bool {
    slide.map(JoystickLook.atEdge) ?? false
  }

  // The touch lands, then each move says how far it is from where it landed.
  private var sliding: some Gesture {
    DragGesture(minimumDistance: .zero)
      .updating($slide) { value, slide, _ in
        if slide == nil {
          send(.press(cap.key))
        }
        slide = value.translation
        send(.slide(value.translation))
      }
      .onEnded { _ in send(.lift(cap.key)) }
  }
}

#if DEBUG
  #Preview("At rest, and held with the up arrow going") {
    HStack(spacing: .zero) {
      ForEach([nil, PreviewStates.keyRowLitBeat.lit], id: \.self) { lit in
        ArrowJoystickFace(
          cap: PreviewStates.keyRowCap(.arrows),
          width: KeyRowFit.cell(KeyRowLayout.key),
          height: KeyRowFit.key(KeyRowLayout.key),
          lit: lit,
          haptics: false
        ) { _ in }
        .environment(\.arrowsHeld, lit != nil)
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
