extension WindowItemsState {
  /// Actions where it stands in the menu; nil where the page holds it already.
  public var menuPalette: String? {
    paletteInMenu ? palette : nil
  }

  /// The symbol beside Show Keyboard or Hide Keyboard: the keyboard, or the one that puts it away while it is up.
  public var keyboardSymbol: String {
    keyboardUp ? KeyRowSymbols.hideKeyboard : KeyRowSymbols.keyboard
  }
}
