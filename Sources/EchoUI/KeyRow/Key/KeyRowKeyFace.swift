import SwiftUI

/// One key of the keys row (``KeyRowFill``): pressed as a real key is, down as the finger lands and up as it lifts, so
/// a held arrow repeats. Its press is a gesture state: the gesture's end, which a press and lift in one moment leave as
/// the only sign, sends the lift, and the state's reset, which comes after it and also as the system takes the touch,
/// sends a cancel, which never counts as a tap. A key whose view goes while pressed sends a cancel as it goes, and so
/// does a key that acts as the finger lifts (``KeyRowKey/takesBack(panel:)``) when the finger slides off it, as off a
/// button; sliding back on presses it anew. A key pressed at the lift (``KeyRowKey/pressesAtLift``) tells its landing
/// and sends nothing until then, so a finger resting on it reads its name first; the lift presses it however long it
/// rested, as on iOS's own bars, whose Large Content Viewer names a button the same way. A button can't be one: it
/// tells only a tap, not the finger landing. In a middle that scrolls it is one: there a key can't go down as the
/// finger lands, and a button is what a scroll view lets go of as the finger starts to scroll; it tells the middle of
/// its touch (``KeyRowWaiting``), the landing as it shows pressed, the hold once it has stayed pressed, and the lift as
/// its action. On ⌘ the finger is told as it moves, so a hold that opened the Mac's commands can slide to one, and its
/// action shows them: in a middle that scrolls by the device's slide beside its button (``KeyRowSlideFeed``), which
/// also times its hold and tells the lift wherever the finger lifts.
struct KeyRowKeyFace: View {
  /// The key.
  let cap: KeyRowCap
  /// Its width: a key's cell.
  let width: CGFloat
  /// Its height: a key's, or a line's of the rail, which can be shorter.
  let height: CGFloat
  /// A key's height where its line is shorter, as on the rail, which its highlight and word keep where they fit.
  var full: CGFloat?
  /// Whether the panel of the Mac's commands is open, which the finger on ⌘ slides to.
  let panel: Bool
  /// Where it tells its touch, in a middle that scrolls; nil where it presses as the finger lands.
  var waiting: KeyRowWaiting?
  /// How long a finger stays on it before its name shows where that waits (``KeyRowCap/calloutRests``), and, in a
  /// middle that scrolls, before it counts as held.
  var hold = Wait.keyHold()
  let send: (KeyRowEvent) -> Void
  @State private var pressed = false
  // Whether a finger is on it, as its button says, in a middle that scrolls.
  @State private var waitPressed = false
  // Whether a finger has rested on it, on a key whose callout waits for that.
  @State private var rested = false
  // How many buttons it has had there.
  @State private var buttons = 0
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var glyphSize = KeyRowLayout.glyphSize
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var wordSize = KeyRowLayout.wordSize
  @Environment(\.isEnabled) private var isEnabled
  @Environment(\.keyInk) private var keyInk
  @Environment(\.onPicture) private var onPicture
  @Environment(\.keyFaceScale) private var faceScale
  @Environment(\.keysPageHidden) private var pageHidden
  @Environment(\.keysSettle) private var settles
  @Environment(\.keyRowSlideFeed) private var device
  @Environment(\.keyRowPressFeed) private var presses

