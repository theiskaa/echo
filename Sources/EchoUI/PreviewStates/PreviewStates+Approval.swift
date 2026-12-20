#if DEBUG
  extension PreviewStates {
    static let approval = ApprovalState(
      title: "Maya's iMac wants to use this Mac",
      message: "Allow it only if you are expecting it.",
      codeLabel: "Check that Maya's iMac shows the same code",
      code: "471 905",
      control: "Let it control this Mac",
      controls: true,
      remember: "Remember Maya's iMac",
      remembers: true,
      unlock: "Let it unlock this Mac",
      unlockDetail: "It can type this Mac's password at the lock screen. Echo never keeps it.",
      unlocks: false,
      deny: "Don't Allow",
      allow: "Allow",
      countdown: "Closes in 0:52 if you don't answer."
    )

    /// The prompt for a Mac that will only watch: no Unlock to offer.
    static var approvalOnlyWatch: ApprovalState {
      var state = approval
      state.controls = false
      state.unlock = nil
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
