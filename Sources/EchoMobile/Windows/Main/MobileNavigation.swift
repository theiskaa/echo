import EchoFront
import EchoLink
import EchoUI

/// Where the window on iOS stands: the row the person chose and which of the list of Macs and the page is in front, as
/// the preferences keep them; whether the window is one column wide, and what shows of the two side by side where it
/// isn't; the visit they stepped aside from to another page; and where leaving the visit under way lands. Each step is
/// one thing the person did or that happened to the visit. It is given what it needs of the visit as it shows and of
/// the Macs listed, and one that may take the visit's picture out of the window says what becomes of its sound.
/// ``MobileController`` takes the steps, keeps the choice, and opens, mutes and leaves the visits. Pure.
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
  /// Whether the window is one column wide, as the view last said.
  private(set) var oneColumn = true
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
  /// Whether the visit's Mac has let this device in since it was opened, also once that visit was left.
  private(set) var letIn = false

  /// Creates it as the window opens, before any visit.
  ///
  /// - Parameter choice: The person's choice as it was kept.
  init(_ choice: MobileChoice) {
    self.choice = choice
  }

  /// Whether the page shows: in front, or beside the list in a window with room for both.
  var showsPage: Bool {
    choice.front == .page || !oneColumn
  }

  /// A Mac was chosen in the list: the visit to it shows again with the list put away, or its page shows, taking the
  /// window from a visit to another Mac, which goes on behind it until that page's Open lets it go. Only a visit whose
  /// Mac has a row to come back by steps aside so, as one shown where it was asked for has no other place. A sheet, or
  /// the list beside the picture, covers a visit for a moment only, and mutes nothing.
  ///
  /// - Parameters:
  ///   - mac: The Mac.
  ///   - visit: The visit as it shows, if one does.
  ///   - macs: The Macs listed.
  ///   - introducing: Whether a page of the introduction is over the window.
  /// - Returns: What becomes of the visit's sound.
  mutating func select(
    _ mac: ListedMac,
    over visit: VisitShown?,
    in macs: [ListedMac],
    introducing: Bool
  ) -> Sound {
    choice = MobileChoice(chosen: .mac(choiceID: mac.choiceID), front: .page)
    aside = nil
    guard let visit, !visit.ended else {
      return .unchanged
    }
    if visit.choiceID == mac.choiceID {
      keep(.page, onStage: MobileColumnsChoice.onStage(visit, steppedAside: false, introducing: introducing))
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
  ///   - introducing: Whether a page of the introduction is over the window.
  mutating func showVisit(_ visit: VisitShown?, in macs: [ListedMac], introducing: Bool) {
    guard let visit, !visit.ended else {
      return
    }
    choice = MobileChoice(chosen: .mac(choiceID: visit.listed(in: macs)?.choiceID ?? visit.choiceID), front: .page)
    aside = nil
    keep(.page, onStage: MobileColumnsChoice.onStage(visit, steppedAside: false, introducing: introducing))
  }

  /// The list comes in front, which leaves the visit's picture. The row chosen stays.
  ///
  /// - Returns: What becomes of the visit's sound.
  mutating func backToList() -> Sound {
    choice.front = .list
    return .muted
  }

  /// The home comes in front, with no Mac chosen.
  ///
  /// - Returns: What becomes of the visit's sound.
  mutating func goHome() -> Sound {
    choice.chosen = nil
    return backToList()
  }

  /// Whether Back leaves the visit before the list comes in front (``VisitShown/leavesWithBack(inSight:in:)``), as it
  /// is a page's way out.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows, if one does.
  ///   - inSight: Whether its page is the one gone back from.
  ///   - macs: The Macs listed.
  /// - Returns: Whether it is left.
  func backLeaves(_ visit: VisitShown?, inSight: Bool, in macs: [ListedMac]) -> Bool {
    choice.front == .page && visit?.leavesWithBack(inSight: inSight, in: macs) == true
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

  /// Whether a Mac's own page is the one that shows, in front or beside the list.
  ///
  /// - Parameter mac: The Mac as listed.
  /// - Returns: Whether it is.
  func showsPage(of mac: ListedMac) -> Bool {
    choice.chosen == .mac(choiceID: mac.choiceID) && showsPage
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

  /// Try Again or Pair Again… starts the visit that ended again, so its next picture takes the window as a new
  /// visit's does.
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

  /// A look heard the Mac of a visit nothing answered, which then closes. Where that visit showed on the page for
  /// adding a Mac, as one begun by a name typed or a scan does, the Mac's own page takes its place.
  ///
  /// - Parameter mac: The Mac as listed.
  mutating func heardAgain(_ mac: ListedMac) {
    if choice.chosen == .add {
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
  ///   - introducing: Whether a page of the introduction is over the window.
  /// - Returns: What becomes of the visit's sound.
  mutating func forgot(
    _ choiceID: String,
    over visit: VisitShown?,
    in macs: [ListedMac],
    introducing: Bool
  ) -> Sound {
    guard choice.chosen == .mac(choiceID: choiceID) else {
      return .unchanged
    }
    guard let visit, !visit.ended else {
      return backToList()
    }
    showVisit(visit, in: macs, introducing: introducing)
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

  /// The window is one column wide, or has room for the list and the page side by side.
  ///
  /// - Parameter oneColumn: Whether it is one column wide.
  mutating func laidOut(oneColumn: Bool) {
    self.oneColumn = oneColumn
  }

  /// The system's sidebar button, or the system itself, made this of the list and the page.
  ///
  /// - Parameters:
  ///   - made: What shows of the two.
  ///   - onStage: The visit whose picture has the window now (``onStage(_:in:hasPaired:introducing:)``).
  mutating func keep(_ made: MobileColumns, onStage: Int?) {
    columns = MobileColumnsChoice(made: made, onStage: onStage)
  }

  /// The list of Macs is put away where it shows over the picture of a visit that has the window. Beside a page it
  /// stays.
  ///
  /// - Parameter onStage: The visit whose picture has the window now (``onStage(_:in:hasPaired:introducing:)``).
  mutating func uncover(onStage: Int?) {
    if listCovers(onStage: onStage) {
      keep(.page, onStage: onStage)
    }
  }

  /// Whether a picture that has the window alone, where there is room for the list too, still counts as behind the
  /// list, as the person went back from it while the window was one column wide.
  ///
  /// - Parameter onStage: The visit whose picture has the window now (``onStage(_:in:hasPaired:introducing:)``), asked
  ///   for only while the list is in front, as finding it lists the Macs.
  /// - Returns: Whether it does.
  func pictureIsBehind(onStage: @autoclosure () -> Int?) -> Bool {
    guard choice.front == .list, !oneColumn, let shown = onStage() else {
      return false
    }
    return !listCovers(onStage: shown)
  }

  /// The picture that has the window alone is the page in front: it takes input, and stays in sight as the window
  /// narrows again.
  mutating func bringForward() {
    choice.front = .page
  }

  /// The visit whose picture has the window.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows, if one does.
  ///   - macs: The Macs listed.
  ///   - hasPaired: Whether this device has paired with a Mac.
  ///   - introducing: Whether a page of the introduction is over the window.
  /// - Returns: Its opening; nil while no picture has the window, or the person stepped aside from it to another page.
  func onStage(_ visit: VisitShown?, in macs: [ListedMac], hasPaired: Bool, introducing: Bool) -> Int? {
    let aside = isAside(visit, in: macs, hasPaired: hasPaired)
    return MobileColumnsChoice.onStage(visit, steppedAside: aside, introducing: introducing)
  }

  /// Whether the list of Macs, or a page chosen in its place, is over a visit's picture. The list counts too while it
  /// is the one in front in a window one column wide: whatever brings a visit's picture into sight puts its page in
  /// front.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows, if one does.
  ///   - macs: The Macs listed.
  ///   - hasPaired: Whether this device has paired with a Mac.
  ///   - introducing: Whether a page of the introduction is over the window.
  /// - Returns: Whether one is.
  func covers(_ visit: VisitShown?, in macs: [ListedMac], hasPaired: Bool, introducing: Bool) -> Bool {
    isAside(visit, in: macs, hasPaired: hasPaired) || choice.front == .list
      || listCovers(onStage: MobileColumnsChoice.onStage(visit, steppedAside: false, introducing: introducing))
  }

  /// Whether the list of Macs or another page has the place of a visit's picture, with nothing of it in the window: not
  /// with the list beside or over part of it, nor in a window one column wide until its page slid away from the list.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows, if one does.
  ///   - macs: The Macs listed.
  ///   - hasPaired: Whether this device has paired with a Mac.
  ///   - pageInSight: Whether the page is in sight, in front or still sliding away.
  /// - Returns: Whether one has.
  func replacesPicture(_ visit: VisitShown?, in macs: [ListedMac], hasPaired: Bool, pageInSight: Bool) -> Bool {
    isAside(visit, in: macs, hasPaired: hasPaired) || oneColumn && choice.front == .list && !pageInSight
  }

  /// Whether the list of Macs shows over the picture that has the window, if one does: never in a window one column
  /// wide, which shows the picture alone, whatever was made of the two while it was wider.
  ///
  /// - Parameter onStage: The visit whose picture has the window now (``onStage(_:in:hasPaired:introducing:)``).
  /// - Returns: Whether it does.
  func listCovers(onStage: Int?) -> Bool {
    !oneColumn && onStage != nil && columns.columns(onStage: onStage) == .both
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
