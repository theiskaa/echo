extension NewMacsRowState {
  /// The row as a menu of its two choices, Watch and control first.
  var menu: MenuRowState {
    MenuRowState(
      title: title,
      choices: [watchAndControl, onlyWatch],
      chosen: control ? 0 : 1,
      symbol: symbol,
      detail: detail,
      tint: tint
    )
  }

  /// Whether the choice at `index` in ``menu`` lets a new Mac control.
  ///
  /// - Parameter index: The choice's place.
  /// - Returns: True for Watch and control.
  func control(at index: Int) -> Bool {
    index == 0
  }
}
