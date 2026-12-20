import AppKit

/// The View menu's items for the window in front, swapped as the menu opens: Settings' own while Settings is key, a
/// visit's while it isn't, as an app's View menu follows its key window. A visit's items keep answering their keys
/// while hidden, as they did from Settings before. The menu's item keeps it as its represented object, since a menu
/// holds its delegate weakly.
final class ViewMenuItems: NSObject, NSMenuDelegate {
  private let visit: [NSMenuItem]
  private let settings: [NSMenuItem]
  private let settingsIsKey: () -> Bool

  /// Swaps the items of `menu` that way from now on.
  ///
  /// - Parameters:
  ///   - item: The main menu's item that opens the View menu, which keeps the swap.
  ///   - visit: A visit's items, shown while Settings isn't key; one hidden already, as Zoom In's twin, stays hidden.
  ///   - settings: Settings' items, shown while it is.
  ///   - settingsIsKey: Whether Settings is the key window.
  static func swap(
    _ item: NSMenuItem,
    visit: [NSMenuItem],
    settings: [NSMenuItem],
    settingsIsKey: @escaping () -> Bool
  ) {
    let swap = ViewMenuItems(visit: visit.filter { !$0.isHidden }, settings: settings, settingsIsKey: settingsIsKey)
    item.submenu?.delegate = swap
    item.representedObject = swap
    for shown in swap.visit {
      shown.allowsKeyEquivalentWhenHidden = true
    }
    for hidden in settings {
      hidden.isHidden = true
    }
  }

  private init(visit: [NSMenuItem], settings: [NSMenuItem], settingsIsKey: @escaping () -> Bool) {
    self.visit = visit
    self.settings = settings
    self.settingsIsKey = settingsIsKey
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    let inSettings = settingsIsKey()
    for item in visit {
      item.isHidden = inSettings
    }
    for item in settings {
      item.isHidden = !inSettings
    }
  }
}
