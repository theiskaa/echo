import SwiftUI

/// The four arrows as one key of the keys row, where four keys don't fit: a cell with a chevron toward each side. Its
/// quarters would be under the touch minimum, so it isn't tapped but slid on: it tells where the finger is from where
/// it landed, and the stage presses the arrow the slide points at. The arrow going lights in the accent and gives a
/// small start each time it goes to the Mac, the first time and each repeat, a flick too; while a finger is on the pad
/// a dial above it shows the four with the one going lit, as the finger hides the pad. Its touch is a gesture state,
/// which resets as the finger lifts and as the system takes the touch alike, and the reset sends the lift, as does the
/// gesture's own end; a pad whose view goes while touched sends a cancel as it goes. VoiceOver offers the four arrows
/// as its actions.
struct ArrowPadFace: View {
  /// The pad, with its four arrows as its parts.
  let cap: KeyRowCap
  /// Its width and height.
  let side: CGFloat
  /// The arrow going to the Mac; nil while none is.
  let lit: KeyRowKey?
  /// How many arrows the row has sent, each repeat counted: each new one lights the arrow again.
  let beats: Int
  /// Whether a touch landing plays a haptic.
  let haptics: Bool
  let send: (KeyRowEvent) -> Void
  // Where the finger is from where it landed, while one is on the pad.
  @GestureState private var slide: CGSize?
  // How many times each arrow has lit up as it went, which gives it its start.
  @State private var flashes: [KeyRowKey: Int] = [:]

  var body: some View {
    ZStack {
      chevron(.up, KeyRowSymbols.padUp)
        .frame(maxHeight: .infinity, alignment: .top)
      chevron(.down, KeyRowSymbols.padDown)
        .frame(maxHeight: .infinity, alignment: .bottom)
      chevron(.left, KeyRowSymbols.padLeft)
        .frame(maxWidth: .infinity, alignment: .leading)
      chevron(.right, KeyRowSymbols.padRight)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
    .padding(KeyRowLayout.padInset)
    .frame(width: side, height: side)
    .rowKeyFace(latch: nil, pressed: slide != nil)
    .gesture(sliding)
    .onChange(of: slide == nil) { _, lifted in
      if lifted {
        send(.lift(cap.key))
      }
    }
    .onChange(of: beats) {
      if let lit {
        flashes[lit, default: .zero] += 1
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
      Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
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

  private func chevron(_ arrow: KeyRowKey, _ name: String) -> some View {
    Image(systemName: name)
      .font(Typography.rowPad)
      .foregroundStyle(arrow == lit ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.secondary))
      .symbolEffect(.bounce, value: flashes[arrow] ?? .zero)
  }
}
