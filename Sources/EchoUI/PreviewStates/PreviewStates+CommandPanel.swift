#if DEBUG
  extension PreviewStates {
    /// The Mac's commands as the panel shows them in English, in their order, Quit App last.
    static var commandItems: [CommandPanelState.Item] {
      let words: [(MacCommand, String, String, String)] = [
        (.undo, "Undo", "⌘Z", "Command Z"), (.redo, "Redo", "⇧⌘Z", "Shift Command Z"),
        (.cut, "Cut", "⌘X", "Command X"), (.copy, "Copy", "⌘C", "Command C"),
        (.paste, "Paste", "⌘V", "Command V"), (.selectAll, "Select All", "⌘A", "Command A"),
        (.find, "Find", "⌘F", "Command F"), (.save, "Save", "⌘S", "Command S"),
        (.newTab, "New Tab", "⌘T", "Command T"), (.closeWindow, "Close Window", "⌘W", "Command W"),
        (.switchApp, "Switch App", "⌘⇥", "Command Tab"), (.quitApp, "Quit App", "⌘Q", "Command Q"),
      ]
      return words.map { command, name, keys, spoken in
        CommandPanelState.Item(
          command: command,
          name: name,
          keys: keys,
          spoken: spoken,
          symbol: KeyRowSymbols.command(command)
        )
      }
    }

    /// The panel of the Mac's commands as it comes, Quit App left off, with Undo under the finger that opened it.
    static var commandPanel: CommandPanelState {
      CommandPanelState(
        title: "Commands",
        items: commandItems.filter { $0.command != .quitApp },
        under: .undo,
        close: "Close"
      )
    }

    /// The panel with every command on, Quit App last, with Undo under the finger.
    static var commandPanelAll: CommandPanelState {
      let more: [(MacCommand, String, String, String)] = [
        (.minimize, "Minimize", "⌘M", "Command M"), (.hideApp, "Hide App", "⌘H", "Command H"),
        (.commandB, "Send ⌘B", "⌘B", "Command B"), (.screenshot, "Screenshot", "⇧⌘4", "Shift Command 4"),
        (.screenshotToolbar, "Screenshot Toolbar", "⇧⌘5", "Shift Command 5"),
      ]
      let extra = more.map { command, name, keys, spoken in
        CommandPanelState.Item(
          command: command,
          name: name,
          keys: keys,
          spoken: spoken,
          symbol: KeyRowSymbols.command(command)
        )
      }
      let quit = commandItems.filter { $0.command == .quitApp }
      let others = commandItems.filter { $0.command != .quitApp }
      return CommandPanelState(title: "Commands", items: others + extra + quit, under: .undo, close: "Close")
    }

    /// The keys row with ⌘ held a moment, the panel of the Mac's commands open over the pad, Undo under the finger.
    static var keyRowCommands: KeyRowState {
      var row = keyRow(latches: [.command: .held], swapped: false)
      row.panel = commandPanel
      return row
    }

    /// The keys row with ⌘ held a moment and every command on, the panel holding all of them.
    static var keyRowCommandsAll: KeyRowState {
      var row = keyRow(latches: [.command: .held], swapped: false)
      row.panel = commandPanelAll
      return row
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
