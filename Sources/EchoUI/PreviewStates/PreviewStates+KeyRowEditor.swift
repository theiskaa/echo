#if DEBUG
  extension PreviewStates {
    /// Customize Keys with the row as it comes: esc and ⌘ on the left, the other modifiers, tab, Paste and Pointing in
    /// the middle, the favorites after, and the keys in no part to add.
    static var keyRowEditor: KeyRowEditorState {
      let row = keyRow
      let cap = keyRowCap
      let names: [KeyRowPart: String] = [.left: "Left", .middle: "Middle", .more: "Favorites"]
      let place = { (key: KeyRowKey, part: KeyRowPart) in
        KeyRowEditorState.Row(
          key: key,
          cap: cap(key),
          spoken: "\(cap(key).name), \(names[part] ?? "")",
          removable: true,
          places: [KeyRowPart.left, .middle, .more]
            .filter { $0 != part }
            .map { KeyRowEditorState.Place(title: "Move to \(names[$0] ?? "")", part: $0, isEnabled: $0 != .left) }
        )
      }
      let add = { (key: KeyRowKey, name: String, face: KeyRowFace) in
        KeyRowEditorState.Row(
          key: key,
          cap: KeyRowCap(key: key, face: face, name: name),
          spoken: name,
          removable: false,
          places: [KeyRowPart.left, .middle, .more]
            .map { KeyRowEditorState.Place(title: "Add to \(names[$0] ?? "")", part: $0, isEnabled: $0 != .left) }
        )
      }
      let more = row.shortcuts.filter { $0 != .allKeys }
      return KeyRowEditorState(
        title: "Customize Keys",
        preview: row,
        previewWidth: nil,
        scrolls: "At this width, the middle scrolls.",
        fits: "At this width, every key fits.",
        parts: [
          KeyRowEditorState.Part(
            part: .left,
            title: "Left",
            footnote: "Up to two keys, always at the left end. On a very narrow screen they scroll with the middle.",
            rows: row.left.map { place($0, .left) }
          ),
          KeyRowEditorState.Part(
            part: .middle,
            title: "Middle",
            footnote: "Scrolls sideways when the keys don't fit.",
            rows: row.middle.map { place($0, .middle) }
          ),
          KeyRowEditorState.Part(
            part: .more,
            title: "Favorites",
            footnote: "More swaps these in for your keys.",
            rows: more.map { place($0, .more) }
          ),
        ],
        rightTitle: "Right",
        more: KeyRowEditorState.Row(key: .more, cap: cap(.more), spoken: cap(.more).name, removable: false, places: []),
        arrows: SwitchRowState(title: "Arrows", detail: nil, isOn: true),
        rightFootnote: "Always in view.",
        addTitle: "Add Keys",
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
              add(.desktopLeft, "Desktop Left", .symbol(KeyRowSymbols.desktopLeft)),
              add(.desktopRight, "Desktop Right", .symbol(KeyRowSymbols.desktopRight)),
              add(.lookUp, "Look Up", .symbol(KeyRowSymbols.lookUp)),
            ]
          ),
          KeyRowEditorState.Group(title: "Your Shortcuts", rows: [], new: "New Shortcut…"),
        ],
        words: KeyRowEditorState.Words(
          move: "Move",
          remove: "Remove",
          moveUp: "Move Up",
          moveDown: "Move Down",
          add: "Add"
        ),
        reset: "Reset to Default",
        resetQuestion: QuestionState(
          title: "Reset the keys row?",
          message: "Your keys and their order go back to the default. Your shortcuts stay under Add Keys.",
          confirm: "Reset",
          cancel: "Cancel"
        ),
        commandsTitle: "Hold ⌘ for Commands",
        commands: commandItems.map { KeyRowEditorState.Command(item: $0, isOn: $0.command != .quitApp) },
        commandsFootnote: "Hold ⌘ still to show these over the trackpad. Slide to one and lift, or let go and tap."
      )
    }

    /// The form for a new shortcut: ⌘⇧ and 4 picked, named Screenshot.
    static var shortcutEditor: ShortcutEditorState {
      ShortcutEditorState(
        title: "New Shortcut",
        nameTitle: "Name",
        name: "Screenshot",
        nameFootnote: "Leave empty to name it after its keys.",
        keysTitle: "Keys",
        modifiers: [
          SwitchRowState(title: "Control", detail: nil, isOn: false),
          SwitchRowState(title: "Option", detail: nil, isOn: false),
          SwitchRowState(title: "Shift", detail: nil, isOn: true),
          SwitchRowState(title: "Command", detail: nil, isOn: true),
        ],
        key: MenuRowState(title: "Key", choices: ["None", "Return", "Delete", "F4"], chosen: 3),
        shown: ["⇧", "⌘", "F4"],
        spoken: "Shift Command F4",
        warning: nil,
        save: "Save",
        canSave: true,
        cancel: "Cancel",
        delete: nil,
        deleteQuestion: nil
      )
    }
  }
#endif
