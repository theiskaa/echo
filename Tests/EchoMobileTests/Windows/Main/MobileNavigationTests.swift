import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import Testing

@testable import EchoMobile

struct MobileNavigationTests {
  private let work = Self.listed("Work")
  private let studio = Self.listed("Studio")
  private var macs: [ListedMac] {
    [work, studio]
  }

  // A paired Mac as a look lists it.
  private static func listed(_ name: String) -> ListedMac {
    var mac = ListedMac(
      id: "\(name).local",
      name: name,
      address: "\(name).local",
      online: true,
      sharing: true,
      otherKey: false
    )
    mac.pairedKey = .sample(name)
    return mac
  }

  private func choice(of mac: ListedMac, _ front: MobileFront) -> MobileChoice {
    MobileChoice(chosen: .mac(choiceID: mac.choiceID), front: front)
  }

  // The visit to Studio, its picture drawn unless said otherwise.
  private func visit(_ phase: VisitPhase = .connected(.studio), serial: Int = 1) -> VisitShown {
    .studio(phase, choiceID: studio.choiceID, serial: serial, opening: 1)
  }

  // The serial of the visit whose picture has the window, if one does.
  private func onStage(_ window: MobileNavigation, _ visit: VisitShown? = nil) -> Int? {
    window.onStage(visit ?? self.visit(), in: macs, hasPaired: true, introducing: false)
  }

  // Whether nothing is over the visit's picture.
  private func replacesPicture(_ window: MobileNavigation, pageInSight: Bool) -> Bool {
    window.replacesPicture(visit(), in: macs, hasPaired: true, pageInSight: pageInSight)
  }

  private func isInSight(_ window: MobileNavigation) -> Bool {
    !window.covers(visit(), in: macs, hasPaired: true, introducing: false)
  }

  // The window as Studio is opened from its row, from its page, or in the sheet for adding a Mac over that page.
  private func opened(from front: MobileFront = .list, inSheet: Bool = false) -> MobileNavigation {
    var window = MobileNavigation(choice(of: studio, front))
    let place = window.opensFrom(sheetIsUp: inSheet)
    window.open(studio)
    _ = window.begin(visit(.connecting), after: nil, from: place)
    return window
  }

  // The window, with room for both, once the list was brought over Studio's picture.
  private var listOverPicture: MobileNavigation {
    var window = opened()
    window.laidOut(oneColumn: false)
    window.keep(.both, onStage: 1)
    return window
  }

  // That window once Work's page was chosen there, and the list put in front.
  private var steppedAside: MobileNavigation {
    var window = listOverPicture
    _ = window.select(work, over: visit(), in: macs, introducing: false)
    _ = window.backToList()
    return window
  }

  @Test("choosing a Mac puts its page in front")
  func choosingShowsItsPage() {
    var window = MobileNavigation(MobileChoice())
    _ = window.select(studio, over: nil, in: macs, introducing: false)
    #expect(window.choice == choice(of: studio, .page))
  }

  @Test("another Mac chosen during a visit shows its page in the picture's place, and mutes the sound")
  func anotherMacTakesTheWindow() {
    var window = opened()
    #expect(onStage(window) == 1)
    let sound = window.select(work, over: visit(), in: macs, introducing: false)
    #expect(sound == .muted)
    #expect(window.choice == choice(of: work, .page))
    #expect(onStage(window) == nil)
    #expect(!isInSight(window))
  }

  @Test("a visit no look lists doesn't step aside, as it has no row to come back by")
  func unlistedStaysInPlace() {
    var window = opened()
    let sound = window.select(work, over: visit(), in: [work], introducing: false)
    #expect(sound == .unchanged)
    #expect(onStage(window) == 1)
  }

  @Test("another Mac's page chosen during a visit stays as the visit pauses and goes on")
  func asideOverPause() {
    var window = opened()
    _ = window.select(work, over: visit(serial: 2), in: macs, introducing: false)
    #expect(onStage(window, visit(serial: 3)) == nil)
  }

  @Test("choosing the visited Mac brings its picture back from another Mac's page, with the list put away")
  func visitedMacComesBack() {
    var window = steppedAside
    let sound = window.select(studio, over: visit(), in: macs, introducing: false)
    #expect(sound == .unchanged)
    #expect(window.choice == choice(of: studio, .page))
    #expect(window.aside == nil)
    #expect(isInSight(window))
  }

  @Test("Show brings the visit back from another Mac's page, with the list put away")
  func showBringsVisitBack() {
    var window = steppedAside
    window.showVisit(visit(), in: macs, introducing: false)
    #expect(window.choice == choice(of: studio, .page))
    #expect(window.aside == nil)
    #expect(isInSight(window))
  }

