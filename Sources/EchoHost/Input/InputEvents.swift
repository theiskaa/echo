import Carbon.HIToolbox
import CoreGraphics
import EchoLink
import EchoWire

/// The `CGEvent` for each input message, built exactly: the modifiers held, the button's own number, scroll in the
/// units macOS's own trackpad and wheel events use, and a tag on every event, so Echo drops what it posted itself.
enum InputEvents {
  // macOS posts trackpad scrolls with 10 points to a line; the line fields carry points over this.
  private static let pointsPerLine = 10.0
  // UTF-16 units a key event carries. AppKit text took 400 whole from one event, measured; some apps are said to keep
  // only the first 20 of what arrives, and smaller pieces cost nothing where text arrives whole.
  static let textPiece = 20
  // The four arrow keys, as macOS numbers them.
  private static let arrows = Set([kVK_LeftArrow, kVK_RightArrow, kVK_DownArrow, kVK_UpArrow].map { UInt16($0) })
  // What a keyboard's arrow carries as it is pressed, beside the modifiers held.
  private static let arrowFlags: CGEventFlags = [.maskSecondaryFn, .maskNumericPad]

  /// A key going down or up, with exactly its modifiers, whatever macOS would add of its own, but for an arrow's
  /// press, a repeat too: it carries what a keyboard's arrow does, fn and the numeric pad's flag, as macOS matches its
  /// own shortcuts on them, and ⌃↑ pressed without them doesn't open Mission Control. An arrow's release carries its
  /// modifiers alone, so once the key is up the session's flags are the modifiers held and nothing of the arrow's own.
  static func key(_ key: Key, repeating: Bool, source: CGEventSource) -> CGEvent? {
    let event = CGEvent(keyboardEventSource: source, virtualKey: key.code, keyDown: key.down)
    let own: CGEventFlags = key.down && arrows.contains(key.code) ? arrowFlags : []
    event?.flags = flags(key.modifiers)
      .union(own)
    event?.setIntegerValueField(.keyboardEventAutorepeat, value: repeating ? 1 : 0)
    return tagged(event)
  }

  /// A system action's shortcut as a keyboard types it (``SystemShortcut/keys(holding:)``), each key built as any key
  /// is (``key(_:repeating:source:)``): an arrow in it is pressed as a keyboard's arrow, and once its keys are up
  /// nothing but what the viewer holds is left.
  static func shortcut(_ shortcut: SystemShortcut, holding held: Modifiers, source: CGEventSource) -> [CGEvent] {
    shortcut.keys(holding: held)
      .compactMap { key($0, repeating: false, source: source) }
  }

  /// One text message as the events that type it: one character sent while the viewer holds ⌘, ⌃, ⌥ or ⇧ goes as the
  /// key that types it on this Mac's layout, down and up at once with those modifiers, and ⇧ when only ⇧ reaches it,
  /// so ⌘ and "z" undo whatever the layout; anything else goes as ``text(_:source:)``. A key that would make ⌃⌘Q,
  /// ⇧⌘Q or ⌥⇧⌘Q, which lock this Mac or log out of it, goes as nothing at all, whatever the viewer judged.
  ///
  /// - Parameters:
  ///   - text: The text.
  ///   - held: The modifiers the viewer holds.
  ///   - table: This Mac's keyboard layout.
  ///   - source: The event source.
  /// - Returns: The events, in order; none is posted.
  static func typed(_ text: String, held: Modifiers, table: LayoutTable, source: CGEventSource) -> [CGEvent] {
    guard text.count == 1, let character = text.first, let found = table.key(for: character, held: held) else {
      return Self.text(text, source: source)
    }
    guard !(CutOff.withQ(found.modifiers) != nil && table.isQ(found.code)) else {
      return []
    }
    return [true, false].compactMap { down in
      Key(code: found.code, down: down, modifiers: found.modifiers)
        .flatMap { key($0, repeating: false, source: source) }
    }
  }

