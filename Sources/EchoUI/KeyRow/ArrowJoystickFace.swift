import SwiftUI

/// The four arrows as one key of the keys row, a joystick (``ArrowJoystick``). Its quarters would be under the touch
/// minimum, so it isn't tapped but slid on: it tells where the finger is from where it landed, and the stage presses
/// the arrow the slide points at. While a finger is on it a dial above it shows the joystick larger, as the finger
/// hides the key. Its touch is a gesture state, as a key's is (``KeyRowKeyFace``).
struct ArrowJoystickFace: View {
  /// The joystick, with its four arrows as its parts.
  let cap: KeyRowCap
  /// Its width and height.
  let side: CGFloat
  /// The arrow going to the Mac; nil while none is.
  let lit: KeyRowKey?
  /// Whether a touch landing plays a haptic.
  let haptics: Bool
  let send: (KeyRowEvent) -> Void
  // Where the finger is from where it landed, while one is on the key.
  @GestureState private var slide: CGSize?

  var body: some View {
    ArrowJoystick(lit: lit)
      .frame(width: side, height: side)
      .keyRowFill(latch: nil, pressed: slide != nil)
      .gesture(sliding)
      .onChange(of: slide == nil) { _, lifted in
        if lifted {
          send(.cancel(cap.key))
        }
      }
      .onDisappear { send(.cancel(cap.key)) }
      .anchorPreference(key: KeyRowPopups.self, value: .bounds) { anchor in
        slide == nil ? [] : [KeyRowPopup(kind: .dial(lit: lit), anchor: anchor)]
      }
      .sensoryFeedback(.impact(weight: .light), trigger: slide == nil) { _, lifted in
        haptics && !lifted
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
  #Preview("At rest, and with the up arrow going") {
    HStack(spacing: .zero) {
      ForEach([nil, PreviewStates.keyRowLitBeat.lit], id: \.self) { lit in
        ArrowJoystickFace(
          cap: PreviewStates.keyRowCap(.arrows),
          side: KeyRowFit.key(KeyRowLayout.key),
          lit: lit,
          haptics: false
        ) { _ in }
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
