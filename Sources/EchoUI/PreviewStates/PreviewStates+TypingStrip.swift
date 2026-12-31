#if DEBUG
  extension PreviewStates {
    /// The typing row: dictation waiting, an input method composing inside it, a line kept through a pause and Live's
    /// typing over one, text with a line break that can't go until it is removed, in the field and as it comes in Live,
    /// Live, Line empty, with a line and with a long one, and what was said with a word of it to fix.
    static var typingStrips: [TypingStripState] {
      [
        stripWaiting, stripComposing, stripPaused, stripAhead, stripLineBreak, stripRefused, stripMoved, stripHidden,
        stripAttempts, stripAttemptEdited, stripUnsent, stripKeys, stripLive, stripLine, stripLineLong, stripLineLonger,
        stripLineEmpty, stripFixing, stripFixingLong,
      ]
    }

    /// Live typing with the keyboard up and nothing waiting: only the choice of Live or Line shows.
    static var stripLive: TypingStripState {
      var strip = strip("", composing: "", note: nil, canSend: false)
      strip.modes = modes(line: false)
      return strip
    }

    /// A line written in Line, ready to insert, with or without Return, the caret at its end.
    static var stripLine: TypingStripState {
      line("Run the tests again")
    }

    /// A line of three lines on a phone, the field grown upward.
    static var stripLineLong: TypingStripState {
      line("Run the tests again and tell me what failed in checkout")
    }

    /// A line longer than the field's most lines on a phone, scrolled to its end; three lines in an iPad's column.
    static var stripLineLonger: TypingStripState {
      line(
        "Run the tests again and tell me what failed in checkout, then fix the discount rounding, "
          + "run them once more and push it when they pass"
      )
    }

    private static func line(_ words: String) -> TypingStripState {
      var strip = strip(words, composing: "", note: nil, canSend: true)
      strip.modes = modes(line: true)
      strip.placeholder = "Line for Everly’s MacBook Pro"
      strip.caret = words.count
      return strip
    }

    /// What was said, back to fix, the word that was tapped selected.
    static var stripFixing: TypingStripState {
      fixing("two", in: "Ask the hut for two beds on Friday")
    }

    /// The same early in more words than the field shows.
    static var stripFixingLong: TypingStripState {
      fixing("lake", in: talkLong.said)
    }

    private static func fixing(_ word: String, in said: String) -> TypingStripState {
      var strip = strip(said, composing: "", note: nil, canSend: true)
      strip.send = "Send"
      strip.sendAndReturn = "Send and Return"
      strip.caret = said.count
      strip.selected = said.firstRange(of: word)
        .map { said[..<$0.lowerBound].count..<said[..<$0.upperBound].count }
      strip.said = true
      return strip
    }

    /// Line on with nothing written yet.
    static var stripLineEmpty: TypingStripState {
      var strip = stripLine
      strip.waiting = ""
      strip.canSend = false
      strip.modes = modes(line: true)
      strip.caret = .zero
      return strip
    }

    private static func modes(line: Bool) -> TypingStripModes {
      TypingStripModes(label: "Typing", live: "Live", line: "Line", lineOn: line)
    }

    /// Dictation waiting.
    static var stripWaiting: TypingStripState {
      strip("Run the tests again and tell me what failed", composing: "", note: nil, canSend: true)
    }

    /// An input method composing a word in the middle of a line, the caret at the composition's end.
    static var stripComposing: TypingStripState {
      var strip = strip("今日は", composing: "てんき", after: "です", note: nil, canSend: false)
      strip.modes = modes(line: true)
      strip.caret = "今日はてんき".count
      return strip
    }

    /// A line kept through a pause.
    static var stripPaused: TypingStripState {
      var strip = line("git push")
      strip.note = "The picture is paused. What you type waits here."
      strip.canSend = false
      return strip
    }

    /// What was typed in Live over a paused picture, what may be a password as dots, which goes by itself as the
    /// picture is back.
    static var stripAhead: TypingStripState {
      var strip = strip("", composing: "", note: nil, canSend: false)
      strip.ahead = TypingStripAttempt(
        id: 0,
        text: "ssh studio↵•••••••",
        heading: "Not sent yet",
        hidden: "ssh studio↵, the rest hidden, as it may be a password"
      )
      return strip
    }

    /// Words said and never sent, as their talk was cut short.
    static var stripUnsent: TypingStripState {
      var strip = strip("", composing: "", note: nil, canSend: false)
      strip.attempts = [
        TypingStripAttempt(id: 0, text: "Ask the hut for two beds on Friday", heading: "Not sent yet", send: "Send")
      ]
      return strip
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

    /// Text with a line break inside that came in Live, kept apart with no field, as what is typed next goes.
    static var stripRefused: TypingStripState {
      var strip = strip("", composing: "", note: nil, canSend: false)
      strip.attempts = [
        TypingStripAttempt(
          id: 0,
          text: "rm -rf build↵make test",
          heading: "Remove the line break ↵ to send. It would press Return partway."
        )
      ]
      return strip
    }

    /// Text whose place on the Mac may have changed since it was typed: it goes only by Insert Here.
    static var stripMoved: TypingStripState {
      var strip = strip(
        "deploy now",
        composing: "",
        note: "Where this goes on Everly’s MacBook Pro may have changed. Check before you send it.",
        canSend: true
      )
      strip.send = "Insert Here"
      strip.sendAndReturn = "Insert Here and Return"
      return strip
    }

    /// Text hidden while the Mac's field is a password field, where nothing sends.
    static var stripHidden: TypingStripState {
      strip(
        "",
        composing: "",
        note: "Your typing is hidden while Everly’s MacBook Pro asks for a password, and won’t go there.",
        canSend: false
      )
    }

    /// Two sends that may not have reached the Mac, kept apart from what is typed after them.
    static var stripAttempts: TypingStripState {
      var strip = strip("git status", composing: "", note: nil, canSend: true)
      strip.attempts = [
        TypingStripAttempt(
          id: 0,
          text: "git commit -m \"fix the build\"",
          heading: "May not have reached Everly’s MacBook Pro",
          returned: "Return was asked for too."
        ),
        TypingStripAttempt(id: 1, text: "and push it"),
      ]
      return strip
    }

    /// One of them brought back to edit, the line that was being typed waiting its turn.
    static var stripAttemptEdited: TypingStripState {
      var strip = strip("and push it", composing: "", note: nil, canSend: true)
      strip.attempts = [
        TypingStripAttempt(
          id: 0,
          text: "git commit -m \"fix the build\"",
          heading: "May not have reached Everly’s MacBook Pro"
        ),
        TypingStripAttempt(id: 1, text: "git status", heading: "Comes back next"),
      ]
      return strip
    }

    /// A Return pressed in Live as the picture froze, which may not have reached the Mac.
    static var stripKeys: TypingStripState {
      var strip = strip("", composing: "", note: nil, canSend: false)
      strip.attempts = [
        TypingStripAttempt(id: 0, text: "↵", heading: "May not have reached Everly’s MacBook Pro", keys: "Return")
      ]
      return strip
    }

    /// The Mac's picture while controlling, with the typing row over the keys row, whose keys that act on the Mac go
    /// quiet in Line.
    static func mobileKeysStrip(_ strip: TypingStripState, row: KeyRowState = keyRow) -> MobileMainState {
      var row = PreviewStates.keyRowTyping(row)
      if strip.line {
        let actsOnTheMac = row.left + row.middle
        row.caps = row.caps.map { cap in
          var cap = cap
          cap.quiet = actsOnTheMac.contains(cap.key)
          return cap
        }
      }
      var state = mobileKeys(row)
      state.strip = strip
      return state
    }

    /// The Mac's picture while controlling, with the typing row and no keys row under it, as with a hardware keyboard.
    static func mobileStripAlone(_ strip: TypingStripState) -> MobileMainState {
      var state = mobileKeysStrip(strip)
      state.keys = nil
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
        send: "Insert",
        sendAndReturn: "Insert and Return",
        canSend: canSend,
        discard: "Discard"
      )
    }
  }
#endif
