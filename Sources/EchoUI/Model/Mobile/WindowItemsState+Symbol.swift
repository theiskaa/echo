extension WindowItemsState {
  /// The symbol beside Show Keyboard or Hide Keyboard: the keyboard, or the one that puts it away while it is up.
  public var keyboardSymbol: String {
    keyboardUp ? KeyRowSymbols.hideKeyboard : KeyRowSymbols.keyboard
  }
}
