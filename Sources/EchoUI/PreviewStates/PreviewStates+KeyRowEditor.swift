#if DEBUG
  extension PreviewStates {
    /// Customize Keys with the sample's row: Actions leading its left card, the middle's keys, the favorites after, and
    /// the keys in no part to add.
    static var keyRowEditor: KeyRowEditorState {
      let row = keyRow
      let cap = keyRowCap
      let names: [KeyRowPart: String] = [.left: "Left", .middle: "Middle", .more: "Favorites"]
      let place = { (key: KeyRowKey, part: KeyRowPart, removable: Bool) in
        KeyRowEditorState.Row(
          key: key,
          cap: cap(key),
          spoken: "\(cap(key).name), \(names[part] ?? "")",
          removable: removable,
          places: [KeyRowPart.left, .middle, .more]
            .filter { $0 != part }
            .map { KeyRowEditorState.Place(title: "Move to \(names[$0] ?? "")", part: $0, isEnabled: true) }
        )
      }
      let add = { (key: KeyRowKey, name: String, face: KeyRowFace) in
        KeyRowEditorState.Row(
          key: key,
          cap: KeyRowCap(key: key, face: face, name: name),
          spoken: name,
          removable: false,
          places: [KeyRowPart.left, .middle, .more]
            .map { KeyRowEditorState.Place(title: "Add to \(names[$0] ?? "")", part: $0, isEnabled: true) }
        )
      }
      let more = row.shortcuts.filter { $0 != .allKeys }
      let stays = { (key: KeyRowKey) in
        KeyRowEditorState.Row(key: key, cap: cap(key), spoken: "\(cap(key).name), Right", removable: false, places: [])
      }
      return KeyRowEditorState(
        title: "Customize Keys",
        yourKeys: "Your keys",
        parts: [
          KeyRowEditorState.Part(
            part: .left,
            title: "Left",
            footnote: "Always there",
            rows: [
              place(.palette, .left, false),
              KeyRowEditorState.Row(
                key: .talk,
                cap: cap(.talk),
                spoken: "\(cap(.talk).name), Left",
                removable: false,
                places: []
              ),
            ]
          ),
          KeyRowEditorState.Part(
            part: .middle,
            title: "Middle",
            footnote: "Scrolls",
            rows: row.middle.map { place($0, .middle, true) }
          ),
          KeyRowEditorState.Part(
            part: .more,
            title: "Favorites",
            footnote: "Behind More",
            rows: more.map { place($0, .more, true) }
          ),
        ],
        rightTitle: "Right",
        right: row.right.map(stays),
        rightFootnote: "Always there",
        arrows: SwitchRowState(title: "Arrows", detail: nil, isOn: true),
        dragHint: "Drag a key to move it, or out to remove it. Tap for more.",
        addTitle: "Add",
        groups: [
          KeyRowEditorState.Group(
            title: "Keys",
            rows: [
              add(.space, "Space", .symbol(KeyRowSymbols.space)),
              add(.returnKey, "Return", .symbol(KeyRowSymbols.returnKey)),
              add(.delete, "Delete", .symbol(KeyRowSymbols.delete)),
            ]
          ),
          KeyRowEditorState.Group(
            title: "Mac",
            rows: [
              add(.windows, "Windows", .symbol(KeyRowSymbols.windows)),
              add(.lastWindow, "Last Window", .symbol(KeyRowSymbols.lastWindow)),
              add(.desktopLeft, "Desktop Left", .symbol(KeyRowSymbols.desktopLeft)),
              add(.desktopRight, "Desktop Right", .symbol(KeyRowSymbols.desktopRight)),
              add(.lookUp, "Look Up", .symbol(KeyRowSymbols.lookUp)),
            ]
          ),
        ],
        newShortcut: "New Shortcut…",
        words: KeyRowEditorState.Words(remove: "Remove", moveUp: "Move Up", moveDown: "Move Down"),
        reset: "Reset to Default",
        resetQuestion: QuestionState(
          title: "Reset the keys row?",
          message: "Your keys and their order go back to the default. Your shortcuts stay under Add.",
          confirm: "Reset",
          cancel: "Cancel"
        ),
        commandsTitle: "Hold ⌘ for Commands",
        commands: commandItems.map { KeyRowEditorState.Command(item: $0, isOn: $0.command != .quitApp) },
        commandsFootnote: "Hold ⌘ still to show these over the trackpad. Slide to one and lift, or let go and tap."
      )
    }

    /// Customize Keys for full screen with the sample's keys: theirs at the left, Actions and the tools at the right.
    static var sidesEditor: KeyRowEditorState {
      variant(keyRowEditor) { editor in
        var (tools, keys) = (editor.parts[0], editor.parts[1])
        (keys.title, keys.footnote) = ("Left", "Scrolls when full")
        (tools.title, tools.stays) = ("Right", editor.right)
        editor.yourKeys = "In full screen"
        editor.parts = [keys, tools]
        editor.sideBySide = true
        (editor.right, editor.commands) = ([], [])
      }
    }

    /// The form for a new shortcut: ⇧⌘ and F4 picked, named Screenshot.
    static var shortcutEditor: ShortcutEditorState {
      ShortcutEditorState(
        title: "New Shortcut",
        keysTitle: "Keys",
        modifiers: [
          ShortcutEditorState.Modifier(glyph: "⌃", name: "Control", isOn: false, value: "Off"),
          ShortcutEditorState.Modifier(glyph: "⌥", name: "Option", isOn: false, value: "Off"),
          ShortcutEditorState.Modifier(glyph: "⇧", name: "Shift", isOn: true, value: "On"),
          ShortcutEditorState.Modifier(glyph: "⌘", name: "Command", isOn: true, value: "On"),
        ],
        key: MenuRowState(title: "Key", choices: ["None", "Return", "Delete", "F4"], chosen: 3),
        keyFace: "F4",
        keysFootnote: "Tap the keys that go together, then choose the last one.",
        nameTitle: "Name",
        name: "Screenshot",
        nameFootnote: "Left empty, it is called ⇧⌘F4.",
        save: "Save",
        canSave: true,
        isChanged: true,
        delete: nil,
        deleteQuestion: nil
      )
    }

    /// The form as it opens for a new shortcut: no key held, none picked, and Save off.
    static var shortcutEditorEmpty: ShortcutEditorState {
      var form = shortcutEditor
      form.modifiers = form.modifiers.map {
        ShortcutEditorState.Modifier(glyph: $0.glyph, name: $0.name, isOn: false, value: "Off")
      }
      form.key.chosen = 0
      form.keyFace = "Key"
      form.name = ""
      form.nameFootnote = "Leave empty to name it after its keys."
      form.canSave = false
      form.isChanged = false
      return form
    }
  }
#endif
