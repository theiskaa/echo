import EchoLink
import EchoViewer
import EchoWire

/// The person's input on its way to the shared Mac, with this device's clipboard: what was copied here goes with the
/// ⌘V that pastes it, and copied text as control begins if the system lets Echo read without asking.
///
/// A ⌘V's copy is read in its turn, and the input after it waits only while it is read. Text goes with its ⌘V as one
/// message. Files or a picture go as a transfer, and the ⌘V goes nowhere: the other Mac pastes them itself once they
/// are whole there, wherever its focus is then. One paste at a time, text or files, in the order pressed: a paste whose
/// copy is read while files are on their way waits for them to end, while the input after it goes on. A ⌘V with
/// nothing new copied pastes what the other Mac holds. What lands at a place is aimed at the picture shown as it comes,
/// before any wait, so the other Mac posts it only while that picture is still its place. As this device stops holding
/// the Mac while control goes on, with transfers on their way and nothing being read, the let go waits behind them, as
/// input after a ⌘V does, and the pastes land. A let go, or control
/// stopping, drops every paste being read or waiting, and the transfers on their way, and what was read is read afresh
/// by the next ⌘V, once those transfers ended: text goes again, and files whose transfer landed only once copied anew,
/// so it never pastes the other Mac's older copy in their place. As control stops, a let go goes whenever anything
/// went since the last, so the other Mac never pastes one after. A new copy that can't go pastes nothing, and says why.
/// Every V whose down went comes up there, whatever paste was pressed over it.
@MainActor
package final class VisitInput {
  // Where a ⌘V's copy stands: still to read from the clipboard, being handed over to it, or read, nil when nothing new
  // was copied.
  private enum Read {
    case clipboard
    case handed(HeldCopy)
    case read(PasteCopy?)
  }

  // What waits its turn: input, aimed as it came, or a ⌘V by its number.
  private enum Held {
    case input(InputMessage)
    case paste(Int, Key, Read)
  }

  /// Told each message as it goes to the other Mac, not as it waits behind a ⌘V: what may yet never go is never told.
  package var went: (InputMessage) -> Void = { _ in }

  private let clipboard: ClipboardSeam
  private let pasting: (PasteCopy) -> Void
  private let dropPastes: () -> Void
  private let missed: (PasteMiss) -> Void
  private let send: (InputMessage) -> Void
  private let lettingGo: (Bool, Int) -> Void
  private let sendRepeat: (Key) -> Void
  private let endMoves: () -> Void
  private let aim: (InputMessage) -> InputMessage?
  /// Whether the other Mac posts typing that waited out a stall, where only this visit's input moved its focus since.
  package let typesLate: () -> Bool
  /// Whether the other Mac's replies come late, after a silence just over a second (``Watching/repliesLate``).
  package let repliesLate: () -> Bool
  private var queue: [Held] = []
  // The number of the ⌘V whose copy is being read or taken now.
  private var reading: Int?
  // The number the last ⌘V was given.
  private var pastes = 0
  // Counts the let goes, so a read waited on as one went never goes on.
  private var turns = 0
  // The clipboard's number of each copy on its way, by its ⌘V's number, which a transfer that didn't paste gives back
  // to the clipboard to read again; kept past a let go until each one's end is heard.
  private var copies: [Int: Int] = [:]
  // The ⌘V numbers of the copies a let go dropped on their way, until each one's end is heard: a ⌘V reading the
  // clipboard meanwhile waits to read it, as that end says whether they are read again or went.
  private var dropped: Set<Int> = []
  // The pastes whose copies were read while files were on their way, or behind those that were, in the order pressed:
  // each goes once the files before it ended, its V's up after it. A ⌘V with nothing new copied waits only behind
  // another paste waiting.
  private var waiting: [(number: Int, key: Key, copy: PasteCopy?)] = []
  // The clipboard's number of the text the last ⌘V that went read, which a let go has read afresh.
  private var lastText: Int?
  // The keys of the ⌘Vs that sent nothing, in order, each of whose up is still to come and goes nowhere.
  private var unsent: [UInt16] = []
  // The keys whose down went to the other Mac and whose up hasn't: their up always goes.
  private var held: Set<UInt16> = []
  /// The modifiers the other Mac holds for what follows, once all that was handed in has gone: those of the newest key
  /// handed in, a ⌘V and an up that goes nowhere among them; none once everything held came up there, by a let go or
  /// as this device stopped holding the Mac for a moment (``hold(_:)``, ``controlStopped(returns:)``).
  package private(set) var modifiers: Modifiers = []
  // The modifiers of the last key that went to the other Mac, which it gives the text and clicks after it; none once a
  // let go went.
  private var given: Modifiers = []
  // The buttons whose press went to the other Mac and whose release hasn't, each with the press, and where the pointer
  // last went with one held, where a release this device makes for them lands.
  private var pressed: [UInt8: Click] = [:]
  private var pressedAt: Pointer?
  // The let go owed as this device stopped holding the Mac while transfers were on their way, with this device's
  // clipboard's change count then; nil while none is owed.
  private var owed: Int?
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
  ///   - pasting: Sends copied files or a picture as a paste, which the other Mac pastes itself; nothing unless said.
  ///   - dropPastes: Ends every paste's transfer waiting or under way, if that still changes anything, as their ⌘Vs are
  ///     dropped; nothing unless said.
  ///   - missed: Told why a ⌘V pasted nothing, as a new copy here couldn't go; nobody unless said.
  ///   - sendRepeat: Sends a held key's repeat, which a newer one or the key's up replaces while it waits; as any key
  ///     unless said.
  ///   - endMoves: Sends the move waiting for the screen's next refresh now, as the pointer's motion ended; nothing
  ///     unless said.
  ///   - lettingGo: Told just before each let go goes, whether the person asked for what the shared Mac copied with
  ///     it (``bring()``), and this device's clipboard's change count as it went, or as it was owed when it waited
  ///     behind transfers; nobody unless said.
  ///   - aim: Aims a message at the picture shown as it comes, before any wait, or drops it when it would land on no
  ///     picture of the display asked for; as it is unless said.
  ///   - typesLate: Whether the other Mac said it posts typing that waited out a stall; that it doesn't unless said.
  ///   - repliesLate: Whether the other Mac's replies come late, after a silence just over a second; never unless said.
  ///   - send: Sends a message to the shared Mac.
  package init(
    clipboard: ClipboardSeam,
    pasting: @escaping (PasteCopy) -> Void = { $0.done() },
    dropPastes: @escaping () -> Void = {},
    missed: @escaping (PasteMiss) -> Void = { _ in },
    sendRepeat: ((Key) -> Void)? = nil,
    endMoves: @escaping () -> Void = {},
    lettingGo: @escaping (Bool, Int) -> Void = { _, _ in },
    aim: @escaping (InputMessage) -> InputMessage? = { $0 },
    typesLate: @escaping () -> Bool = { false },
    repliesLate: @escaping () -> Bool = { false },
    send: @escaping (InputMessage) -> Void
  ) {
    self.clipboard = clipboard
    self.pasting = pasting
    self.dropPastes = dropPastes
    self.missed = missed
    self.sendRepeat = sendRepeat ?? { send(.key($0)) }
    self.endMoves = endMoves
    self.lettingGo = lettingGo
    self.aim = aim
    self.typesLate = typesLate
    self.repliesLate = repliesLate
    self.send = send
  }

  /// Sends a message, in order behind the ⌘Vs whose copies are being read, aimed as it comes. A let go given here goes
  /// at once, whatever ``LetGoRule`` says, as a front end lets go of what may be held there while control goes on; the
  /// pastes being read or on their way, with the input behind them, never go: nothing stays held there and nothing
  /// reaches a later session.
  ///
  /// - Parameter message: The message.
  /// - Returns: Whether it goes, now or after the ⌘Vs before it: false for one that lands nowhere, and for the up of a
  ///   V whose paste sent nothing.
  @discardableResult
  package func input(_ message: InputMessage) -> Bool {
    guard case .letGo = message else {
      // Aimed as it comes, so what waits behind a ⌘V keeps the picture it was made on; only what goes counts as sent.
      guard let aimed = aim(message) else {
        return false
      }
      if case .key(let key) = aimed {
        modifiers = key.modifiers
      }
      guard queue.isEmpty else {
        rule.sent()
        queue.append(.input(aimed))
        return true
      }
      return deliver(aimed)
    }
    letGo()
    return true
  }

  // Sends a message that went or waited: never the up of a V whose paste sent nothing, unless a down of that key went.
  @discardableResult
  private func deliver(_ message: InputMessage) -> Bool {
    if case .key(let key) = message, !key.down, !held.contains(key.code), let index = unsent.firstIndex(of: key.code) {
      unsent.remove(at: index)
      return false
    }
    rule.sent()
    transmit(message)
    return true
  }

  // Sends a message, keeping which keys are down there.
  private func transmit(_ message: InputMessage) {
    switch message {
    case .key(let key) where key.down:
      held.insert(key.code)
      given = key.modifiers
    case .key(let key):
      held.remove(key.code)
      given = key.modifiers
    case .paste(let paste):
      held.insert(paste.key.code)
      given = paste.key.modifiers
    case .click(let click) where click.down:
      if pressed.isEmpty {
        pressedAt = nil
      }
      pressed[click.button] = click
    case .click(let click):
      pressed[click.button] = nil
    case .pointer(let pointer) where !pressed.isEmpty:
      pressedAt = pointer
    case .letGo:
      held = []
      modifiers = []
      given = []
      pressed = [:]
      pressedAt = nil
    default:
      break
    }
    send(message)
    went(message)
  }

  /// Whether the other Mac gives what goes next exactly `modifiers`, as the last key that went there says: never one
  /// that went nowhere, as the V of a paste of files. While a ⌘V's copy is being read, only when every key waiting
  /// carries them too, as which of those go is only known after.
  ///
  /// - Parameter modifiers: The modifiers.
  /// - Returns: Whether it surely does.
  package func gives(_ modifiers: Modifiers) -> Bool {
    given == modifiers
      && queue.allSatisfy { queued in
        switch queued {
        case .input(.key(let key)), .paste(_, let key, _): key.modifiers == modifiers
        case .input: true
        }
      }
  }

  /// Whether this device holds the other Mac now: controlling it, which the session going and the window's focus end,
  /// with its window in front. As it stops, one let go goes, however many of those come together (``LetGoRule``):
  /// at once, unless it stops only for a moment and transfers of pastes pressed before it are on their way with nothing
  /// waiting to be read, when it waits for them to end, so they land; held again before then, none goes. Stopping for
  /// good, as the person chose to watch or the device locked, drops those transfers and lets go at once, a let go
  /// owed too.
  ///
  /// - Parameters:
  ///   - holding: Whether it does.
  ///   - forGood: Whether it stopped for good (``InputRoute/stopsForGood(_:_:)``); only for a moment unless said.
  /// - Returns: Whether a let go went now.
  @discardableResult
  package func hold(_ holding: Bool, forGood: Bool = false) -> Bool {
    guard rule.hold(holding) else {
      if holding {
        // Back before the transfers ended: they go on, and the let go is owed no more.
        owed = nil
      } else if let owed, forGood {
        letGo(since: owed)
        return true
      } else if owed == nil {
        drop()
      }
      return false
    }
    guard pastesOnTheirWay, !forGood else {
      letGo()
      return true
    }
    owe()
    return false
  }

  /// Whether a let go waits for transfers on their way (``hold(_:)``, ``controlStopped(returns:)``).
  package var owesLetGo: Bool {
    owed != nil
  }

  // Whether transfers of pastes are on their way, none of them dropped, with no ⌘V being read.
  private var pastesOnTheirWay: Bool {
    queue.isEmpty && copies.keys.contains { !dropped.contains($0) }
  }

  // The let go waits behind the transfers on their way, pressed before it: what went down on the Mac comes up now, as
  // nothing here follows it any more, a button where the pointer last went, and the let go goes once they ended
  // (``payOwed()``).
  private func owe() {
    owed = clipboard.count()
    for code in held.sorted() {
      if let up = Key(code: code, down: false, modifiers: []) {
        transmit(.key(up))
      }
    }
    modifiers = []
    let at = pressedAt
    for (button, press) in pressed.sorted(by: { $0.key < $1.key }) {
      let x = at?.x ?? press.x
      let y = at?.y ?? press.y
      guard var up = Click(button: button, down: false, count: press.count, x: x, y: y) else {
        continue
      }
      up.place = at?.place ?? press.place
      transmit(.click(up))
    }
  }

  // The let go owed goes once nothing pressed before it is still under way.
  private func payOwed() {
    guard let count = owed, queue.isEmpty, waiting.isEmpty, copies.keys.allSatisfy(dropped.contains) else {
      return
    }
    letGo(since: count)
  }

  /// The person took control in the visit, so a let go goes as it is paused or left, unless one went since.
  package func tookControl() {
    rule.took()
  }

  /// The visit is paused or left: a let go goes while this device held the Mac, or control was taken or anything sent
  /// since the last, and none for a visit only watched.
  package func release() {
    if rule.ending() {
      letGo(since: owed)
    } else {
      drop()
    }
  }

  /// Control stopped: every paste being read or on its way is dropped, and a let go goes if anything went since the
  /// last, as a paste made while this device didn't hold the Mac, so the other Mac pastes none of it. While it holds
  /// the Mac, that let go comes as it stops holding it (``hold(_:)``). A pause control comes back from, as a quiet
  /// link's, drops nothing while transfers are on their way and nothing waits to be read: the let go waits for them.
  ///
  /// - Parameter returns: Whether control comes back by itself, as after a pause.
  /// - Returns: Whether a let go went.
  @discardableResult
  package func controlStopped(returns: Bool = false) -> Bool {
    let waits = returns && pastesOnTheirWay
    guard rule.sentSince, !rule.holds else {
      if !waits {
        drop()
      }
      return false
    }
    guard !waits else {
      owe()
      return false
    }
    letGo(since: owed)
    return true
  }

  /// The person asked for what the shared Mac copied: a let go goes now, so it offers its copy, which then comes
  /// without Bring (``BringRule``).
  package func bring() {
    letGo(asked: true)
  }

  // The let go goes at once, after every paste being read or on its way is dropped; one owed counts the clipboard as
  // it was owed, so a copy made here since is newer than what the other Mac sends back. One the person asked for counts
  // the clipboard afresh, as what comes after it is theirs over a copy made here before it.
  private func letGo(asked: Bool = false, since count: Int? = nil) {
    owed = nil
    drop()
    if asked || rule.sentSince || released == nil {
      released = count ?? clipboard.count()
    }
    rule.wentOut()
    lettingGo(asked, count ?? clipboard.count())
    transmit(.letGo(LetGo()))
  }

  // Every paste being read or waiting is dropped with the input behind it, and the transfers on their way end if that
  // still changes anything. What was read is read afresh by the next ⌘V: text the last ⌘V sent, and what the pastes
  // dropped read; files on their way as their end says (``pasteEnded(_:_:)``), so files that landed stay read, and the
  // next ⌘V reads the clipboard only once that end came. What was kept for a copy read and waiting is let go of now; a
  // copy being read is let go of as its read ends. No up of a V that sent nothing is waited for any more.
  private func drop() {
    if let lastText {
      clipboard.again(lastText)
    }
    for case (_, _, let copy?) in waiting {
      clipboard.again(copy.number)
      copy.done()
    }
    for case .paste(_, _, let read) in queue {
      switch read {
      case .read(let copy?):
        clipboard.again(copy.number)
        copy.done()
      case .handed(let held):
        clipboard.again(held.number)
      case .clipboard, .read(nil):
        break
      }
    }
    if !copies.isEmpty {
      dropped.formUnion(copies.keys)
      dropPastes()
    }
    queue = []
    waiting = []
    lastText = nil
    reading = nil
    unsent = []
    turns += 1
  }

  /// The pointer's motion ended, as a finger lifted off the trackpad on the glass: the move waiting for the screen's
  /// next refresh goes now, so the last true point lands at once.
  package func movesEnded() {
    endMoves()
  }

  /// Sends a held key's repeat. While input waits behind a ⌘V being read it is dropped, never kept to go after it: a
  /// repeat that waited would land late, in a burst. Once the key's up went, as a let go waited behind files, none
  /// goes, so a repeat never puts the key back down there, and the repeats should stop.
  ///
  /// - Parameter key: The key going down again.
  /// - Returns: Whether the key is still down there.
  @discardableResult
  package func repeated(_ key: Key) -> Bool {
    guard held.contains(key.code) else {
      return false
    }
    if queue.isEmpty {
      sendRepeat(key)
    }
    return true
  }

  /// A ⌘V: what was copied here goes ahead of it, in its turn behind the ⌘Vs before it.
  ///
  /// - Parameters:
  ///   - key: The V key going down, with ⌘.
  ///   - copy: Files or a picture read for this ⌘V alone, as the person pasted; nil to read the clipboard, which finds
  ///     nothing new where the front end reads it inside the paste itself.
  package func paste(_ key: Key, copy: HeldCopy? = nil) {
    enqueue(key, copy.map(Read.handed) ?? .clipboard)
  }

  /// A ⌘V with text read on this device for it, as the person pasted: the text goes with it, in its turn.
  ///
  /// - Parameters:
  ///   - copy: The text to paste; nil for the ⌘V alone, which pastes what the other Mac holds, in its turn too.
  ///   - number: The number the clipboard read the text by, which a ⌘V dropped before it went gives back; 0 where
  ///     nothing goes again.
  ///   - key: The V key going down, with ⌘.
  package func paste(_ copy: ClipboardText?, number: Int = 0, with key: Key) {
    enqueue(key, .read(copy.map { PasteCopy(.text($0), number: number) }))
  }

  private func enqueue(_ key: Key, _ read: Read) {
    rule.sent()
    modifiers = key.modifiers
    pastes += 1
    queue.append(.paste(pastes, key, read))
    pump()
  }

  // Sends what waits, in order, as far as it may go now: a ⌘V goes once its copy is read, and the input after it waits
  // only until then.
  private func pump() {
    while let head = queue.first {
      switch head {
      case .input(let message):
        queue.removeFirst()
        deliver(message)
      case .paste(let number, let key, .read(let copy)):
        queue.removeFirst()
        guard Self.waits(copy, behindFiles: !copies.isEmpty, behindPastes: !waiting.isEmpty) else {
          paste(key, copy, number: number)
          continue
        }
        // Its V's up waits with it, as its ⌘V goes only once the files before it ended.
        unsent.append(key.code)
        waiting.append((number, key, copy))
      case .paste(let number, let key, let read):
        let waitsForDropped = if case .clipboard = read { !dropped.isEmpty } else { false }
        if reading == nil, !waitsForDropped {
          take(number, key, read)
        }
        return
      }
    }
    payOwed()
  }

  // Reads a ⌘V's copy a moment after it was pressed, as the system may ask the person first and what caught the key
  // must return at once; or waits for the copy read for it while its app hands it over.
  private func take(_ number: Int, _ key: Key, _ read: Read) {
    reading = number
    let turn = turns
    // Unstructured: runs on the main actor once the tap or the view that caught the key has returned, within the
    // copy's hand-over at most; what a let go meanwhile dropped is read again by the next ⌘V.
    Task {
      guard turns == turn else {
        return
      }
      let copy: PasteCopy? =
        switch read {
        case .handed(let held): await held.take()
        case .clipboard, .read: await clipboard.copiedForPaste()
        }
      guard turns == turn, case .paste(number, _, _) = queue.first else {
        if let copy {
          clipboard.again(copy.number)
          copy.done()
        }
        return
      }
      reading = nil
      queue[0] = .paste(number, key, .read(copy))
      pump()
    }
  }

  // A ⌘V whose turn came, with its copy: text goes with it at once, as one message the other Mac posts in one turn;
  // nothing new pastes what the other Mac holds; files or a picture go as a transfer the other Mac pastes itself, and
  // the ⌘V goes nowhere.
  private func paste(_ key: Key, _ copy: PasteCopy?, number: Int) {
    guard let copy else {
      transmit(.key(key))
      return
    }
    switch copy.copy {
    case .text(let text):
      copy.done()
      lastText = copy.number
      transmit(Self.pasted(text, with: key))
    case .notAllowed:
      copy.done()
      transmit(.key(key))
    case .unusable(let miss):
      copy.done()
      missed(miss)
      unsent.append(key.code)
    case .files, .picture:
      unsent.append(key.code)
      send(files: copy, number: number)
    }
  }

  // Files or a picture go as a transfer.
  private func send(files copy: PasteCopy, number: Int) {
    copies[number] = copy.number
    lastText = nil
    pasting(PasteCopy(copy.copy, number: number, done: copy.done))
  }

  // Text with the ⌘V that pastes it; a key that can't paste, which a ⌘V never is, goes as itself.
  private static func pasted(_ text: ClipboardText, with key: Key) -> InputMessage {
    guard let paste = PastedText(text, key: key) else {
      return .key(key)
    }
    return .paste(paste)
  }

  // Whether a ⌘V whose copy was read waits: text, files or a picture behind files on their way or pastes waiting, and
  // one pasting what the other Mac holds behind pastes waiting; one that can't go sends nothing, and says why at once.
  private static func waits(_ copy: PasteCopy?, behindFiles: Bool, behindPastes: Bool) -> Bool {
    switch copy?.copy {
    case .text, .files, .picture: behindFiles || behindPastes
    case .notAllowed, nil: behindPastes
    case .unusable: false
    }
  }

  // The pastes that waited for files go once those ended, in order: files as a transfer, which the pastes after them
  // wait for in turn; text with its ⌘V, and a ⌘V with nothing new or that may not be read as itself, each with its
  // V's up after it, whether that came here as it waited or is still to come, with the modifiers held now and not
  // those of its press: the other Mac keeps a key's modifiers for what follows, so one let go meanwhile would stay
  // down there. While a copy is being read the newest key may wait behind it, so the up leaves the other Mac the
  // modifiers it had before the paste, which what was handed in before that key still needs.
  private func goOn() {
    while copies.isEmpty, !waiting.isEmpty {
      let (number, key, copy) = waiting.removeFirst()
      let after = queue.isEmpty ? modifiers : given
      switch copy?.copy {
      case .files, .picture:
        if let copy {
          send(files: copy, number: number)
        }
        continue
      case .text(let text):
        lastText = copy?.number
        transmit(Self.pasted(text, with: key))
      case .notAllowed, nil:
        transmit(.key(key))
      case .unusable:
        // Never waits, as it sends nothing.
        copy?.done()
        continue
      }
      copy?.done()
      if let up = Key(code: key.code, down: false, modifiers: after) {
        transmit(.key(up))
      }
    }
  }

  /// A paste's transfer ended, a let go's drop among them: what it read goes again with the next ⌘V if it didn't
  /// paste, for a reason that may pass; and the pastes that waited for it go, a ⌘V that waited to read the clipboard
  /// once the last a let go dropped ended among them.
  ///
  /// - Parameters:
  ///   - number: The number of the ⌘V it was sent for.
  ///   - end: How it ended.
  func pasteEnded(_ number: Int, _ end: FileEnd) {
    guard let copy = copies.removeValue(forKey: number) else {
      return
    }
    if end.pastesAgain {
      clipboard.again(copy)
    }
    goOn()
    if dropped.remove(number) != nil, dropped.isEmpty {
      pump()
    }
    payOwed()
  }

  /// Control began: text copied here goes ahead, if the system lets Echo read it without asking.
  package func arrive() {
    if let text = clipboard.copiedText() {
      input(.clipboard(text))
    }
  }

  /// Puts text copied on the shared Mac on this device's clipboard, which it sends as control is let go: only when
  /// nothing was copied here since that let go, so a newer copy here is never replaced. On a device that takes copies
  /// as they are made, text that comes while it holds the Mac was copied there just now, and goes on whatever was
  /// copied here; while a let go waits for transfers, only when nothing was copied here since it stopped holding
  /// (``holding``). Never while the clipboard can't be written, as files aren't.
  ///
  /// - Parameters:
  ///   - text: The text.
  ///   - asMade: Whether this device takes copies as they are made (``BringAlone/asMade``).
  /// - Returns: Whether it went on.
  @discardableResult
  func write(_ text: ClipboardText, asMade: Bool = false) -> Bool {
    let count = clipboard.count()
    guard released == count || asMade && holding == count, clipboard.writable() else {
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

  /// This device's clipboard's change count as of which what the other Mac sends was copied as this device held it:
  /// now, while it holds the Mac with input sent since the last let go, as the Mac then holds it too; as it stopped
  /// holding, while the let go waits for transfers on their way and the Mac still holds; nil otherwise, as what comes
  /// then answers a let go.
  var holding: Int? {
    rule.holds && rule.sentSince ? clipboard.count() : owed
  }
}