  @Test("the list has the picture's place once the page slid away, and not as the picture is asked back or beside it")
  func listReplacesPicture() {
    var window = opened()
    #expect(!replacesPicture(window, pageInSight: true))
    _ = window.backToList()
    #expect(!replacesPicture(window, pageInSight: true))
    #expect(replacesPicture(window, pageInSight: false))
    window.showVisit(visit(), in: macs, introducing: false)
    #expect(!replacesPicture(window, pageInSight: false))
    _ = window.backToList()
    window.laidOut(oneColumn: false)
    window.keep(.both, onStage: 1)
    #expect(!replacesPicture(window, pageInSight: true))
  }

  @Test("another Mac's page has the picture's place, in a window of any width")
  func pageReplacesPicture() {
    var window = steppedAside
    #expect(replacesPicture(window, pageInSight: true))
    window.laidOut(oneColumn: false)
    #expect(replacesPicture(window, pageInSight: true))
  }

  @Test("Show finds a visit no look lists")
  func showFindsUnlistedVisit() {
    var window = MobileNavigation(choice(of: work, .list))
    window.showVisit(visit(), in: [work], introducing: false)
    #expect(window.choice == choice(of: studio, .page))
  }

  @Test("Show leaves the window as it is once the visit ended")
  func showLeavesEndedVisit() {
    var window = steppedAside
    window.showVisit(visit(.ended(.stopped)), in: macs, introducing: false)
    #expect(window == steppedAside)
  }

  @Test("Back to the list keeps the row chosen, and mutes the sound")
  func backKeepsChoice() {
    var window = opened()
    let sound = window.backToList()
    #expect(sound == .muted)
    #expect(window.choice == choice(of: studio, .list))
    #expect(!isInSight(window))
  }

  @Test("Back leaves a visit that ended, but only from a page: with the list in front there is nothing to go back from")
  func backLeavesFromAPage() {
    var window = opened()
    let ended = visit(.ended(.stopped))
    #expect(window.backLeaves(ended, inSight: true, in: macs))
    _ = window.backToList()
    #expect(!window.backLeaves(ended, inSight: true, in: macs))
  }

  @Test("the choice goes on with its visit behind the list, as its Mac's key is learned, forgotten and learned again")
  func choiceFollowsVisit() {
    let found = VisitShown.studio(.connecting, choiceID: "Studio.local")
    var window = MobileNavigation(MobileChoice(chosen: .mac(choiceID: "Studio.local"), front: .page))
    _ = window.begin(found, after: nil, from: .page)
    _ = window.backToList()
    for known in [studio.choiceID, "Studio.local", work.choiceID] {
      window.visitMoved(to: .studio(.connected(.studio), choiceID: known), in: macs)
      #expect(window.choice == MobileChoice(chosen: .mac(choiceID: known), front: .list))
    }
  }

  @Test(
    "a Mac typed or scanned that no look lists shows where one is added, until it let this device in and is listed",
    arguments: [true, false]
  )
  func addedMacTakesItsRow(typed: Bool) {
    let asked = { (phase: VisitPhase) in
      VisitShown.studio(phase, choiceID: studio.choiceID, typed: typed, scanned: !typed)
    }
    var window = MobileNavigation(choice(of: work, .list))
    window.open(nil)
    #expect(window.choice == MobileChoice(chosen: .add, front: .page))
    window.visitMoved(to: asked(.connecting), in: macs)
    window.visitMoved(to: asked(.connected(.studio)), in: [work])
    #expect(window.choice.chosen == .add)
    window.visitMoved(to: asked(.connected(.studio)), in: macs)
    #expect(window.choice == choice(of: studio, .page))
  }

  @Test(
    "leaving a visit its Mac let in lands on the home wherever it was opened, its Mac still chosen",
    arguments: [MobileFront.list, .page]
  )
  func letInLandsHome(from front: MobileFront) {
    var window = opened(from: front)
    window.wasLetIn()
    window.left()
    #expect(window.choice == choice(of: studio, .list))
  }

  @Test("Cancel lands on the page its visit was opened from, and on the home for one opened from its row or the sheet")
  func cancelLandsWhereOpened() {
    var (fromPage, fromRow, fromSheet) = (opened(from: .page), opened(), opened(from: .page, inSheet: true))
    fromPage.left()
    #expect(fromPage.choice == choice(of: studio, .page))
    fromRow.left()
    #expect(fromRow.choice == choice(of: studio, .list))
    fromSheet.left()
    #expect(fromSheet.choice == choice(of: studio, .list))
  }

  @Test("Cancel on a Mac no look lists leaves nothing chosen")
  func unlistedLeavesNothingChosen() {
    var window = MobileNavigation(choice(of: work, .page))
    window.open(nil)
    window.left()
    #expect(window.choice == MobileChoice(chosen: nil, front: .list))
  }

