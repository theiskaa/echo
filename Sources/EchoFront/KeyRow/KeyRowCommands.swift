import EchoModel

/// The Mac's commands the panel over the keys row can show while ⌘ is held, as the person's row keeps them. Pure.
package enum KeyRowCommands {
  /// The commands that edit what is in front, the panel's first group.
  package static let editing: [MacCommand] = [.undo, .redo, .cut, .copy, .paste, .selectAll, .find, .save]
  /// Those for tabs, windows and the app in front, then the screenshots, which want the picture after them, and ⌘B,
  /// the panel's second group.
  package static let windows: [MacCommand] = [
    .newTab, .closeWindow, .switchApp, .minimize, .hideApp, .screenshot, .screenshotToolbar, .commandB,
  ]
  /// The commands it shows until the person changes them: those that edit text, then Find, Save, New Tab, Close Window
  /// and Switch App. The rest of the catalog shows only where the person adds it.
  package static let standard = editing + [.newTab, .closeWindow, .switchApp]
  /// Every command it can show, in its order, as Customize Keys and the list of every key list them: Quit App last,
  /// on a line of its own on the panel, away from its neighbours.
  package static let catalog = editing + windows + [.quitApp]
}
