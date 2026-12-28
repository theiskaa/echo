#if DEBUG
  extension PreviewStates {
    static func transferInProgress(_ line: String, percent: Int, detail: String? = nil) -> CornerCardState {
      CornerCardState(
        line: line,
        detail: detail,
        progress: Double(percent) / 100,
        percent: "\(percent)%",
        widestPercent: "100%",
        cancel: "Cancel",
        mark: .going
      )
    }

    static let sendingOne = transferInProgress("Sending report.pdf to Everly’s MacBook Pro…", percent: 40)
    static let sendingSeveral = transferInProgress(
      "Sending 12 items to Everly’s MacBook Pro…",
      percent: 72,
      detail: "and 1 more after it"
    )
    static let gettingPromised = CornerCardState(line: "Getting IMG_0412.heic…", mark: .going)
    static let droppedThere = CornerCardState(line: "report.pdf was dropped on Everly’s MacBook Pro.", mark: .done)
    static let savedThere = CornerCardState(
      line: "project is in that folder on Everly’s MacBook Pro.",
      detail: "3 links that point outside the folder weren’t sent.",
      mark: .done
    )
    static let shownThere = CornerCardState(
      line: "Shown in Finder on Everly’s MacBook Pro",
      detail: "report.pdf couldn’t go there. Move it to keep it: it goes in a week.",
      mark: .problem
    )
    static let pastedThere = CornerCardState(line: "Pasted on Everly’s MacBook Pro.", mark: .done)
    static let pasteSending = transferInProgress("Sending Picture.png to Everly’s MacBook Pro…", percent: 55)
    static let offeredToBring = CornerCardState(
      line: "Bring movie.mov here?",
      detail: "1.2 GB on Everly’s MacBook Pro",
      action: "Bring",
      cancel: "Cancel",
      mark: .offered
    )
    static let gettingCopy = transferInProgress("Getting report.pdf from Everly’s MacBook Pro…", percent: 40)
    static let copiedFrom = CornerCardState(line: "Copied from Everly’s MacBook Pro. Press ⌘V to paste.", mark: .done)
    static let transferFailed = CornerCardState(
      line: "The connection dropped. report.pdf wasn’t sent.",
      lineLimit: nil,
      mark: .problem
    )

    /// The same on an iPhone or iPad, whose card sends the file again.
    static let transferNotSent: CornerCardState = {
      var card = CornerCardState(
        line: "report.pdf not sent",
        lineLimit: nil,
        detail: "The connection dropped",
        action: "Send Again",
        cancel: "Close",
        mark: .problem
      )
      card.actionIsQuiet = true
      return card
    }()

    static let dropping = variant(controlling) { state in
      state.dropping = true
      state.note = "Drop to send to Everly’s MacBook Pro"
      state.statsLines = []
    }

    static let dropWhileWatching = variant(controlling) { state in
      state.mode = .watching
      state.note = "Take control to drop files there."
      state.statsLines = []
    }
  }
#endif