  var body: some View {
    pressable
      // Nothing with no finger here: as a phone turns, the key's old place goes a second after its new one shows, where
      // a finger may hold it by then.
      .onDisappear {
        if touched {
          send(.cancel(cap.key))
        }
      }
      .anchorPreference(key: KeyRowPopups.self, value: .bounds) { anchor in
        touched && cap.showsCallout(panel: panel) && (rested || !cap.calloutRests)
          ? [KeyRowPopup(kind: .callout(cap), anchor: anchor)] : []
      }
      .task(id: touched) {
        rested = false
        if touched, cap.calloutRests, await hold.lasts() {
          rested = true
        }
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(cap.name)
      .accessibilityValue(cap.value ?? "")
      .accessibilityHint(cap.hint ?? "")
      .accessibilityAddTraits(cap.isToggle ? [.isButton, .isToggle] : .isButton)
      .accessibilityAction { send(.activate(cap.key)) }
      .accessibilityActions {
        if let commands = cap.commands {
          Button(commands) { send(.showCommands) }
        }
      }
      .accessibilityShowsLargeContentViewer {
        largeContent
      }
      .accessibilityHidden(while: pageHidden)
  }

  // What the Large Content Viewer shows under a long press at large text sizes: the face where it is a word or a
  // symbol; More as its name with its squares; a drawn face as its name beside the plain arrow it is drawn on.
  @ViewBuilder private var largeContent: some View {
    switch cap.face {
    case .more: Label(cap.name, systemImage: KeyRowSymbols.more)
    case .pageArrow(let up): Label(cap.name, systemImage: up ? KeyRowSymbols.up : KeyRowSymbols.down)
    case .word, .shortcut, .symbol, .arrows: KeyRowGlyph(face: cap.face)
    }
  }

  // The key with its fill, pressed as the finger lands, or, in a middle that scrolls, as a button telling its touch.
  @ViewBuilder private var pressable: some View {
    if let waiting {
      Button {
        if waiting.lift(cap.key) {
          buttons += 1
        }
      } label: {
        filled
      }
      .buttonStyle(KeyRowWaitStyle(pressed: $waitPressed))
      // A new button once a finger lifts while another stays, as one that holds ⇧ does: on iOS 26.5 a button in a
      // scroll view takes no second tap while another finger is on the view.
      .id(buttons)
      .allowsHitTesting(!settles)
      .onChange(of: waitPressed) { _, pressed in
        if pressed {
          waiting.land(cap.key)
        } else {
          waiting.end(cap.key)
          // A new button, too, as the row dims under a finger, whose lift would tap the old one once the row is back.
          if !isEnabled {
            buttons += 1
          }
        }
      }
      .task(id: waitPressed) {
        // A key the device's slide meets is held as the slide says.
        guard waitPressed, slideFeed == nil, await hold.lasts() else {
          return
        }
        waiting.stay(cap.key)
      }
      .modifier(KeyRowSlides(feed: slideFeed) { change in waiting.slide(cap.key, change) })
    } else {
      filled
        .modifier(
          KeyRowPressing(feed: presses, cap: cap, slack: slack, tell: touched)
        )
    }
  }

  private var filled: some View {
    face
      .modifier(KeyRowPressed(pressed: touched))
      .frame(width: width, height: height)
      .keyRowFill(latch: cap.latch, pressed: touched || cap.isOn, circle: circle)
      .contentShape(Rectangle())
  }

  // The round highlight's width: as the key's height grows, so does it; a key's own in a shorter line that holds it.
  private var circle: CGFloat {
    KeyRowFit.highlight(key: full ?? height, line: height)
  }

  // How far past it a finger may slide before it takes its press back; nil where it acted as the finger landed.
  private var slack: CGFloat? {
    guard cap.key.takesBack(panel: panel) else {
      return nil
    }
    return cap.key == .keyboard ? KeyRowLayout.nearSlack : KeyRowLayout.slack
  }

  // Where the device's slide meets the key, on ⌘ alone.
  private var slideFeed: KeyRowSlideFeed? {
    cap.commands == nil ? nil : device
  }

  // Whether a finger is on it now.
  private var touched: Bool {
    pressed || waitPressed
  }

  // The face with its ink at the middle, and, locked, the bar under it, the two moved up together by half the bar's
  // room so they stand centred as one.
  private var face: some View {
    let ink = ink
    let locked = cap.latch == .locked
    let lift = locked ? (KeyRowLayout.lockBarGap + KeyRowLayout.lockBar.height) / 2 : .zero
    return ZStack {
      KeyRowGlyph(face: cap.face, wordWidth: wordWidth)
        .offset(y: ink.offset - lift)
        // Quiet by its ink: on the row's glass the face's own opacity doesn't show.
        .foregroundStyle(faceInk)
      Capsule()
        .fill(Colors.onAccent)
        .frame(width: KeyRowLayout.lockBar.width, height: KeyRowLayout.lockBar.height)
        .offset(y: ink.height / 2 + KeyRowLayout.lockBarGap + KeyRowLayout.lockBar.height / 2 - lift)
        .opacity(locked ? 1 : 0)
    }
  }

  // A quiet face's ink, faded, as every key's is while the row sends nothing; any other's, as the fill sets it.
  private var faceInk: AnyShapeStyle {
    cap.quiet || !isEnabled
      ? AnyShapeStyle(Color.primary.opacity(KeyRowLayout.quiet(onPicture: onPicture))) : AnyShapeStyle(.foreground)
  }

  // The most a word takes across: the key's circle inside its inset.
  private var wordWidth: CGFloat {
    circle - KeyRowLayout.wordInset * 2
  }

  // Where the face's ink stands in its line; a symbol's is drawn centred already.
  private var ink: KeyInk {
    switch cap.face {
    case .word(let word): keyInk(word, wordSize * faceScale)
    case .shortcut, .symbol, .pageArrow, .arrows, .more: KeyInk(offset: .zero, height: glyphSize * faceScale)
    }
  }

  // Down as the finger lands or slides back on, or at the lift; up as it lifts, slides off or is taken. On ⌘, where the
  // finger is, in the row's room, as it moves.
  private func touched(_ change: KeyRowPressChange) {
    switch change {
    case .landed(let point):
      send(cap.key.pressesAtLift ? .landed(cap.key) : .press(cap.key))
      pressed = true
      if cap.commands != nil {
        send(.moved(cap.key, point))
      }
    case .moved(let point, _):
      if cap.commands != nil {
        send(.moved(cap.key, point))
      }
    case .lifted:
      if cap.key.pressesAtLift {
        send(.press(cap.key))
      }
      send(.lift(cap.key))
      send(.cancel(cap.key))
      pressed = false
    case .taken:
      send(.cancel(cap.key))
      pressed = false
    }
  }
}

#if DEBUG
  #Preview("At rest, held for the next key, locked, and on") {
    HStack(spacing: .zero) {
      ForEach(
        PreviewStates.keyRowLatched.caps([.escape, .command, .shift]) + PreviewStates.keyRowSwapped.caps([.more]),
        id: \.key
      ) { cap in
        KeyRowKeyFace(
          cap: cap,
          width: KeyRowFit.cell(KeyRowLayout.key),
          height: KeyRowFit.key(KeyRowLayout.key),
          panel: false
        ) { _ in }
      }
    }
    .sampleOver(PreviewStates.wallpaper)
  }
#endif
