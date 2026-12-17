import EchoLink
import EchoViewer
import EchoWire

/// The person's input on its way to the shared Mac, with this device's clipboard: what was copied here goes with the
/// ⌘V that pastes it, and copied text as control begins if the system lets Echo read without asking.
///
/// A ⌘V's copy is read in its turn, and the input after it waits only while it is read. Text goes with its ⌘V at once,
/// as one message.
/// Files or a picture go as a transfer, and the ⌘V goes nowhere: the other Mac pastes them itself once they are whole
/// there, wherever its focus is then, while the input after the ⌘V goes on; one at a time, in the order pressed. A ⌘V
/// with nothing new copied pastes what the other Mac holds. What lands at a place is aimed at the picture shown as it
/// comes, before any wait, so the other Mac posts it only while that picture is still its place. A let go, or control
/// stopping, drops every
/// paste being read or on its way, their transfers too, and what they read is read again by the next ⌘V; as control
/// stops, a let go goes whenever anything went since the last, so the other Mac never pastes one after. A new copy
/// that can't go pastes nothing, and says why.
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

  private let clipboard: ClipboardSeam
  private let pasting: (PasteCopy) -> Void
  private let dropPastes: () -> Void
  private let missed: (PasteMiss) -> Void
  private let send: (InputMessage) -> Void
  private let lettingGo: (Bool) -> Void
  private let sendRepeat: (Key) -> Void
  private let endMoves: () -> Void
  private let aim: (InputMessage) -> InputMessage?
  private var queue: [Held] = []
  // The number of the ⌘V whose copy is being read or taken now.
  private var reading: Int?
  // The number the last ⌘V was given.
  private var pastes = 0
  // Counts the let goes, so a read waited on as one went never goes on.
  private var turns = 0
  // The clipboard's number of each copy on its way, by its ⌘V's number, which a transfer that didn't paste gives back
  // to the clipboard to read again; let go of with a let go, which gives back what it drops.
  private var copies: [Int: Int] = [:]
  // The ⌘V that sent the newest copy to the other Mac, the clipboard's number of that copy, and whether it is text:
  // text goes at once, so files or a picture sent before it and pasted after it leave the older copy on the other
  // Mac's clipboard, and the text is read again by the next ⌘V. Files or a picture are pasted in the order sent,
  // never before those sent ahead of them.
  private var newest: (paste: Int, copy: Int, text: Bool)?
  // The keys of the ⌘Vs that sent nothing, in order, each of whose up is still to come and goes nowhere.
  private var unsent: [UInt16] = []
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
  ///     it (``bring()``); nobody unless said.
  ///   - aim: Aims a message at the picture shown as it comes, before any wait, or drops it when it would land on no
  ///     picture of the display asked for; as it is unless said.
  ///   - send: Sends a message to the shared Mac.
  package init(
    clipboard: ClipboardSeam,
    pasting: @escaping (PasteCopy) -> Void = { $0.done() },
    dropPastes: @escaping () -> Void = {},
    missed: @escaping (PasteMiss) -> Void = { _ in },
    sendRepeat: ((Key) -> Void)? = nil,
    endMoves: @escaping () -> Void = {},
    lettingGo: @escaping (Bool) -> Void = { _ in },
    aim: @escaping (InputMessage) -> InputMessage? = { $0 },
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

  // Sends a message that went or waited: never the up of a V whose paste sent nothing.
  @discardableResult
  private func deliver(_ message: InputMessage) -> Bool {
    if case .key(let key) = message, !key.down, let index = unsent.firstIndex(of: key.code) {
      unsent.remove(at: index)
      return false
    }
    rule.sent()
    send(message)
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
      if !holding {
        drop()
      }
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
    } else {
      drop()
    }
  }

  /// Control stopped: every paste being read or on its way is dropped, and a let go goes if anything went since the
  /// last, as a paste made while this device didn't hold the Mac, so the other Mac pastes none of it. While it holds
  /// the Mac, that let go comes as it stops holding it (``hold(_:)``).
  ///
  /// - Returns: Whether a let go went.
  @discardableResult
  package func controlStopped() -> Bool {
    guard rule.sentSince, !rule.holds else {
      drop()
      return false
    }
    letGo()
    return true
  }

  /// The person asked for what the shared Mac copied: a let go goes now, so it offers its copy, which then comes
  /// without Bring (``BringRule``).
  package func bring() {
    letGo(asked: true)
  }

  // The let go goes at once, after every paste being read or on its way is dropped.
  private func letGo(asked: Bool = false) {
    drop()
    if rule.sentSince || released == nil {
      released = clipboard.count()
    }
    rule.wentOut()
    lettingGo(asked)
    send(.letGo(LetGo()))
  }

  // Every paste being read or on its way is dropped with the input behind it: their transfers end if that still
  // changes anything, and what was read for them, and only that, is read again by the next ⌘V, as is text sent after
  // one still on its way, which may yet be pasted over it unheard. What was kept for a copy read and waiting is let go
  // of now; a copy being read is let go of as its read ends. No up of a V that sent nothing is waited for any more.
  private func drop() {
    if let newest, newest.text, copies.keys.contains(where: { $0 < newest.paste }) {
      clipboard.again(newest.copy)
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
    for copy in copies.values {
      clipboard.again(copy)
    }
    if !copies.isEmpty {
      dropPastes()
    }
    queue = []
    copies = [:]
    newest = nil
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
  /// repeat that waited would land late, in a burst.
  ///
  /// - Parameter key: The key going down again.
  package func repeated(_ key: Key) {
    guard queue.isEmpty else {
      return
    }
    sendRepeat(key)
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

  /// A ⌘V with text read on this device for it, as the person pasted: the text goes just before it, in its turn.
  ///
  /// - Parameters:
  ///   - copy: The text to paste; nil for the ⌘V alone, which pastes what the other Mac holds, as any key goes.
  ///   - number: The number the clipboard read the text by, which a ⌘V dropped before it went gives back; 0 where
  ///     nothing goes again.
  ///   - key: The V key going down, with ⌘.
  package func paste(_ copy: ClipboardText?, number: Int = 0, with key: Key) {
    guard let copy else {
      input(.key(key))
      return
    }
    enqueue(key, .read(PasteCopy(.text(copy), number: number)))
  }

  private func enqueue(_ key: Key, _ read: Read) {
    rule.sent()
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
        paste(key, copy, number: number)
      case .paste(let number, let key, let read):
        if reading == nil {
          take(number, key, read)
        }
        return
      }
    }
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

  // A ⌘V whose turn came, with its copy: text goes with it at once, as one message the other Mac posts in one turn, so
  // no paste of files lands between the text and its ⌘V there; nothing new pastes what the other Mac holds; files or a
  // picture go as a transfer the other Mac pastes itself, and the ⌘V goes nowhere.
  private func paste(_ key: Key, _ copy: PasteCopy?, number: Int) {
    guard let copy else {
      send(.key(key))
      return
    }
    switch copy.copy {
    case .text(let text):
      copy.done()
      newest = (number, copy.number, true)
      send(.paste(PastedText(text, key: key)))
    case .notAllowed:
      copy.done()
      send(.key(key))
    case .unusable(let miss):
      copy.done()
      missed(miss)
      unsent.append(key.code)
    case .files, .picture:
      unsent.append(key.code)
      copies[number] = copy.number
      newest = (number, copy.number, false)
      pasting(PasteCopy(copy.copy, number: number, done: copy.done))
    }
  }

  /// A paste's transfer ended: what it read goes again with the next ⌘V if it didn't paste, for a reason that may
  /// pass; pasted after newer text went, or maybe pasted, that text does. The end of a paste a let go dropped changes
  /// nothing.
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
    if end.mayHavePasted, let newest, newest.text, newest.paste > number {
      clipboard.again(newest.copy)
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
