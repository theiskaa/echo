import EchoFront
import EchoLink
import EchoWire

/// Pasting on the Mac: what was copied here, read inside the paste the person made, goes just ahead of its ⌘V.
extension StageInput {
  /// UIKit made its paste, of a ⌘V or of its menu's Paste: what was copied here is read now, inside it, and goes for
  /// that ⌘V alone, text just ahead of it and files or a picture as a paste the Mac makes itself once they are there,
  /// as a Mac's; in Line it is written into the line instead. With nothing new copied the ⌘V goes as a Mac's does. A
  /// new copy that can't go sends nothing, not even the ⌘V, which would paste the Mac's older copy in its place, and
  /// ``StageEvents/pasteMissed`` says why.
  func paste() {
    // In Line a paste writes what was copied here into the line, which goes only as the person inserts it; not into a
    // password field, where nothing waits. A copy that can't be written says why, as in Live.
    if lineEdits {
      if case .missed(let miss) = pasteIntoLine() {
        events.pasteMissed(miss)
      }
      return
    }
    guard controlling, let visit, !keys.refusesPaste else {
      return
    }
    let read: PasteRead?
    switch clipboard.pasting() {
    case .success(let copy):
      read = copy
    case .failure(let miss):
      keys.refusePaste()
      events.pasteMissed(miss)
      return
    case nil:
      read = nil
    }
    guard let pasted = keys.paste() else {
      unread(read)
      return
    }
    send(read, to: visit, down: pasted.down, up: pasted.up)
    if pasted.up != nil {
      keys.row { $0.use(held: $1) }
    }
  }

  /// The row's Paste, which pastes what was copied here and nothing else: it is read now, in the person's tap, which
  /// iOS may ask them to allow, and goes to the Mac ahead of a plain ⌘V, then V's up, whatever the row has latched.
  /// When nothing of it may go, as nothing was copied, its app marked it private or the person didn't allow the read,
  /// nothing at all goes, and the latches stay: the Mac's own clipboard is pasted only when the person picks it
  /// (``pasteMacCopy()``). While a V is held on the keyboard nothing is read and nothing goes, so each V that went
  /// down comes up; nor the first time it is asked for after what a pause kept apart, unless in a password field: it
  /// was to follow that, as a password a name and a Tab, and would land where that never went.
  ///
  /// - Returns: Whether it pasted, or why not.
  @discardableResult
  func pasteFromRow() -> RowPaste {
    guard let visit, controlling else {
      return .watching
    }
    if lineEdits {
      return pasteIntoLine()
    }
    guard !keys.holdsV else {
      return .keyHeld
    }
    guard secret || !words.hold.joins else {
      forgetTail()
      words.hold.closes()
      return .afterKept
    }
    let read: PasteRead
    switch clipboard.pastingFromRow() {
    case .success(let copy): read = copy
    case .failure(let miss): return .missed(miss)
    }
    guard let pasted = keys.rowPaste() else {
      unread(read)
      return .watching
    }
    send(read, to: visit, down: pasted.down, up: pasted.up)
    return .pasted
  }

  /// Writes what was copied here into Line's line, line breaks and all, which never press Return; it goes only as the
  /// person inserts it, and counts as no paste on the Mac, so the next ⌘V in Live still sends it.
  ///
  /// - Returns: Whether it was written, or why not.
  @discardableResult
  func pasteIntoLine() -> RowPaste {
    switch clipboard.pastingIntoLine() {
    case .success(let copy):
      writeLine(copy.text)
      return .pasted
    case .failure(let miss):
      return .missed(miss)
    }
  }

  /// The person picked the Mac's own clipboard: a plain ⌘V goes, then V's up, and nothing here is read; nothing
  /// while a V is held on the keyboard.
  func pasteMacCopy() {
    guard let visit, controlling, let pasted = keys.rowPaste() else {
      return
    }
    forgetTail()
    visit.paste(nil, with: pasted.down)
    sent(down: pasted.down, up: pasted.up, to: visit)
  }

  // A paste's keys go to the Mac and are noted: text copied here ahead of V's down; files or a picture, which the ⌘V
  // takes as it reads and the Mac pastes, the V going nowhere; or with nothing new copied, the ⌘V as a Mac's goes; then
  // V's up when it goes now.
  // What was typed before can no longer be fixed on the Mac.
  private func send(_ read: PasteRead?, to visit: VisitInput, down: Key, up: Key?) {
    forgetTail()
    switch read {
    case .text(let copy): visit.paste(copy, number: clipboard.lastRead, with: down)
    case .transfer(let copy): visit.paste(down, copy: copy)
    case nil: visit.paste(down)
    }
    sent(down: down, up: up, to: visit)
  }

  // What a paste read whose V never went is read again by the next ⌘V.
  private func unread(_ read: PasteRead?) {
    if read != nil {
      clipboard.unread()
    }
  }

  // A paste's V went down on the Mac, its up after it when it goes now, and both are noted. As any key, it may move the
  // Mac's focus from where waiting text was typed for.
  private func sent(down: Key, up: Key?, to visit: VisitInput) {
    typedMayMove()
    noted(.key(down))
    if let up {
      visit.input(.key(up))
      noted(.key(up))
    }
  }
}
