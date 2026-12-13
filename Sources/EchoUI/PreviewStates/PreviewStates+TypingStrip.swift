#if DEBUG
  extension PreviewStates {
    /// The strip of typed text: dictation waiting, an input method composing inside it, text kept through a pause, and
    /// text with a line break that can't go until it is removed.
    static var typingStrips: [TypingStripState] {
      [
        stripWaiting, stripComposing, stripPaused, stripLineBreak, stripMoved, stripHidden, stripAttempts, stripLive,
        stripLine, stripLineEmpty,
      ]
    }

    /// Live typing with the keyboard up and nothing waiting: only the choice of Live or Line shows.
    static var stripLive: TypingStripState {
      var strip = strip("", composing: "", note: nil, canSend: false)
      strip.modes = modes(line: false, canSwitch: true)
      return strip
    }

    /// A line written in Line, ready to insert, with or without Return.
    static var stripLine: TypingStripState {
      var strip = strip("Thanks, I'll look at it tomorrow morning", composing: "", note: nil, canSend: true)
      strip.modes = modes(line: true, canSwitch: false)
      strip.send = "Insert"
      strip.sendAndReturn = "Insert and Return"
      strip.placeholder = "Write a line for Studio"
      return strip
    }

    /// Line on with nothing written yet.
    static var stripLineEmpty: TypingStripState {
      var strip = stripLine
      strip.waiting = ""
      strip.canSend = false
      strip.modes = modes(line: true, canSwitch: true)
      return strip
    }

    private static func modes(line: Bool, canSwitch: Bool) -> TypingStripModes {
      TypingStripModes(label: "Typing", live: "Live", line: "Line", lineOn: line, canSwitch: canSwitch)
    }

    /// Dictation waiting.
    static var stripWaiting: TypingStripState {
      strip("Run the tests again and tell me what failed", composing: "", note: nil, canSend: true)
    }

    /// An input method composing a word in the middle of what waits.
    static var stripComposing: TypingStripState {
      strip("今日は", composing: "てんき", after: "です", note: nil, canSend: false)
    }

    /// Text kept through a pause.
    static var stripPaused: TypingStripState {
      strip("git push", composing: "", note: "The picture is paused. What you type waits here.", canSend: false)
    }

    /// Text with a line break inside, shown by its symbol, which can't go until it is removed.
    static var stripLineBreak: TypingStripState {
      strip(
        "rm -rf build↵make test",
        composing: "",
        note: "Remove the line break ↵ to send. It would press Return partway.",
        canSend: false
      )
    }

    /// Text whose place on the Mac may have changed since it was typed: it goes only by Send Here.
    static var stripMoved: TypingStripState {
      var strip = strip(
        "deploy now",
        composing: "",
        note: "Where this goes on Studio may have changed. Check before you send it.",
        canSend: true
      )
      strip.send = "Send Here"
      strip.sendAndReturn = "Send Here and Return"
      return strip
    }

    /// Text hidden while Studio's field is a password field, where nothing sends.
    static var stripHidden: TypingStripState {
      strip(
        "",
        composing: "",
        note: "Your typing is hidden while Studio asks for a password, and won't go there.",
        canSend: false
      )
    }

    /// Two sends that may not have reached Studio, kept apart from what is typed after them.
    static var stripAttempts: TypingStripState {
      var strip = strip("git status", composing: "", note: nil, canSend: true)
      strip.attempts = [
        TypingStripAttempt(
          text: "git commit -m \"fix the build\"",
          detail: "May not have reached Studio. Return was asked for too."
        ),
        TypingStripAttempt(text: "and push it", detail: "May not have reached Studio."),
      ]
      strip.edit = "Edit"
      strip.discard = "Discard"
      return strip
    }

    /// Studio's picture while controlling, with the strip over the keys row.
    static func mobileKeysStrip(_ strip: TypingStripState, row: KeyRowState = keyRow) -> MobileMainState {
      var state = mobileKeys(PreviewStates.keyRowTyping(row))
      state.strip = strip
      return state
    }

    private static func strip(
      _ waiting: String,
      composing: String,
      after: String = "",
      note: String?,
      canSend: Bool
    ) -> TypingStripState {
      TypingStripState(
        waiting: waiting,
        composing: composing,
        after: after,
        note: note,
        send: "Send",
        sendAndReturn: "Send and Return",
        clear: "Clear",
        canSend: canSend
      )
    }
  }
#endif
