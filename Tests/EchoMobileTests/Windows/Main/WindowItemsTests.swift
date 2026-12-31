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
    shownDisplay: nil,
    alwaysOpenItem: "Always Open on This Display",
    opensOnShown: false,
    remapped: false,
    leave: "Disconnect"
  )

  // An iPhone's items for a Mac, before what the page holds leaves them.
  private func items(_ mac: MobileMacMenu) -> WindowItemsState {
    WindowItems.state(
      keys: "Hide Keys",
      keyboard: nil,
      keyboardUp: false,
      pointing: nil,
      mac: mac,
      windows: nil,
      menuBar: false
    )
  }

  @Test("with a menu bar the bar holds only the keys row's items, for the menu the controls fold into")
  func withMenuBar() {
    let items = WindowItems.state(
      keys: "Hide Keys",
      keyboard: "Show Keyboard",
      keyboardUp: false,
      pointing: nil,
      mac: studio,
      windows: nil,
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
      windows: nil,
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
        windows: nil,
        menuBar: menuBar
      )
      #expect(items.pointing == pointing)
    }
  }

  @Test("Actions and the Mac's own items leave the menu where the keys row or the watching bar has them, and stay else")
  func nothingTwice() {
    let items = items(studio)
    let row = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true)
    let withRow = WindowItems.beside(items, keys: row)
    #expect(withRow.menuPalette == nil)
    #expect(withRow.palette == "Actions")
    #expect(withRow.mac == nil)
    let withoutRow = WindowItems.beside(items, keys: nil)
    #expect(withoutRow.menuPalette == "Actions")
    #expect(withoutRow.mac == studio.items)
  }

  @Test("while a row dimmed by a paused picture takes no press, Actions and the Mac's items stand in the menu")
  func dimmedRow() {
    let row = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: false)
    let left = WindowItems.beside(items(studio), keys: row)
    #expect(left.menuPalette == "Actions")
    #expect(left.mac == studio.items)
  }

  @Test("Actions placed among the person's keys is in the menu while More has the shortcut keys in their place")
  func swappedAway() {
    let row = KeyRowArrangement(left: [], middle: [.escape, .palette], more: [], arrows: true)
    let choice = KeyRowChoice(arrangement: row)
    for swapped in [false, true] {
      var shown = KeyRowDisplay()
      shown.swapped = swapped
      let row = KeyRowCapPresenter.state(shown, choice: choice, isEnabled: true)
      #expect((WindowItems.beside(items(studio), keys: row).menuPalette != nil) == swapped)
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

  @Test("while watching the Mac's items, which send nothing, leave the menu")
  func whileWatching() {
    var watched = studio
    watched.items.sends = false
    #expect(WindowItems.beside(items(watched), keys: nil).mac == nil)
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

  @Test("the windows' button gives its place in the bar for one in the menu where the keys row has its key")
  func windowsKey() {
    let button = WindowsButtonState(title: "Windows")
    for held in [false, true] {
      let items = WindowItems.state(
        keys: "Hide Keys",
        keyboard: nil,
        keyboardUp: false,
        pointing: nil,
        mac: nil,
        windows: button,
        rowHoldsWindows: held,
        menuBar: held
      )
      #expect(items.windows == (held ? nil : button))
      #expect(items.menuWindows == (held ? button : nil))
    }
  }
}
