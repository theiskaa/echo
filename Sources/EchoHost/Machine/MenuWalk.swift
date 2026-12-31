import EchoWire

/// The menu commands of an app, from its menu bar down: those that are on, with the menus each is in. Left out are the
/// Apple menu, where the Mac is shut down and logged out of, and what the app's own menu holds in menus of its own,
/// which is Services. Pure, over a read that is Accessibility's in use and a tree in tests.
struct MenuWalk<Item> {
  /// What one item of a menu bar says of itself.
  struct Read {
    /// Its title; empty for a line between commands, and for a menu itself, which its item names.
    var title = ""
    /// Whether it is on.
    var isOn = true
    /// Its shortcut, as a menu writes it; empty for none.
    var keys = ""
    /// What is in it: for a menu bar its titles, for a title or a command that opens a menu that menu, for a menu its
    /// commands; empty for a command.
    var children: [Item] = []
  }

  /// A command the walk found.
  struct Found {
    /// The item.
    let item: Item
    /// Its title, whole, where the command's is cut to fit a message.
    let title: String
    /// What the viewer is told of it.
    let command: MenuCommand
  }

  /// Reads an item; nil when it doesn't answer.
  let read: (Item) -> Read?
  /// Whether to go on, asked before each read.
  let goes: () -> Bool

  /// The commands under a menu bar.
  ///
  /// - Parameters:
  ///   - bar: The menu bar.
  ///   - most: The most to find.
  /// - Returns: The commands, in the menus' order, as far as the walk went.
  func commands(under bar: Item, most: Int = MenuCommands.most) -> [Found] {
    var found: [Found] = []
    // The Apple menu is always first and the app's own second.
    let titles = asked(bar)?.children ?? []
    for index in titles.indices.dropFirst() {
      if let title = asked(titles[index]), title.isOn {
        add(title, in: title.title, nested: index > 1, most: most, to: &found)
      }
    }
    return found
  }

  // The commands of an item's menu, and of the menus in it while `nested`.
  private func add(
    _ opener: Read,
    in path: String,
    nested: Bool,
    most: Int,
    to found: inout [Found]
  ) {
    for item in opener.children.flatMap({ asked($0)?.children ?? [] }) {
      guard found.count < most else {
        return
      }
      guard let read = asked(item), read.isOn, !read.title.isEmpty else {
        continue
      }
      if read.children.isEmpty {
        let command = MenuCommand(menu: path, title: read.title, keys: read.keys)
        found.append(Found(item: item, title: read.title, command: command))
      } else if nested {
        add(read, in: "\(path) › \(read.title)", nested: true, most: most, to: &found)
      }
    }
  }

  private func asked(_ item: Item) -> Read? {
    goes() ? read(item) : nil
  }
}
