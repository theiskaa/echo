import SwiftUI

/// One key of the keys row, on the design system's key cap face at the row's size: pressed as a real key is, down as
/// the finger lands and up as it lifts, so a held arrow repeats. Its press is a gesture state, which resets when the
/// system takes the touch as when it lifts, and the reset sends the up; a key that goes while pressed, as the row turns
/// a page or narrows, sends its up as it goes. A modifier draws its latch: once in the accent's tint with its glyph in
/// the accent, locked in the accent itself with its glyph in white, held as pressed. VoiceOver, Full Keyboard Access
/// and Switch Control press it as a button, down and up together, and the Large Content Viewer shows its face big. A
/// button can't be one: it tells only a tap, not the finger landing.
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
      .foregroundStyle(ink)
      .background(fill, in: shape)
      .contentShape(shape)
      .gesture(press)
      .onChange(of: pressed) { _, pressed in
        if !pressed {
          send(.lift(cap.key))
        }
      }
      // A key whose view goes while pressed has no gesture left to end.
      .onDisappear { send(.lift(cap.key)) }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(cap.name)
      .accessibilityValue(cap.value ?? "")
      .accessibilityAddTraits(cap.isToggle ? [.isButton, .isToggle] : .isButton)
      .accessibilityAction { send(.activate(cap.key)) }
      .accessibilityShowsLargeContentViewer {
        KeyRowGlyph(face: cap.face)
      }
  }

  // Down as the finger lands, once; up as it lifts, or as the system ends the touch and the state resets.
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

  private var ink: Color {
    switch cap.latch {
    case .locked: Palette.onAccent
    case .once: Color.accentColor
    default: Color.primary
    }
  }

  private var fill: AnyShapeStyle {
    switch (cap.latch, pressed) {
    case (.locked, _): AnyShapeStyle(Color.accentColor)
    case (.once, false): AnyShapeStyle(Palette.accentHeld)
    case (.held, _), (_, true): AnyShapeStyle(.tertiary)
    default: AnyShapeStyle(.quaternary)
    }
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: KeyRowLayout.keyCorner, style: .continuous)
  }
}
