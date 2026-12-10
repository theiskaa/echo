import SwiftUI

/// One key of the keys row (``RowKeyFace``): pressed as a real key is, down as the finger lands and up as it lifts, so
/// a held arrow repeats. Its press is a gesture state, which resets as the finger lifts and as the system takes the
/// touch alike, and the reset sends the up, as does the gesture's own end, which a press and lift in one moment leave
/// as the only sign; a repeated up sends nothing. A key whose view goes while pressed, as the row turns a page or
/// narrows, sends a cancel as it goes, which lets it up and never counts as a tap. VoiceOver, Full Keyboard Access and
/// Switch Control press it as a button, down and up together, and the Large Content Viewer shows its face big. A button
/// can't be one: it tells only a tap, not the finger landing.
struct KeyRowKeyFace: View {
  /// The key.
  let cap: KeyRowCap
  /// Its width and height.
  let side: CGFloat
  let send: (KeyRowEvent) -> Void
  @GestureState private var pressed = false

  var body: some View {
    KeyRowGlyph(face: cap.face)
      .frame(width: side, height: side)
      .rowKeyFace(latch: cap.latch, pressed: pressed)
      .gesture(press)
      .onChange(of: pressed) { _, pressed in
        if !pressed {
          send(.lift(cap.key))
        }
      }
      .onDisappear { send(.cancel(cap.key)) }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(cap.name)
      .accessibilityValue(cap.value ?? "")
      .accessibilityAddTraits(cap.isToggle ? [.isButton, .isToggle] : .isButton)
      .accessibilityAction { send(.activate(cap.key)) }
      .accessibilityShowsLargeContentViewer {
        KeyRowGlyph(face: cap.face)
      }
  }

  // Down as the finger lands, once; up as it lifts.
  private var press: some Gesture {
    DragGesture(minimumDistance: .zero)
      .updating($pressed) { _, pressed, _ in
        if !pressed {
          pressed = true
          send(.press(cap.key))
        }
      }
      .onEnded { _ in send(.lift(cap.key)) }
  }
}
