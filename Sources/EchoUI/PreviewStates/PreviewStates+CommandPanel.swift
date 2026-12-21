#if DEBUG
  extension PreviewStates {
    private static let standardCommands: [(MacCommand, String, String, String)] = [
      (.undo, "Undo", "⌘Z", "Command Z"), (.redo, "Redo", "⇧⌘Z", "Shift Command Z"),
      (.cut, "Cut", "⌘X", "Command X"), (.copy, "Copy", "⌘C", "Command C"),
      (.paste, "Paste", "⌘V", "Command V"), (.selectAll, "Select All", "⌘A", "Command A"),
      (.find, "Find", "⌘F", "Command F"), (.save, "Save", "⌘S", "Command S"),
      (.newTab, "New Tab", "⌘T", "Command T"), (.closeWindow, "Close Window", "⌘W", "Command W"),
      (.switchApp, "Switch App", "⌘⇥", "Command Tab"),
    ]
    private static let quitCommand: (MacCommand, String, String, String) = (.quitApp, "Quit App", "⌘Q", "Command Q")
    private static let moreCommands: [(MacCommand, String, String, String)] = [
      (.minimize, "Minimize", "⌘M", "Command M"), (.hideApp, "Hide App", "⌘H", "Command H"),
      (.commandB, "Send ⌘B", "⌘B", "Command B"), (.screenshot, "Screenshot", "⇧⌘4", "Shift Command 4"),
      (.screenshotToolbar, "Screenshot Toolbar", "⇧⌘5", "Shift Command 5"),
    ]

    private static func items(_ words: [(MacCommand, String, String, String)]) -> [CommandPanelState.Item] {
      words.map { command, name, keys, spoken in
        .init(command: command, name: name, keys: keys, spoken: spoken, symbol: KeyRowSymbols.command(command))
      }
    }

    static let commandItems = items(standardCommands + [quitCommand])
    static let commandPanel = CommandPanelState(
      title: "Commands",
      items: items(standardCommands),
      under: .undo,
      close: "Close"
    )
    static let commandPanelAll = variant(commandPanel) {
      $0.items += items(moreCommands + [quitCommand])
    }

    /// The keys row with ⌘ held a moment, the panel of the Mac's commands open over the pad, Undo under the finger.
    static var keyRowCommands: KeyRowState {
      variant(keyRow(latches: [.command: .held], swapped: false)) { $0.panel = commandPanel }
    }

    /// The keys row with ⌘ held a moment and every command on, the panel holding all of them.
    static var keyRowCommandsAll: KeyRowState {
      variant(keyRowCommands) { $0.panel = commandPanelAll }
    }

    /// The same, the finger lifted on nothing, so a tap chooses.
    static var keyRowCommandsTap: KeyRowState {
      var row = keyRow
      row.panel = commandPanel
      row.panel?.under = nil
      return row
    }
  }
#endif
