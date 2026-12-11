import EchoUI
import Testing

@testable import EchoMobile

@MainActor
struct WindowItemsTests {
  private let studio = MobileMacMenu(
    name: "Studio",
    displays: [],
    shownDisplay: 0,
    switchApps: "Switch Apps on Studio",
    spotlight: "Spotlight on Studio",
    quitApp: "Quit App on Studio",
    remapped: false,
    sends: true,
    leave: "Disconnect"
  )

  @Test("with a menu bar the bar holds only the keys row's items, for the menu the controls fold into one column wide")
  func withMenuBar() {
    let items = WindowItems.state(
      keys: "Hide Keys",
      keyboard: "Show Keyboard",
      keyboardUp: false,
      mac: studio,
      menuBar: true
    )
    #expect(items == WindowItemsState(keys: "Hide Keys", customize: "Customize Keys…"))
    #expect(!items.ownMenu)
  }

  @Test("two columns wide with no menu bar they stand in a View menu of their own")
  func ownMenu() {
    let items = WindowItems.state(keys: "Show Keys", keyboard: nil, keyboardUp: false, mac: studio, menuBar: false)
    #expect(items.ownMenu)
  }

  @Test("with no menu bar the Mac's own items and the keyboard's are there, sending only while controlling")
  func noMenuBar() throws {
    var watching = studio
    watching.sends = false
    let items = WindowItems.state(
      keys: "Show Keys",
      keyboard: "Show Keyboard",
      keyboardUp: false,
      mac: watching,
      menuBar: false
    )
    #expect(items.keyboard == "Show Keyboard")
    let mac = try #require(items.mac)
    #expect(mac.name == "Studio")
    #expect(mac.switchApps == "Switch Apps on Studio")
    #expect(mac.spotlight == "Spotlight on Studio")
    #expect(mac.quitApp == "Quit App on Studio")
    #expect(!mac.sends)
  }

  @Test("Show Keyboard shows only while the person controls, the row is hidden and no hardware keyboard is attached")
  func showKeyboard() {
    #expect(
      WindowItems.keyboard(controls: true, rowShows: false, hardwareKeyboard: false, up: false) == "Show Keyboard"
    )
    #expect(WindowItems.keyboard(controls: true, rowShows: true, hardwareKeyboard: false, up: false) == nil)
    #expect(WindowItems.keyboard(controls: true, rowShows: false, hardwareKeyboard: true, up: false) == nil)
    #expect(WindowItems.keyboard(controls: false, rowShows: false, hardwareKeyboard: false, up: false) == nil)
  }

  @Test("it says Hide Keyboard while the keyboard is up")
  func hideKeyboard() {
    #expect(WindowItems.keyboard(controls: true, rowShows: false, hardwareKeyboard: false, up: true) == "Hide Keyboard")
  }
}
