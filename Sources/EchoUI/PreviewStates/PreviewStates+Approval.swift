#if DEBUG
  /// The question whether a device may use this Mac, on the prompt and on the sheet whose code it scanned.
  extension PreviewStates {
    static let approval = ApprovalState(
      symbol: "desktopcomputer",
      title: "Allow Maya’s iMac?",
      message: "It wants to use this Mac with Echo. Allow it only if you are expecting it.",
      code: ApprovalState.Code(label: "Check that Maya’s iMac shows the same code", digits: "471 905"),
      control: SwitchRowState(title: "Let it control this Mac", detail: nil, isOn: true, symbol: "cursorarrow"),
      remember: SwitchRowState(title: "Remember it", detail: nil, isOn: true, symbol: "bookmark"),
      hear: SwitchRowState(title: "Let it hear this Mac", detail: nil, isOn: false, symbol: "speaker.wave.2"),
      unlock: SwitchRowState(title: "Let it unlock this Mac", detail: nil, isOn: false, symbol: "lock.open"),
      note: "Change sound and unlock in Settings › Devices.",
      deny: "Don't Allow",
      allow: "Allow",
      countdown: "Closes in 0:52"
    )

    /// Sound and Unlock turned on, each saying what it gives away.
    static let approvalHears = variant(approval) { state in
      state.hear.isOn = true
      state.hear.detail = "It hears everything this Mac plays: other apps, alerts and calls too."
      state.unlock?.isOn = true
      state.unlock?.detail = "It can type your password at the lock screen. Echo never keeps it."
    }

    /// The prompt for a Mac that will only watch: Unlock can't be turned on.
    static let approvalOnlyWatch = variant(approval) { state in
      state.control?.isOn = false
      state.unlock?.isEnabled = false
      state.note = "Let it control this Mac to let it unlock it too."
    }

    /// The prompt for a Mac let in once: neither Sound nor Unlock can be turned on.
    static let approvalOnce = variant(approval) { state in
      state.remember?.isOn = false
      state.hear.isEnabled = false
      state.unlock?.isEnabled = false
      state.note = "Remember it to let it hear or unlock this Mac."
    }

    /// The prompt in its last ten seconds.
    static let approvalUrgent = variant(approval) { state in
      state.countdown = "Closes in 0:08"
      state.urgent = true
    }

    /// The prompt held a moment after nobody answered in time.
    static let approvalRanOut = variant(approval) { state in
      state.title = "No answer in time"
      state.message = "Maya’s iMac wasn't let in. It can ask again."
      state.ranOut = true
    }

    /// The question on the sheet whose code an iPhone scanned: no code to compare, and Sound and Unlock alone.
    static let approvalScanned = variant(approval) { state in
      state.symbol = "iphone"
      state.title = "Allow Maya’s iPhone?"
      state.message = "It scanned the code on this Mac. Allow it only if the iPhone says Click Allow."
      state.code = nil
      state.control = nil
      state.remember = nil
      state.note = "You can change these in Settings › Devices."
    }

    /// The same for one that will only watch: no Unlock.
    static let approvalScannedOnlyWatch = variant(approvalScanned) { state in
      state.unlock = nil
      state.note = "You can change this in Settings › Devices."
    }
  }
#endif
