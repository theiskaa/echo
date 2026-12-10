import SwiftUI

/// The four arrows as one key of the keys row, where four keys don't fit: a key cap with a chevron toward each side.
/// Its quarters would be under the touch minimum, so it isn't tapped but slid on: it tells where the finger is from
/// where it landed, and the stage presses the arrow the slide points at. Its touch is a gesture state, which resets as
/// the finger lifts and as the system takes the touch alike, and the reset sends the lift, as does the gesture's own
/// end; a pad whose view goes while touched sends a cancel as it goes. VoiceOver offers the four arrows as its
/// actions.
struct ArrowPadFace: View {
  /// The pad, with its four arrows as its parts.
  let cap: KeyRowCap
  /// Its width and height.
  let side: CGFloat
  let send: (KeyRowEvent) -> Void
  // Where the finger is from where it landed, while one is on the pad.
  @GestureState private var slide: CGSize?

  var body: some View {
    ZStack {
      chevron("chevron.up")
        .frame(maxHeight: .infinity, alignment: .top)
      chevron("chevron.down")
        .frame(maxHeight: .infinity, alignment: .bottom)
      chevron("chevron.left")
        .frame(maxWidth: .infinity, alignment: .leading)
      chevron("chevron.right")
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
    .onDisappear { send(.cancel(cap.key)) }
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

  private func chevron(_ name: String) -> some View {
    Image(systemName: name)
      .font(Typography.rowPad)
      .foregroundStyle(.secondary)
  }
}
