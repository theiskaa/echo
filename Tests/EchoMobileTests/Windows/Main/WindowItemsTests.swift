import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

@MainActor
struct WindowItemsTests {
  private let studio = MobileMacMenu(
    items: MacItemsState(
      name: "Studio",
      symbol: MacIcon.macStudio.symbol,
      switchApps: "Switch Apps",
      spotlight: "Spotlight",
      commands: [MacItemsState.Command(command: .quitApp, title: "Quit App")],
      sends: true,
      reason: nil
    ),
    displays: [],
    shownDisplay: 0,
    displayIDs: [],
    remapped: false,
    leave: "Disconnect"
  )

  // An iPhone's items for a Mac, before what the page holds leaves them.
  private func items(_ mac: MobileMacMenu) -> WindowItemsState {
    WindowItems.state(keys: "Hide Keys", keyboard: nil, keyboardUp: false, pointing: nil, mac: mac, menuBar: false)
  }

  @Test("with a menu bar the bar holds only the keys row's items, for the menu the controls fold into one column wide")
  func withMenuBar() {
    let items = WindowItems.state(
      keys: "Hide Keys",
      keyboard: "Show Keyboard",
      keyboardUp: false,
      pointing: nil,
      mac: studio,
      menuBar: true
    )
    #expect(
      items
        == WindowItemsState(
          keysMenu: "Keys",
          keys: "Hide Keys",
          customize: "Customize Keys…",
          palette: "Actions",
          back: "Back"
        )
    )
    #expect(!items.ownMenu)
  }

  @Test("two columns wide with no menu bar they stand in a View menu of their own")
  func ownMenu() {
    let items = WindowItems.state(
      keys: "Show Keys",
      keyboard: nil,
      keyboardUp: false,
      pointing: nil,
      mac: studio,
      menuBar: false
    )
    #expect(items.ownMenu)
  }

  @Test("with no menu bar the Mac's own items and the keyboard's are there, sending only while controlling")
  func noMenuBar() throws {
    var watching = studio
    watching.items.sends = false
    let items = WindowItems.state(
      keys: "Show Keys",
      keyboard: "Show Keyboard",
      keyboardUp: false,
      pointing: nil,
      mac: watching,
      menuBar: false
    )
    #expect(items.keyboard == "Show Keyboard")
    #expect(items.mac == watching.items)
  }

  @Test("the way to point stands among the items with a menu bar and without one")
  func wayToPoint() {
    let pointing = MobileMenuPresenter.pointing(.touch)
    for menuBar in [true, false] {
      let items = WindowItems.state(
        keys: "Show Keys",
        keyboard: nil,
        keyboardUp: false,
        pointing: pointing,
        mac: studio,
        menuBar: menuBar
      )
      #expect(items.pointing == pointing)
    }
  }

  @Test("Actions and the Mac's own items leave the menu where the keys row or the watching bar has them, and stay else")
  func nothingTwice() {
    let items = items(studio)
    let row = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true, here: .iPhone)
    let withRow = WindowItems.beside(items, keys: row, watching: nil)
    #expect(withRow.menuPalette == nil)
    #expect(withRow.palette == "Actions")
    #expect(withRow.mac == nil)
    let withoutRow = WindowItems.beside(items, keys: nil, watching: nil)
    #expect(withoutRow.menuPalette == "Actions")
    #expect(withoutRow.mac == studio.items)
    let onPad = WindowItems.beside(
      items,
      keys: KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true),
      watching: nil
    )
    #expect(onPad.menuPalette == "Actions")
  }

  @Test("while a row dimmed by a paused picture takes no press, Actions and the Mac's items stand in the menu")
  func dimmedRow() {
    let row = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: false, here: .iPhone)
    let left = WindowItems.beside(items(studio), keys: row, watching: nil)
    #expect(left.menuPalette == "Actions")
    #expect(left.mac == studio.items)
  }

  @Test("Actions placed among the person's keys is in the menu while More has the shortcut keys in their place")
  func swappedAway() {
    var choice = KeyRowChoice()
    choice.arrangement = KeyRowArrangement(left: [], middle: [.escape, .palette], more: [], arrows: true)
    for swapped in [false, true] {
      var shown = KeyRowDisplay()
      shown.swapped = swapped
      let row = KeyRowCapPresenter.state(shown, choice: choice, isEnabled: true, here: .iPhone)
      #expect((WindowItems.beside(items(studio), keys: row, watching: nil).menuPalette != nil) == swapped)
    }
  }

  @Test("the row's All Keys lists every one of the Mac's own items, which leave the menu while the row shows")
  func allKeysHoldThem() {
    let listed = KeyRowCapPresenter.allKeys(KeyRowChoice())
      .sections
      .flatMap(\.keys)
      .map(\.key)
    #expect(listed.contains(.switchApps))
    #expect(listed.contains(.spotlight))
    let mac = MacItemsPresenter.state(
      name: "Studio",
      symbol: "",
      viewer: nil,
      recording: false,
      covered: false,
      keysDown: []
    )
    #expect(!mac.commands.isEmpty)
    #expect(mac.commands.allSatisfy { listed.contains(.macCommand($0.command)) })
  }

  @Test(
    "while watching, Actions leaves the menu only where the bar shows it, and the Mac's items, which send nothing, go"
  )
  func whileWatching() {
    var watched = studio
    watched.items.sends = false
    let cards = KeyRowCards(left: [], middle: [], right: [])
    for row in [true, false] {
      for actions in ["Actions", nil] {
        let bar = WatchingBarState(note: "", take: "", cards: cards, row: row, actions: actions)
        let left = WindowItems.beside(items(watched), keys: nil, watching: bar)
        #expect(left.menuPalette == (row && actions != nil ? nil : "Actions"))
        #expect(left.mac == nil)
      }
    }
  }

  @Test("Show Keyboard shows only while the person controls, the row is hidden and no hardware keyboard is attached")
  func showKeyboard() {
    #expect(
      WindowItems.keyboard(controls: true, covered: false, rowShows: false, hardwareKeyboard: false, up: false)
        == "Show Keyboard"
    )
    #expect(
      WindowItems.keyboard(controls: true, covered: false, rowShows: true, hardwareKeyboard: false, up: false) == nil
    )
    #expect(
      WindowItems.keyboard(controls: true, covered: false, rowShows: false, hardwareKeyboard: true, up: false) == nil
    )
    #expect(
      WindowItems.keyboard(controls: false, covered: false, rowShows: false, hardwareKeyboard: false, up: false) == nil
    )
  }

  @Test("Show Keyboard goes while something covers the picture")
  func coveredPicture() {
    #expect(
      WindowItems.keyboard(controls: true, covered: true, rowShows: false, hardwareKeyboard: false, up: false) == nil
    )
  }

  @Test("it says Hide Keyboard while the keyboard is up")
  func hideKeyboard() {
    #expect(
      WindowItems.keyboard(controls: true, covered: false, rowShows: false, hardwareKeyboard: false, up: true)
        == "Hide Keyboard"
    )
  }
}
