/// The keys of Echo's menus, wherever they show: one place, so a label never says one key and the binding answers
/// another, and the control shortcut never takes one of them.
package enum MenuKeys {
  package static let settings = MenuChord(",")
  package static let quit = MenuChord("q")
  package static let hide = MenuChord("h")
  package static let hideOthers = MenuChord("h", [.option, .command])
  package static let copy = MenuChord("c")
  package static let paste = MenuChord("v")
  package static let selectAll = MenuChord("a")
  package static let stats = MenuChord("i")
  package static let fit = MenuChord("0")
  package static let actualSize = MenuChord("1")
  package static let sidebar = MenuChord("s", [.control, .command])
  package static let fullScreen = MenuChord("f", [.control, .command])
  package static let minimize = MenuChord("m")
  package static let close = MenuChord("w")

  /// Every key of Echo's menus.
  package static let chords: Set<MenuChord> = [
    settings, quit, hide, hideOthers, copy, paste, selectAll, stats, fit, actualSize, sidebar, fullScreen, minimize,
    close,
  ]
}
