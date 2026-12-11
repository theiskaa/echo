import SwiftUI

/// One key of the keys row (``KeyRowFill``): pressed as a real key is, down as the finger lands and up as it lifts, so
/// a held arrow repeats, with its glyph and name shown above the finger while it presses. Its word or glyph stands with
/// its ink, not its line, at the cell's middle (``KeyInk``), and locked, with the bar under it, the two centred as one.
/// Its press is a gesture state: the gesture's end, which a press and lift in one moment leave as the only sign, sends
/// the lift, and the state's reset, which comes after it and also as the system takes the touch, sends a cancel, which
/// lets the key up and never counts as a tap, and after a lift finds nothing down. A key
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
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var glyphSize = KeyRowLayout.glyphSize
  @ScaledMetric(relativeTo: Typography.rowKeyWordStyle) private var wordSize = KeyRowLayout.wordSize
  @Environment(\.keyInk) private var keyInk

  var body: some View {
    face
      .frame(width: side, height: side)
      .keyRowFill(latch: cap.latch, pressed: pressed || cap.isOn)
      .gesture(press)
      .onChange(of: pressed) { _, pressed in
        if !pressed {
          send(.cancel(cap.key))
        }
      }
      .onDisappear { send(.cancel(cap.key)) }
      .anchorPreference(key: KeyRowPopups.self, value: .bounds) { anchor in
        pressed ? [KeyRowPopup(kind: .callout(cap), anchor: anchor)] : []
      }
      .sensoryFeedback(.impact(weight: .light), trigger: pressed) { _, pressed in
        haptics && pressed && !cap.key.isArrow
      }
      .sensoryFeedback(.impact(weight: .medium), trigger: cap.latch) { _, latch in
        haptics && latch == .locked
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(cap.name)
      .accessibilityValue(cap.value ?? "")
      .accessibilityHint(cap.hint ?? "")
      .accessibilityAddTraits(cap.isToggle ? [.isButton, .isToggle] : .isButton)
      .accessibilityAction { send(.activate(cap.key)) }
      .accessibilityShowsLargeContentViewer {
        KeyRowGlyph(face: cap.face)
      }
  }

  // The glyph with its ink at the middle, and, locked, the bar under it, the two moved up together by half the bar's
  // room so they stand centred as one.
  private var face: some View {
    let ink = ink
    let locked = cap.latch == .locked
    let lift = locked ? (KeyRowLayout.lockBarGap + KeyRowLayout.lockBar.height) / 2 : .zero
    return ZStack {
      KeyRowGlyph(face: cap.face)
        .offset(y: ink.offset - lift)
      Capsule()
        .fill(Palette.onAccent)
        .frame(width: KeyRowLayout.lockBar.width, height: KeyRowLayout.lockBar.height)
        .offset(y: ink.height / 2 + KeyRowLayout.lockBarGap + KeyRowLayout.lockBar.height / 2 - lift)
        .opacity(locked ? 1 : 0)
    }
  }

  // Where the face's ink stands in its line; a symbol's is drawn centred already.
  private var ink: KeyInk {
    switch cap.face {
    case .word(let word): keyInk(word, wordSize)
    case .glyph(let glyph): keyInk(glyph, glyphSize)
    case .symbol, .arrows: KeyInk(offset: .zero, height: glyphSize)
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
