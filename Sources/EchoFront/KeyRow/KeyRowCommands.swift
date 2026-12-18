import EchoModel

/// The Mac's commands the panel over the keys row can show while ⌘ is held, as the person's row keeps them. Pure.
package enum KeyRowCommands {
  /// The commands it shows until the person changes them: those that edit text, then Find, Save, New Tab, Close Window
  /// and Switch App. The rest of the catalog shows only where the person adds it.
  package static let standard: [MacCommand] = [
    .undo, .redo, .cut, .copy, .paste, .selectAll, .find, .save, .newTab, .closeWindow, .switchApp,
  ]
  /// Every command it can show, in its order, as Customize Keys and the list of every key list them; the window's and
  /// the app's own, the screenshots, which want the picture after them, and Quit App only where the person adds them.
  package static let catalog = standard + [.minimize, .hideApp, .commandB, .screenshot, .screenshotToolbar, .quitApp]
}
