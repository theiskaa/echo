import SwiftUI

/// One key of the keys row (``RowKeyFace``): pressed as a real key is, down as the finger lands and up as it lifts, so
/// a held arrow repeats, with its glyph and name shown above the finger while it presses. Its press is a gesture state,
/// which resets as the finger lifts and as the system takes the touch alike, and the reset sends the up, as does the
/// gesture's own end, which a press and lift in one moment leave as the only sign; a repeated up sends nothing. A key
/// whose view goes while pressed, as the row narrows or More's tray closes, sends a cancel as it goes, which lets it up
/// and never counts as a tap. Where the device plays haptics and the person keeps them on, a light tap goes with each
/// press and a firmer one as a modifier locks. VoiceOver, Full Keyboard Access and Switch Control press it as a button,
/// down and up together, and the Large Content Viewer shows its face big. A button can't be one: it tells only a tap,
/// not the finger landing.
struct KeyRowKeyFace: View {
  /// The key.
  let cap: KeyRowCap
  /// Its width and height.
  let side: CGFloat
  /// Whether its presses and locks play haptics.
  let haptics: Bool
  let send: (KeyRowEvent) -> Void
  @GestureState private var pressed = false

  var body: some View {
    KeyRowGlyph(face: cap.face)
      .frame(width: side, height: side)
      .rowKeyFace(latch: cap.latch, pressed: pressed || cap.isOn)
      .gesture(press)
      .onChange(of: pressed) { _, pressed in
        if !pressed {
          send(.lift(cap.key))
        }
      }
      .onDisappear { send(.cancel(cap.key)) }
      .anchorPreference(key: KeyRowPopups.self, value: .bounds) { anchor in
        pressed ? [KeyRowPopup(kind: .callout(cap), anchor: anchor)] : []
      }
      .sensoryFeedback(.impact(weight: .light), trigger: pressed) { _, pressed in
        haptics && pressed
      }
      .sensoryFeedback(.impact(weight: .medium), trigger: cap.latch) { _, latch in
        haptics && latch == .locked
      }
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
