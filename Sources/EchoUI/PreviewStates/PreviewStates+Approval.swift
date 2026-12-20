#if DEBUG
  extension PreviewStates {
    static let approval = ApprovalState(
      title: "Maya's iMac wants to use this Mac",
      message: "Allow it only if you are expecting it.",
      codeLabel: "Check that Maya's iMac shows the same code",
      code: "471 905",
      control: SwitchRowState(title: "Let it control this Mac", detail: nil, isOn: true, symbol: "cursorarrow"),
      remember: SwitchRowState(title: "Remember Maya's iMac", detail: nil, isOn: true, symbol: "bookmark"),
      hear: PreviewStates.hearChoice,
      unlock: PreviewStates.unlockChoice,
      deny: "Don't Allow",
      allow: "Allow",
      countdown: "Closes in 0:52 if you don't answer."
    )

    /// "Let it hear this Mac", off.
    static let hearChoice = SwitchRowState(
      title: "Let it hear this Mac",
      detail: "It hears everything this Mac plays: other apps, alerts and calls too.",
      isOn: false,
      symbol: "speaker.wave.2"
    )

    /// "Let it unlock this Mac", off.
    static let unlockChoice = SwitchRowState(
      title: "Let it unlock this Mac",
      detail: "It can type this Mac's password at the lock screen. Echo never keeps it.",
      isOn: false,
      symbol: "lock.open"
    )

    /// The prompt for a Mac that will only watch: Unlock can't be turned on.
    static var approvalOnlyWatch: ApprovalState {
      var state = approval
      state.control.isOn = false
      state.unlock.isEnabled = false
      state.choicesNote = "Let it control this Mac to let it unlock it too."
      return state
    }

    /// The prompt for a Mac let in once: neither Sound nor Unlock can be turned on.
    static var approvalOnce: ApprovalState {
      var state = approval
      state.remember.isOn = false
      state.hear.isEnabled = false
      state.unlock.isEnabled = false
      state.choicesNote = "Remember Maya's iMac to let it hear or unlock this Mac."
      return state
    }

    /// The prompt in its last ten seconds.
    static var approvalUrgent: ApprovalState {
      var state = approval
      state.countdown = "Closes in 0:08 if you don't answer."
      state.urgent = true
      return state
    }

    /// The prompt held a moment after nobody answered in time.
    static var approvalRanOut: ApprovalState {
      var state = approval
      state.title = "No answer in time"
      state.message = "Maya's iMac wasn't let in. It can ask again."
      state.ranOut = true
      return state
    }
  }
#endif
