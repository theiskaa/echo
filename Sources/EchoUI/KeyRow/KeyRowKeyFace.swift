import SwiftUI

/// One key of the keys row (``KeyRowFill``): pressed as a real key is, down as the finger lands and up as it lifts, so
/// a held arrow repeats. Its press is a gesture state: the gesture's end, which a press and lift in one moment leave as
/// the only sign, sends the lift, and the state's reset, which comes after it and also as the system takes the touch,
/// sends a cancel, which never counts as a tap. A key whose view goes while pressed sends a cancel as it goes. A button
/// can't be one: it tells only a tap, not the finger landing. In a middle that scrolls it is one: there a key can't go
/// down as the finger lands, and a button is what a scroll view lets go of as the finger starts to scroll; it tells the
/// middle of its touch (``KeyRowWaiting``), the landing as it shows pressed, the hold once it has stayed pressed, and
/// the lift as its action.
struct KeyRowKeyFace: View {
  /// The key.
  let cap: KeyRowCap
  /// Its width: a key's, or less where the row packs its keys closer.
  let width: CGFloat
  /// Its height: a key's.
  let height: CGFloat
  /// Whether its presses and locks play haptics.
  let haptics: Bool
  /// Where it tells its touch, in a middle that scrolls; nil where it presses as the finger lands.
  var waiting: KeyRowWaiting?
  /// How long a finger stays on it, in a middle that scrolls, before it counts as held.
  var hold = Wait.keyHold()
  let send: (KeyRowEvent) -> Void
  @GestureState private var pressed = false
  // Whether a finger is on it, as its button says, in a middle that scrolls.
  @State private var waitPressed = false
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var glyphSize = KeyRowLayout.glyphSize
  @ScaledMetric(relativeTo: Typography.rowKeyWordStyle) private var wordSize = KeyRowLayout.wordSize
  @Environment(\.keyInk) private var keyInk

  var body: some View {
    pressable
      .onDisappear { send(.cancel(cap.key)) }
      .anchorPreference(key: KeyRowPopups.self, value: .bounds) { anchor in
        touched ? [KeyRowPopup(kind: .callout(cap), anchor: anchor)] : []
      }
      .sensoryFeedback(.impact(weight: .light), trigger: touched) { _, pressed in
        haptics && pressed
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
        largeContent
      }
  }

  // What the Large Content Viewer shows under a long press at large text sizes: the face where it is a word, a glyph or
  // a symbol; More as its name with its ellipsis; a drawn face as its name beside the plain arrow it is drawn on.
  @ViewBuilder private var largeContent: some View {
    switch cap.face {
    case .more: Label(cap.name, systemImage: KeyRowSymbols.more)
    case .pageArrow(let up): Label(cap.name, systemImage: up ? KeyRowSymbols.up : KeyRowSymbols.down)
    case .word, .glyph, .symbol, .arrows: KeyRowGlyph(face: cap.face)
    }
  }

  // The key with its fill, pressed as the finger lands, or, in a middle that scrolls, as a button telling its touch.
  @ViewBuilder private var pressable: some View {
    if let waiting {
      Button {
        waiting.lift(cap.key)
      } label: {
        filled
      }
      .buttonStyle(KeyRowWaitStyle(pressed: $waitPressed))
      .onChange(of: waitPressed) { _, pressed in
        if pressed {
          waiting.land(cap.key)
        } else {
          waiting.end(cap.key)
        }
      }
      .task(id: waitPressed) {
        guard waitPressed, await hold.lasts() else {
          return
        }
        waiting.stay(cap.key)
      }
    } else {
      filled
        .gesture(press)
        .onChange(of: pressed) { _, pressed in
          if !pressed {
            send(.cancel(cap.key))
          }
        }
    }
  }

  private var filled: some View {
    face
      .frame(width: width, height: height)
      .keyRowFill(latch: cap.latch, pressed: touched || cap.isOn)
  }

  // Whether a finger is on it now.
  private var touched: Bool {
    pressed || waitPressed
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
    case .symbol, .pageArrow, .arrows, .more: KeyInk(offset: .zero, height: glyphSize)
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

#if DEBUG
  #Preview("At rest, held for the next key, locked, and on") {
    HStack(spacing: .zero) {
      ForEach(
        PreviewStates.keyRowLatched.caps([.escape, .command, .shift]) + PreviewStates.keyRowMore.caps([.more]),
        id: \.key
      ) { cap in
        KeyRowKeyFace(
          cap: cap,
          width: KeyRowFit.key(KeyRowLayout.key),
          height: KeyRowFit.key(KeyRowLayout.key),
          haptics: false
        ) { _ in }
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
