#if DEBUG
  extension PreviewStates {
    /// The microphone not open yet.
    static let talkReady = variant(talkListening) {
      $0.placeholder = "Getting ready…"
      $0.hears = false
    }

    /// The microphone open and nothing heard.
    static let talkListening = TalkState(
      placeholder: "Listening…",
      hint: "Tap ✓ to send it, or a word to fix it",
      type: "Send",
      typeAndReturn: "Send and Return",
      discard: "Discard",
      fix: "Fix Words"
    )

    /// Words heard, the last of them not settled.
    static let talkWords = variant(talkListening) {
      $0.settled = "Ask the hut for"
      $0.open = " two beds on Friday"
    }

    /// The words going with Return after them.
    static let talkReturn = variant(talkWords) { $0.end = .typeAndReturn }

    /// More words than the room shows.
    static let talkLong = variant(talkListening) {
      $0.settled = """
        Ask the hut for two beds on Friday, and say we come up from the lake after the last boat, so nobody waits with \
        dinner. We are four if Lena finds a rope, three if not, and one of us eats no meat. If the bridge at the second \
        stream is still out we take the long way round by the old mill, which is an hour more, and call from the top
        """
      $0.open = " where there is a signal again"
    }

    /// The words at the smallest size the person can choose and the largest.
    static let talkSmallest = variant(talkLong) { $0.size = .smallest }
    static let talkLargest = variant(talkLong) { $0.size = .largest }

    /// Words in a script written from the right.
    static let talkRightToLeft = variant(talkListening) {
      $0.settled = "اطلب من الكوخ سريرين"
      $0.open = " يوم الجمعة"
      $0.isRightToLeft = true
    }

    /// The two ends that light.
    static let talkEnds = [talkWords, talkReturn]

    /// The words in every state they take.
    static let talks = [
      PreviewSample(name: "getting ready", state: talkReady),
      PreviewSample(name: "listening", state: talkListening),
      PreviewSample(name: "words", state: talkWords),
      PreviewSample(name: "a long text", state: talkLong),
      PreviewSample(name: "from the right", state: talkRightToLeft),
      PreviewSample(name: "the smallest", state: talkSmallest),
      PreviewSample(name: "the largest", state: talkLargest),
    ]

    /// The keys row while the person talks.
    static func keyRow(talking talk: TalkState) -> KeyRowState {
      variant(keyRow) { $0.talk = talk }
    }

    /// The same with a hardware keyboard, so with no Keyboard key.
    static var keyRowHardwareTalking: KeyRowState {
      variant(keyRowHardware) { $0.talk = talkWords }
    }

    /// Two words heard, and the quiet between them.
    @MainActor static var talkBeat: TalkBeat {
      let beat = TalkBeat()
      let word: [Float] = [0.02, 0.06, 0.14, 0.3, 0.22, 0.1, 0.16, 0.08, 0.03, 0.01]
      let quiet: [Float] = [0.004, 0.005, 0.006, 0.004]
      beat.hear(word + quiet + word.reversed() + word + quiet + quiet + word + word.reversed())
      return beat
    }
  }
#endif