  /// Typed text as key events that carry it, a key down and up for each piece: with no modifier, so a modifier the
  /// viewer holds never turns longer text, or a character no key types, into a shortcut.
  static func text(_ text: String, source: CGEventSource) -> [CGEvent] {
    pieces(of: text)
      .flatMap { piece in
        let units = Array(piece.utf16)
        return [true, false].compactMap { down in
          let event = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: down)
          event?.flags = []
          // Unsafe: the units outlive the call, which copies them, and their count is the length given.
          unsafe event?.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
          return tagged(event)
        }
      }
  }

  /// A character typed at this account's lock screen as a keyboard types it: as the key that types it on this Mac's
  /// layout, ⇧ pressed around it when only ⇧ reaches it, its press carrying its character too, so the password field
  /// reads the same whether it reads the key or the character. A character no key types goes as the character alone.
  /// No other modifier goes with it, and no release carries the character: one that comes up on a Mac unlocked
  /// meanwhile must say nothing of the password. A stroke not made whole is none, so no key goes down that can't come
  /// up.
  ///
  /// - Parameters:
  ///   - character: The character.
  ///   - table: This Mac's keyboard layout.
  ///   - source: The event source.
  /// - Returns: Its presses, then its releases, in order; none is posted, and both are empty if any couldn't be made.
  static func atLockScreen(
    _ character: Character,
    table: LayoutTable,
    source: CGEventSource
  ) -> (presses: [CGEvent], releases: [CGEvent]) {
    let units = Array(String(character).utf16)
    // Each key's event, only its press of the character's own key carrying the character; nil if any can't be made.
    let made = { (keys: [Key?]) -> [CGEvent]? in
      var events: [CGEvent] = []
      for key in keys.compactMap({ $0 }) {
        guard let event = Self.key(key, repeating: false, source: source) else {
          return nil
        }
        let carries = key.down && key.code != UInt16(kVK_Shift)
        // Unsafe: the units outlive the call, which copies them, and their count is the length given.
        unsafe event.keyboardSetUnicodeString(stringLength: carries ? units.count : 0, unicodeString: units)
        events.append(event)
      }
      return events
    }
    // A character no key types goes on key 0 carrying it, as typed text does.
    let found = table.layout.key(for: character, command: false)
    let code = found?.code ?? 0
    let held: Modifiers = found?.shift == true ? .shift : []
    let around = found?.shift == true ? UInt16(kVK_Shift) : nil
    let presses = made([
      around.flatMap { Key(code: $0, down: true, modifiers: .shift) },
      Key(code: code, down: true, modifiers: held),
    ])
    let releases = made([
      Key(code: code, down: false, modifiers: held),
      around.flatMap { Key(code: $0, down: false, modifiers: []) },
    ])
    guard let presses, let releases else {
      return ([], [])
    }
    return (presses, releases)
  }

  /// A key alone, as one stroke: its press, then its release.
  ///
  /// - Parameters:
  ///   - code: The key's code.
  ///   - source: The event source.
  /// - Returns: Its press and its release, or neither where either can't be made, so a press never goes without its
  ///   release; none is posted.
  static func stroke(_ code: Int, source: CGEventSource) -> (presses: [CGEvent], releases: [CGEvent]) {
    let make = { (down: Bool) in
      Key(code: UInt16(code), down: down, modifiers: [])
        .flatMap { key($0, repeating: false, source: source) }
    }
    guard let press = make(true), let release = make(false) else {
      return ([], [])
    }
    return ([press], [release])
  }

  /// Text cut into pieces of at most ``textPiece`` UTF-16 units, only between characters: a character longer than
  /// that goes whole, on its own.
  static func pieces(of text: String) -> [Substring] {
    var pieces: [Substring] = []
    var start = text.startIndex
    var units = 0
    for index in text.indices {
      let length = text[index].utf16.count
      if units + length > textPiece, index > start {
        pieces.append(text[start..<index])
        start = index
        units = 0
      }
      units += length
    }
    if start < text.endIndex {
      pieces.append(text[start...])
    }
    return pieces
  }

  /// The pointer moving to `point`, a drag while a button is held: of `other` for a button besides the primary and the
  /// secondary.
  static func move(
    to point: CGPoint,
    buttons: PointerButtons,
    other: UInt8 = Click.middle,
    modifiers: Modifiers,
    source: CGEventSource
  ) -> CGEvent? {
    let (type, button): (CGEventType, CGMouseButton) =
      if buttons.contains(.left) {
        (.leftMouseDragged, .left)
      } else if buttons.contains(.right) {
        (.rightMouseDragged, .right)
      } else if buttons.contains(.other) {
        (.otherMouseDragged, .center)
      } else {
        (.mouseMoved, .left)
      }
    let event = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: point, mouseButton: button)
    if type == .otherMouseDragged {
      event?.setIntegerValueField(.mouseEventButtonNumber, value: Int64(other))
    }
    event?.flags = flags(modifiers)
    return tagged(event)
  }

  /// A button going down or up at `point`, as its own number, with its click count.
  static func click(_ click: Click, at point: CGPoint, modifiers: Modifiers, source: CGEventSource) -> CGEvent? {
    let (type, button): (CGEventType, CGMouseButton) =
      switch (click.button, click.down) {
      case (0, true): (.leftMouseDown, .left)
      case (0, false): (.leftMouseUp, .left)
      case (1, true): (.rightMouseDown, .right)
      case (1, false): (.rightMouseUp, .right)
      case (_, true): (.otherMouseDown, .center)
      case (_, false): (.otherMouseUp, .center)
      }
    let event = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: point, mouseButton: button)
    event?.setIntegerValueField(.mouseEventButtonNumber, value: Int64(click.button))
    event?.setIntegerValueField(.mouseEventClickState, value: Int64(click.count))
    event?.flags = flags(modifiers)
    return tagged(event)
  }

  /// A scroll at `point`: lines for a mouse wheel; points for a trackpad, with the whole points in the wheel fields and
  /// what is left over carried to the next scroll in `remainder`, so slow scrolling isn't rounded away, and the
  /// scroll's own distance, fractions and all, in the fixed-point fields, so neither counts any distance twice.
  static func scroll(
    _ scroll: Scroll,
    at point: CGPoint,
    modifiers: Modifiers,
    remainder: inout (x: Double, y: Double),
    source: CGEventSource
  ) -> CGEvent? {
    let dx = Double(scroll.dx) / Scroll.unit
    let dy = Double(scroll.dy) / Scroll.unit
    let event: CGEvent?
    if scroll.lines {
      event = CGEvent(
        scrollWheelEvent2Source: source,
        units: .line,
        wheelCount: 2,
        wheel1: Int32(dy.rounded(.towardZero)),
        wheel2: Int32(dx.rounded(.towardZero)),
        wheel3: 0
      )
      event?.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: dy)
      event?.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: dx)
    } else {
      let x = dx + remainder.x
      let y = dy + remainder.y
      let wholeX = x.rounded(.towardZero)
      let wholeY = y.rounded(.towardZero)
      remainder = (x - wholeX, y - wholeY)
      event = CGEvent(
        scrollWheelEvent2Source: source,
        units: .pixel,
        wheelCount: 2,
        wheel1: Int32(wholeY),
        wheel2: Int32(wholeX),
        wheel3: 0
      )
      event?.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: Int64(wholeY))
      event?.setIntegerValueField(.scrollWheelEventPointDeltaAxis2, value: Int64(wholeX))
      event?.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: dy / pointsPerLine)
      event?.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: dx / pointsPerLine)
    }
    event?.location = point
    event?.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase(scroll.phase))
    event?.setIntegerValueField(.scrollWheelEventMomentumPhase, value: Int64(scroll.momentum.rawValue))
    event?.flags = flags(modifiers)
    return tagged(event)
  }

  /// The event flags for exactly these modifiers.
  static func flags(_ modifiers: Modifiers) -> CGEventFlags {
    var flags: CGEventFlags = []
    if modifiers.contains(.shift) {
      flags.insert(.maskShift)
    }
    if modifiers.contains(.control) {
      flags.insert(.maskControl)
    }
    if modifiers.contains(.option) {
      flags.insert(.maskAlternate)
    }
    if modifiers.contains(.command) {
      flags.insert(.maskCommand)
    }
    if modifiers.contains(.capsLock) {
      flags.insert(.maskAlphaShift)
    }
    if modifiers.contains(.function) {
      flags.insert(.maskSecondaryFn)
    }
    return flags
  }

  // macOS's scroll phases, as `CGEvent` takes them.
  private static func phase(_ phase: ScrollPhase) -> Int64 {
    switch phase {
    case .none: 0
    case .began: 1
    case .changed: 2
    case .ended: 4
    case .cancelled: 8
    case .mayBegin: 128
    }
  }

  private static func tagged(_ event: CGEvent?) -> CGEvent? {
    event?.setIntegerValueField(.eventSourceUserData, value: InputTag.value)
    return event
  }
}
