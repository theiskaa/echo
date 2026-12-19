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
      items == WindowItemsState(keys: "Hide Keys", customize: "Customize Keys…", palette: "Actions", back: "Back")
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
    let pointing = PointingItemState(title: "Use Trackpad", symbol: KeyRowSymbols.trackpadMode)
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
