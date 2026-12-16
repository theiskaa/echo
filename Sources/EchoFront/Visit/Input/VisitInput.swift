import EchoLink
import EchoViewer
import EchoWire

/// The person's input on its way to the shared Mac, with this device's clipboard: what was copied here goes just
/// before the ⌘V that pastes it, and copied text as control begins if the system lets Echo read without asking. A
/// paste is read a moment later, since the system may ask the person first and what caught the key must return at once;
/// input that comes meanwhile waits behind it, in order. Copied files or a picture are sent as a transfer, and the ⌘V
/// waits for them as ``PasteHold`` says; once that ran out, a ⌘V pressed while they are still on their way waits for
/// them as ``LatePaste`` says. A new copy that can't go pastes nothing, and says why.
@MainActor
package final class VisitInput {
  // What waits behind a ⌘V being read: input, or another ⌘V, which goes only if the first did, or once a late paste
  // lands, as otherwise it would paste what was on the other Mac's clipboard before.
  private enum Held {
    case input(InputMessage)
    case paste(Key)
  }

  private let clipboard: ClipboardSeam
  private let pasting: (ClipboardCopy) async -> PasteHold.Step
  private let missed: (PasteMiss) -> Void
  private let aim: (InputMessage) -> InputMessage?
  private let send: (InputMessage) -> Void
  private let lettingGo: (Bool) -> Void
  private let sendRepeat: (Key) -> Void
  private let endMoves: () -> Void
  private let held: () -> Modifiers
  private var waiting: [Held]?
  // Counts each ⌘V read and each let go that cut one short, so a ⌘V whose wait was cut sends nothing when it ends.
  private var holds = 0
  // The key of a ⌘V whose paste sent nothing, whose up is still to come and goes nowhere.
  private var unsentPaste: UInt16?
  private var late = LatePaste()
  /// This device's clipboard's change count as control was last let go, after which the other Mac's copy comes, text,
  /// files or a picture alike; nil before the first let go. Another let go with nothing sent between keeps the count
  /// of the first, so a copy made here between them is still newer than what the other Mac sends back.
  private(set) var released: Int?
  // When a let go goes (``LetGoRule``): the one place that decides it, for every front end.
  private var rule = LetGoRule()

  /// Creates the input.
  ///
  /// - Parameters:
  ///   - clipboard: This device's clipboard.
  ///   - pasting: Sends copied files or a picture, and returns how the ⌘V's wait for them ended.
  ///   - missed: Told why a ⌘V pasted nothing, as a new copy here couldn't go; nobody unless said.
  ///   - held: The modifiers the person holds now; none unless said.
  ///   - sendRepeat: Sends a held key's repeat, which a newer one or the key's up replaces while it waits; as any key
  ///     unless said.
  ///   - endMoves: Sends the move waiting for the screen's next refresh now, as the pointer's motion ended; nothing
  ///     unless said.
  ///   - lettingGo: Told just before each let go goes, whether the person asked for what the shared Mac copied with
  ///     it (``bring()``); nobody unless said.
  ///   - aim: Aims a message at the picture shown as it comes, before any wait, or drops it when it would land on no
  ///     picture of the display asked for; as it is unless said.
  ///   - send: Sends a message to the shared Mac.
  package init(
    clipboard: ClipboardSeam,
    pasting: @escaping (ClipboardCopy) async -> PasteHold.Step = { _ in .missed },
    missed: @escaping (PasteMiss) -> Void = { _ in },
    held: @escaping () -> Modifiers = { [] },
    sendRepeat: ((Key) -> Void)? = nil,
    endMoves: @escaping () -> Void = {},
    lettingGo: @escaping (Bool) -> Void = { _ in },
    aim: @escaping (InputMessage) -> InputMessage? = { $0 },
    send: @escaping (InputMessage) -> Void
  ) {
    self.clipboard = clipboard
    self.pasting = pasting
    self.missed = missed
    self.held = held
    self.sendRepeat = sendRepeat ?? { send(.key($0)) }
    self.endMoves = endMoves
    self.lettingGo = lettingGo
    self.aim = aim
    self.send = send
  }

  /// Sends a message, after a paste being read. A let go given here goes at once, whatever ``LetGoRule`` says, as a
  /// front end lets go of what may be held there while control goes on; the ⌘V being read, with the input behind it,
  /// never goes, nor one waiting for a late paste: nothing stays held there and nothing reaches a later session.
  ///
  /// - Parameter message: The message.
  /// - Returns: Whether it goes, now or after the paste: false for one that lands nowhere.
  @discardableResult
  package func input(_ message: InputMessage) -> Bool {
    // The up of a V whose paste sent nothing goes nowhere, as its down never went.
    if case .key(let key) = message, !key.down, key.code == unsentPaste {
      unsentPaste = nil
      return false
    }
    guard case .letGo = message else {
      if Self.movesOn(message) {
        late.drop()
      }
      // Aimed as it comes, so what waits behind a paste keeps the picture it was made on; only what goes counts as
      // sent.
      guard let aimed = aim(message) else {
        return false
      }
      rule.sent()
      if waiting == nil {
        send(aimed)
      } else {
        waiting?.append(.input(aimed))
      }
      return true
    }
    letGo()
    return true
  }

  /// Whether this device holds the other Mac now: controlling it, which the session going and the window's focus end,
  /// with its window in front. As it stops, one let go goes, however many of those come together (``LetGoRule``).
  ///
  /// - Parameter holding: Whether it does.
  /// - Returns: Whether a let go went.
  @discardableResult
  package func hold(_ holding: Bool) -> Bool {
    guard rule.hold(holding) else {
      return false
    }
    letGo()
    return true
  }

  /// The person took control in the visit, so a let go goes as it is paused or left, unless one went since.
  package func tookControl() {
    rule.took()
  }

  /// The visit is paused or left: a let go goes while this device held the Mac, or control was taken or anything sent
  /// since the last, and none for a visit only watched.
  package func release() {
    if rule.ending() {
      letGo()
    }
  }

  /// The person asked for what the shared Mac copied: a let go goes now, so it offers its copy, which then comes
  /// without Bring (``BringRule``).
  package func bring() {
    letGo(asked: true)
  }

  // The let go goes at once, and the ⌘V being read, with the input behind it, never goes, nor one waiting for a late
  // paste.
  private func letGo(asked: Bool = false) {
    late.drop()
    unsentPaste = nil
    if waiting != nil {
      waiting = nil
      holds += 1
    }
    if rule.sentSince || released == nil {
      released = clipboard.count()
    }
    rule.wentOut()
    lettingGo(asked)
    send(.letGo(LetGo()))
  }

  /// The pointer's motion ended, as a finger lifted off the trackpad on the glass: the move waiting for the screen's
  /// next refresh goes now, so the last true point lands at once.
  package func movesEnded() {
    endMoves()
  }

  /// Sends a held key's repeat. While a paste is being read it is dropped, never kept to go after it: a repeat that
  /// waited would land late, in a burst.
  ///
  /// - Parameter key: The key going down again.
  package func repeated(_ key: Key) {
    guard waiting == nil else {
      return
    }
    sendRepeat(key)
  }

  /// Sends what was copied here, then the ⌘V that pastes it: at once for text, and for files or a picture once they
  /// are on the other Mac's clipboard, if that is soon enough. With nothing new copied, it waits for a late paste.
  ///
  /// - Parameter key: The V key going down, with ⌘.
  package func paste(_ key: Key) {
    guard waiting == nil else {
      waiting?.append(.paste(key))
      return
    }
    waiting = []
    holds += 1
    let hold = holds
    // Unstructured: runs on the main actor once the tap or the view that caught the key has returned. It runs to its
    // end on its own, within the hold's patience at most, and sends only while no let go cut its wait short.
    Task {
      guard holds == hold else {
        return
      }
      let step = await pastes(clipboard.copiedForPaste(), with: key)
      guard holds == hold else {
        return
      }
      if step == .paste {
        send(.key(key))
      } else if step == .missed {
        unsentPaste = key.code
      }
      let held = waiting ?? []
      waiting = nil
      for next in held {
        switch next {
        case .input(.key(let up)) where !up.down && up.code == unsentPaste:
          unsentPaste = nil
        case .input(let message):
          if Self.movesOn(message) {
            late.drop()
          }
          send(message)
        case .paste(let other) where step == .paste: send(.key(other))
        case .paste(let other) where step == .late: late.press(other)
        case .paste: break
        }
      }
    }
  }

  /// Sends text read on this device for one paste, then that paste's V going down with ⌘, in order behind whatever
  /// waits: the copy is the paste's own, read as the person pasted, so no later paste changes what this one sends.
  ///
  /// - Parameters:
  ///   - copy: The text to paste; nil for the ⌘V alone, which pastes what the other Mac holds.
  ///   - key: The V key going down, with ⌘.
  package func paste(_ copy: ClipboardText?, with key: Key) {
    if let copy {
      late.drop()
      input(.clipboard(copy))
    }
    input(.key(key))
  }

  /// A paste that ran past its hold ended: the ⌘V pressed while it went goes now, if it put what was copied on the
  /// other Mac's clipboard, and is never sent otherwise.
  ///
  /// - Parameter end: How its transfer ended.
  /// - Returns: Whether that ⌘V went.
  @discardableResult
  func latePasteEnded(_ end: FileEnd) -> Bool {
    guard let key = late.ended(end) else {
      return false
    }
    send(.key(key))
    // Its own key up may have gone before it, with the input after it: this one keeps the V from staying down there,
    // with the modifiers held now, so the ⌘ let go of meanwhile doesn't make the next click there a ⌘-click. Never with
    // Fn, which only the Fn key carries.
    var modifiers = held()
    modifiers.remove(.function)
    if let up = Key(code: key.code, down: false, modifiers: modifiers) {
      send(.key(up))
    }
    return true
  }

  /// What was copied here and never reached the other Mac's clipboard goes again with the next ⌘V, unless something
  /// newer was looked at since.
  func again() {
    clipboard.again()
  }

  // Sends a copy ahead of its ⌘V: how the ⌘V's wait for it ended. A copy newer than a late paste on its way drops the
  // ⌘V waiting for that paste, and with nothing new the ⌘V waits for it, if one is on its way.
  private func pastes(_ copy: ClipboardCopy?, with key: Key) async -> PasteHold.Step {
    guard let copy else {
      return late.press(key) ? .late : .paste
    }
    late.drop()
    switch copy {
    case .text(let text):
      send(.clipboard(text))
      return .paste
    case .notAllowed:
      return .paste
    case .unusable(let miss):
      missed(miss)
      return .missed
    case .files, .picture:
      let step = await pasting(copy)
      if step == .late {
        late.wentLate()
      }
      return step
    }
  }

  // Whether the person moved on from a ⌘V waiting for a late paste: a press there, which may move the focus, or another
  // key or text typed, as a command's letter, which the paste would land after. A release, a move, a scroll or a
  // modifier, as the ⌘ of another ⌘V, moves nothing on.
  private static func movesOn(_ message: InputMessage) -> Bool {
    switch message {
    case .click(let click): click.down
    case .key(let key): key.down && !KeyCode.isModifier(key.code)
    case .text: true
    default: false
    }
  }

  /// Control began: text copied here goes ahead, if the system lets Echo read it without asking.
  package func arrive() {
    if let text = clipboard.copiedText() {
      input(.clipboard(text))
    }
  }

  /// Puts text copied on the shared Mac on this device's clipboard, which it sends as control is let go: only when
  /// nothing was copied here since that let go, so a newer copy here is never replaced.
  ///
  /// - Parameter text: The text.
  /// - Returns: Whether it went on.
  @discardableResult
  func write(_ text: ClipboardText) -> Bool {
    guard let released, released == clipboard.count() else {
      return false
    }
    clipboard.writeText(text)
    self.released = clipboard.count()
    return true
  }

  /// Puts files or a picture brought from the shared Mac on this device's clipboard; never sent back with a ⌘V. Only
  /// when nothing was copied here since `since`, the let go they were fetched after, the clipboard can be written now,
  /// and their fetch still claims its place, all looked at once, just before writing.
  ///
  /// - Parameters:
  ///   - files: The files, where they are kept, or the picture's PNG bytes.
  ///   - since: This device's clipboard's change count as their fetch was told.
  ///   - claim: Takes the clipboard for their fetch: false once it was cancelled or a newer copy took its place.
  /// - Returns: What became of them.
  func write(_ files: ClipboardFiles, since: Int, claim: () -> Bool) -> ClipboardPlacing {
    guard since == clipboard.count() else {
      return .newerHere
    }
    guard clipboard.writable() else {
      return .unavailable
    }
    guard claim() else {
      return .withdrawn
    }
    guard clipboard.writeFiles(files) else {
      return .unavailable
    }
    if released == since {
      released = clipboard.count()
    }
    return .placed
  }

  /// This device's clipboard's change count, which tells a copy made here since.
  var count: Int {
    clipboard.count()
  }
}
