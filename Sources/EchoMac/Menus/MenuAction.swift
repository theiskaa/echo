import AppKit
import EchoFront

/// A closure a menu item runs, and what the item shows each time its menu opens. The item keeps it as its
/// represented object, since a target is held weakly.
final class MenuAction: NSObject, NSMenuItemValidation {
  /// What an item shows when its menu opens.
  struct Look {
    var enabled = true
    var on = false
    var title: String?
  }

  private let run: () -> Void
  private let look: () -> Look
  private let isRepeat: () -> Bool

  private init(_ run: @escaping () -> Void, look: @escaping () -> Look, isRepeat: @escaping () -> Bool) {
    self.run = run
    self.look = look
    self.isRepeat = isRepeat
  }

  /// A menu item that runs `action`.
  ///
  /// - Parameters:
  ///   - title: Its title.
  ///   - chord: Its key with its modifiers, if it has one.
  ///   - isRepeat: Whether its key repeats, held down, for an item that key runs once: a Mac opened again and again
  ///     would never leave what it says on screen.
  ///   - look: Whether it applies now, whether it shows a checkmark, and its title now, if that changes.
  ///   - action: What it does.
  /// - Returns: The item.
  static func item(
    _ title: String,
    chord: MenuChord?,
    isRepeat: @escaping () -> Bool = { false },
    look: @escaping () -> Look = { Look() },
    action: @escaping () -> Void
  ) -> NSMenuItem {
    let handler = MenuAction(action, look: look, isRepeat: isRepeat)
    let item = NSMenuItem(title: title, action: #selector(fire), chord: chord)
    item.target = handler
    item.representedObject = handler
    return item
  }

  @objc private func fire() {
    if !isRepeat() {
      run()
    }
  }

  func validateMenuItem(_ item: NSMenuItem) -> Bool {
    let now = look()
    item.state = now.on ? .on : .off
    if let title = now.title {
      item.title = title
    }
    // A repeat is answered though it does nothing, greyed or not: one that no item answers beeps.
    return now.enabled || isRepeat()
  }
}
