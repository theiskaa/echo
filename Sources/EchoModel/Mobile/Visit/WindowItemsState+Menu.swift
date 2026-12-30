extension WindowItemsState {
  /// Actions where it stands in the menu; nil where the page holds it already.
  public var menuPalette: String? {
    paletteInMenu ? palette : nil
  }

  /// The symbol beside Full Screen or Exit Full Screen: arrows outward, or inward to leave it.
  public var fullScreenSymbol: String {
    isFullScreen ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right"
  }

  /// The symbol beside Show Keyboard or Hide Keyboard: the keyboard, or the one that puts it away while it is up.
  public var keyboardSymbol: String {
    keyboardUp ? KeyRowSymbols.hideKeyboard : KeyRowSymbols.keyboard
  }
}
