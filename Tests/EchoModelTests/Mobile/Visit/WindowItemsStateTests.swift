import Testing

@testable import EchoModel

struct WindowItemsStateTests {
  @Test("the keyboard's item shows the symbol that puts it away only while the keyboard is up")
  func keyboardSymbol() {
    var items = WindowItemsState(
      keysMenu: "Keys",
      keys: "Hide Keys",
      customize: "Customize Keys…",
      keyboard: "Show Keyboard"
    )
    #expect(items.keyboardSymbol == KeyRowSymbols.keyboard)
    items.keyboardUp = true
    #expect(items.keyboardSymbol == KeyRowSymbols.hideKeyboard)
  }
}
