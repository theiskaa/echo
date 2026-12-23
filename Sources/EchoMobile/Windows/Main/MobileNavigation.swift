import EchoFront
import EchoLink
import EchoUI

/// Where the window on iOS stands: the row the person chose and which of the list of Macs and the page is in front, as
/// the preferences keep them; what shows of the two side by side; the visit they stepped aside from to another page;
/// and where leaving the visit under way lands. Each step is one thing the person did or that happened to the visit. It
/// is given what it needs of the visit as it shows and of the Macs listed, and one that may take the visit's picture
/// out of the window says what becomes of its sound. ``MobileController`` takes the steps, keeps the choice, and opens,
/// mutes and leaves the visits. Pure.
nonisolated struct MobileNavigation: Equatable, Sendable {
  /// What becomes of the visit's sound.
  enum Sound: Equatable {
    /// It stays as it is.
    case unchanged
    /// It is muted then and there, its picture having left the window: only a press on its speaker brings it back.
    case muted
  }

  /// The person's choice: the row, and which is in front while the window is one column wide.
  private(set) var choice: MobileChoice
  /// What the system's sidebar button, or the system as it lays the two out, last made of the list and the page while
  /// the window has room for both.
  private(set) var columns = MobileColumnsChoice()
  /// The opening of the visit the person last stepped aside from to another page (``VisitShown/opening``), which shows
  /// in its place while the choice is not its row.
  private(set) var aside: Int?
  // What the visit knew its Mac by when it was opened or last moved on: while the choice is still that Mac, it is the
  // visit's.
  private var visited: String?
  // Which was in front as the visit was opened, where leaving it lands until its Mac lets this device in.
  private var began = MobileFront.list
  /// Whether the visit's Mac has let this device in since it was opened.
  private(set) var letIn = false

  /// Creates it as the window opens, before any visit.
  ///
  /// - Parameter choice: The person's choice as it was kept.
  init(_ choice: MobileChoice) {
    self.choice = choice
  }

  /// A Mac was chosen in the list: the visit to it shows again with the list put away, or its page shows, taking the
  /// window from a visit to another Mac, which goes on behind it until that page's Open lets it go. Only a visit whose
  /// Mac has a row to come back by steps aside so, as one shown where it was asked for has no other place. A sheet, or
  /// the list beside the picture, covers a visit for a moment only, and mutes nothing.
  ///
  /// - Parameters:
  ///   - mac: The Mac; nil for one the list no longer holds, which leaves nothing chosen.
  ///   - visit: The visit as it shows, if one does.
  ///   - macs: The Macs listed.
  /// - Returns: What becomes of the visit's sound.
  mutating func select(_ mac: ListedMac?, over visit: VisitShown?, in macs: [ListedMac]) -> Sound {
    choice = MobileChoice(chosen: mac.map { .mac(choiceID: $0.choiceID) }, front: .page)
    aside = nil
    guard let visit, !visit.ended else {
      return .unchanged
    }
    if visit.choiceID == mac?.choiceID {
      keep(.page, onStage: MobileColumnsChoice.onStage(visit, steppedAside: false))
      return .unchanged
    }
    guard visit.listed(in: macs) != nil else {
      return .unchanged
    }
    aside = visit.opening
    return .muted
  }

  /// The visit under way shows again where it was left, the list put away: on its Mac's row, or, for a Mac no look
  /// lists, where such a visit shows.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows, if one does; one that ended isn't shown again.
  ///   - macs: The Macs listed.
  mutating func showVisit(_ visit: VisitShown?, in macs: [ListedMac]) {
    guard let visit, !visit.ended else {
      return
    }
    choice = MobileChoice(chosen: .mac(choiceID: visit.listed(in: macs)?.choiceID ?? visit.choiceID), front: .page)
    aside = nil
    keep(.page, onStage: MobileColumnsChoice.onStage(visit, steppedAside: false))
  }

  /// The list comes in front, which leaves the visit's picture. The row chosen stays.
  ///
  /// - Returns: What becomes of the visit's sound.
  mutating func backToList() -> Sound {
    choice.front = .list
    return .muted
  }

  /// Whether Back leaves the visit before the list comes in front. Back is a page's way out, so it leaves a visit that
  /// ended, once its page said how. One nothing answered stays, as the home says what to check on its Mac.
  ///
  /// - Parameter visit: The visit as it shows, if one does.
  /// - Returns: Whether it is left.
  func backLeaves(_ visit: VisitShown?) -> Bool {
    choice.front == .page && visit?.ended == true && visit?.unanswered == false
  }

  /// The visit was left. One its Mac let in at any time ends on the home, where that Mac is a row again. One left
  /// before that, cancelled while it connects or pairs or closed on how it ended, goes back to where it was opened: the
  /// home for a row and for a Mac added in the sheet for adding one, and the Mac's page for Open on it. With room for
  /// both, the page beside the list stays the Mac's; a Mac added in the sheet that no look lists leaves nothing chosen.
  mutating func left() {
    if choice.chosen == .add {
      choice.chosen = nil
    }
    choice.front = letIn ? .list : began
  }

  /// Which is in front as a Mac is opened now, for ``begin(_:after:from:)``: the list for its row, the page for Open on
  /// it, and the list for one added in the sheet for adding a Mac, which stands over the home.
  ///
  /// - Parameter sheetIsUp: Whether that sheet is up.
  /// - Returns: The list or the page.
  func opensFrom(sheetIsUp: Bool) -> MobileFront {
    sheetIsUp ? .list : choice.front
  }

  /// A Mac is about to be opened: its row is chosen, or the page for adding a Mac while no look lists it, where its
  /// visit shows until one does or the Mac says which it is. Its page comes in front, and nothing stands aside any
  /// more.
  ///
  /// - Parameter mac: The Mac as listed; nil while no look lists it.
  mutating func open(_ mac: ListedMac?) {
    choice = MobileChoice(chosen: mac.map { .mac(choiceID: $0.choiceID) } ?? .add, front: .page)
    aside = nil
  }

  /// A visit was asked for. Where it was opened is kept for when it is left, its Mac not yet having let this device in,
  /// only if a new visit began: asked for the Mac already visited, that visit shows and keeps both.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows now, if one does.
  ///   - serial: The serial of the visit that showed before it was asked for; nil with none.
  ///   - place: Which was in front as it was asked for (``opensFrom(sheetIsUp:)``).
  /// - Returns: Whether a new visit began.
  mutating func begin(_ visit: VisitShown?, after serial: Int?, from place: MobileFront) -> Bool {
    visited = visit?.choiceID
    guard visit?.serial != serial else {
      return false
    }
    began = place
    letIn = false
    return true
  }

  /// The visit's Mac let this device in.
  mutating func wasLetIn() {
    letIn = true
  }

  /// Try Again starts the visit that ended again, so its next picture takes the window as a new visit's does.
  mutating func startsAgain() {
    columns.visitStartsAgain()
    aside = nil
  }

  /// The visit moved on, or was left. The choice, while it is still the visit's, goes on with it
  /// (``Chosen/following(_:to:)``). While it is the page for adding a Mac the visit was typed on, it moves to its Mac's
  /// row once that Mac let this device in and is listed: by then the visit says which Mac it is, as a look couldn't
  /// when it was typed; so does a visit a scan began. A choice the person made over the visit stays theirs.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows now, if one does.
  ///   - macs: The Macs listed.
  mutating func visitMoved(to visit: VisitShown?, in macs: [ListedMac]) {
    let known = visited
    visited = visit?.choiceID
    guard let visit else {
      return
    }
    choice.chosen = choice.chosen?.following(known, to: visit.choiceID)
    if choice.chosen == .add, visit.typed || visit.scanned, visit.letIn,
      let mac = visit.listed(in: macs)
    {
      choice.chosen = .mac(choiceID: mac.choiceID)
    }
  }

  /// A Mac was forgotten. Its page, if it is the one chosen, gives way to the visit under way, or with none to the
  /// home, where the Mac no longer is.
  ///
  /// - Parameters:
  ///   - choiceID: The Mac's ``ListedMac/choiceID``.
  ///   - visit: The visit as it shows, if one does.
  ///   - macs: The Macs listed.
  /// - Returns: What becomes of the visit's sound.
  mutating func forgot(_ choiceID: String, over visit: VisitShown?, in macs: [ListedMac]) -> Sound {
    guard choice.chosen == .mac(choiceID: choiceID) else {
      return .unchanged
    }
    guard let visit, !visit.ended else {
      return backToList()
    }
    showVisit(visit, in: macs)
    return .unchanged
  }

  /// The paired Macs were first read since the window opened. A kept choice of a Mac that isn't paired is let go for
  /// the first Mac: kept, it would move the choice to that Mac once a look lists it, after the window showed the first
  /// Mac. With none paired every choice goes, unless a visit already shows by it, and the home comes in front, which
  /// says how to add one.
  ///
  /// - Parameters:
  ///   - paired: The paired Macs.
  ///   - visit: The visit as it shows, if one does.
  ///   - macs: The Macs listed.
  /// - Returns: What becomes of the visit's sound.
  mutating func pairedRead(_ paired: [PairedMac], over visit: VisitShown?, in macs: [ListedMac]) -> Sound {
    guard !paired.isEmpty else {
      if visit == nil {
        choice.chosen = nil
      }
      return backToList()
    }
    if case .mac(let choiceID) = choice.chosen, paired.mac(choiceID: choiceID) == nil {
      choice.chosen = macs.first.map { .mac(choiceID: $0.choiceID) }
    }
    return .unchanged
  }

  /// The system's sidebar button, or the system itself, made this of the list and the page.
  ///
  /// - Parameters:
  ///   - made: What shows of the two.
  ///   - onStage: The visit whose picture has the window now (``onStage(_:in:hasPaired:)``).
  mutating func keep(_ made: MobileColumns, onStage: Int?) {
    columns = MobileColumnsChoice(made: made, onStage: onStage)
  }

  /// The list of Macs is put away where it shows over the picture of a visit that has the window. Beside a page it
  /// stays.
  ///
  /// - Parameter onStage: The visit whose picture has the window now (``onStage(_:in:hasPaired:)``).
  mutating func uncover(onStage: Int?) {
    if listCovers(onStage: onStage) {
      keep(.page, onStage: onStage)
    }
  }

  /// The visit whose picture has the window.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows, if one does.
  ///   - macs: The Macs listed.
  ///   - hasPaired: Whether this device has paired with a Mac.
  /// - Returns: Its serial; nil while no picture has the window, or the person stepped aside from it to another page.
  func onStage(_ visit: VisitShown?, in macs: [ListedMac], hasPaired: Bool) -> Int? {
    MobileColumnsChoice.onStage(visit, steppedAside: isAside(visit, in: macs, hasPaired: hasPaired))
  }

  /// Whether the list of Macs, or a page chosen in its place, is over a visit's picture. The list counts too while it
  /// is the one in front in a window one column wide: whatever brings a visit's picture into sight puts its page in
  /// front.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows, if one does.
  ///   - macs: The Macs listed.
  ///   - hasPaired: Whether this device has paired with a Mac.
  /// - Returns: Whether one is.
  func covers(_ visit: VisitShown?, in macs: [ListedMac], hasPaired: Bool) -> Bool {
    isAside(visit, in: macs, hasPaired: hasPaired) || choice.front == .list
      || listCovers(onStage: MobileColumnsChoice.onStage(visit, steppedAside: false))
  }

  // Whether the list of Macs shows over the picture that has the window, if one does.
  private func listCovers(onStage: Int?) -> Bool {
    onStage != nil && columns.columns(onStage: onStage) == .both
  }

  // Whether the person stepped aside from the visit to another page, which shows in its place.
  private func isAside(_ visit: VisitShown?, in macs: [ListedMac], hasPaired: Bool) -> Bool {
    guard let visit else {
      return false
    }
    return visit.isSteppedAside(
      aside,
      chosen: choice.chosen,
      visited: visit.listed(in: macs),
      in: macs,
      hasPaired: hasPaired
    )
  }
}