  @Test("the Mac already visited, asked for again, still lands on the home, and a new visit lands where it was opened")
  func landingIsItsVisits() {
    var window = opened(from: .page)
    window.wasLetIn()
    let askedAgain = window.begin(visit(), after: 1, from: .page)
    #expect(!askedAgain)
    var next = window
    window.left()
    #expect(window.choice.front == .list)
    let begun = next.begin(visit(.connecting, serial: 2), after: 1, from: .page)
    #expect(begun)
    next.left()
    #expect(next.choice.front == .page)
  }

  @Test("a kept choice of a Mac no longer paired gives way to the first Mac")
  func keptUnpairedLetGo() {
    var window = MobileNavigation(choice(of: studio, .page))
    _ = window.pairedRead([paired(work)], over: nil, in: [work])
    #expect(window.choice == choice(of: work, .page))
  }

  @Test("any other choice stays as it was kept, and with none the list is in front")
  func keptChoiceStays() {
    let add = MobileChoice(chosen: .add, front: .page)
    for kept in [choice(of: studio, .page), add, MobileChoice(chosen: nil, front: .list)] {
      var window = MobileNavigation(kept)
      _ = window.pairedRead([paired(work), paired(studio)], over: nil, in: macs)
      #expect(window.choice == kept)
    }
    #expect(MobileChoice() == MobileChoice(chosen: nil, front: .list))
  }

  @Test("with no Mac paired the home is in front and the kept choice goes, unless a visit shows by it")
  func nonePairedOpensHome() {
    var window = MobileNavigation(choice(of: studio, .page))
    _ = window.pairedRead([], over: nil, in: [])
    #expect(window.choice == MobileChoice(chosen: nil, front: .list))
    window.open(nil)
    _ = window.pairedRead([], over: visit(.connecting), in: [])
    #expect(window.choice.chosen == .add)
  }

  @Test("a forgotten Mac's page gives way to the visit under way, or with none to the home, and any other page stays")
  func forgottenGivesWay() {
    var (visiting, alone) = (opened(), MobileNavigation(choice(of: work, .page)))
    _ = visiting.select(work, over: visit(), in: macs, introducing: false)
    _ = visiting.forgot(work.choiceID, over: visit(), in: [studio], introducing: false)
    #expect(visiting.choice == choice(of: studio, .page))
    #expect(isInSight(visiting))
    _ = alone.forgot(studio.choiceID, over: nil, in: [work], introducing: false)
    #expect(alone.choice.front == .page)
    _ = alone.forgot(work.choiceID, over: visit(.ended(.stopped)), in: [studio], introducing: false)
    #expect(alone.choice.front == .list)
  }

  @Test("a press puts away the list over a picture, and leaves the one beside a page")
  func pressUncovers() {
    var window = listOverPicture
    #expect(!isInSight(window))
    window.uncover(onStage: 1)
    #expect(isInSight(window))
    window.keep(.both, onStage: nil)
    window.uncover(onStage: nil)
    #expect(window.columns.columns(onStage: nil) == .both)
  }

  @Test("the list brought over a picture is over it no more once the window is one column wide")
  func oneColumnShowsThePictureAlone() {
    var window = listOverPicture
    window.laidOut(oneColumn: true)
    #expect(isInSight(window))
  }

  @Test("a picture gone back from is to come forward once the window has room for both, but not with the list over it")
  func widerWindowShowsThePicture() {
    var window = opened()
    _ = window.backToList()
    #expect(!window.pictureIsBehind(onStage: 1))
    window.laidOut(oneColumn: false)
    #expect(window.pictureIsBehind(onStage: 1))
    window.keep(.both, onStage: 1)
    #expect(!window.pictureIsBehind(onStage: 1))
  }

  @Test("the picture that has the window is asked for only while the list is in front, as finding it lists the Macs")
  func pictureIsAskedForBehindTheList() {
    var asks = 0
    let onStage: () -> Int? = {
      asks += 1
      return 1
    }
    var window = opened()
    window.laidOut(oneColumn: false)
    // Outside the check, which would ask by itself.
    let isBehind = window.pictureIsBehind(onStage: onStage())
    #expect(!isBehind)
    #expect(asks == 0)
  }

  @Test("Try Again gives its next picture the window, also from another Mac's page and under a list brought over it")
  func tryAgainTakesTheWindow() {
    var window = steppedAside
    window.startsAgain()
    #expect(onStage(window) == 1)
    #expect(window.columns.columns(onStage: 1) == .page)
  }

  private func paired(_ mac: ListedMac) -> PairedMac {
    PairedMac(name: mac.name, address: mac.address, key: .sample(mac.name), mayConnectHere: false)
  }
}
