import AppKit
import EchoFront
import EchoUI

extension MainMenu {
  /// Command Palette…, which its key opens over the main window: ⌘K, or ⌃⌘K while the keys go to the other Mac, as ⌘K
  /// is that Mac's then. A hidden twin answers ⌃⌘K always.
  static func fillPalette(_ view: NSMenu, _ actions: MainMenuActions) {
    let applies = { MenuAction.Look(enabled: actions.paletteApplies()) }
    let item = MenuAction.item(
      MainMenuWords.palette,
      chord: PaletteShortcut.menu,
      look: applies,
      action: actions.palette
    )
    follow(actions.paletteChord) { chord in
      item.keyEquivalent = chord.character
      item.keyEquivalentModifierMask = chord.modifiers.eventFlags
    }
    let twin = MenuAction.item(
      MainMenuWords.palette,
      chord: PaletteShortcut.menuControlling,
      look: applies,
      action: actions.palette
    )
    twin.isHidden = true
    twin.allowsKeyEquivalentWhenHidden = true
    view.addItem(item)
    view.addItem(twin)
  }
}
