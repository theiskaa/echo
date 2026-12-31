#if DEBUG
  extension PreviewStates {
    /// The tip the first time the keys row's Paste is used.
    static let pasteTip = KeyRowTip(
      NoteCardState(
        title: "Paste without being asked",
        words: "Set Paste from Other Apps to Allow in Settings › Echo.",
        action: "Open Settings",
        close: "Close"
      ),
      isAdvice: true
    )

    /// The tip when Paste sent nothing, whose button pastes the Mac's own copy instead.
    static let pasteMissedTip = KeyRowTip(
      NoteCardState(
        title: "Not pasted",
        words: "The app you copied from keeps this private, so Echo doesn’t send it.",
        action: "Paste from Everly’s MacBook Pro",
        close: "Close"
      ),
      action: .pasteMacCopy
    )

    static let noteCards = [
      pasteMissedTip.note,
      pasteTip.note,
      NoteCardState(words: "Swipe three fingers on the screen to switch desktops, or up for Mission Control."),
    ]
  }
#endif
