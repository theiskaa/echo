#if DEBUG
  extension PreviewStates {
    /// The strip of typed text: dictation waiting, an input method composing after it, and text kept through a pause.
    static var typingStrips: [TypingStripState] {
      [
        strip("Run the tests again and tell me what failed", composing: "", note: nil, canSend: true),
        strip("今日は", composing: "てんき", note: nil, canSend: true),
        strip("git push", composing: "", note: "The picture is paused. What you type waits here.", canSend: false),
      ]
    }

    private static func strip(_ waiting: String, composing: String, note: String?, canSend: Bool) -> TypingStripState {
      TypingStripState(
        waiting: waiting,
        composing: composing,
        note: note,
        send: "Send",
        sendAndReturn: "Send and Return",
        clear: "Clear",
        canSend: canSend
      )
    }
  }
#endif
