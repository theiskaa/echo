#if DEBUG
  extension PreviewStates {
    private static func step(
      _ id: String,
      _ number: Int,
      _ text: String,
      _ detail: String?,
      _ state: GuideStep.State
    ) -> GuideStep {
      let drags = id == "drag"
      let word =
        switch state {
        case .done: "done"
        case .current: "now"
        case .later: "later"
        }
      let spoken = [drags ? "Drag Echo into the list in System Settings" : text, detail].compactMap { $0 }
        .joined(separator: ", ")
      return GuideStep(
        id: id,
        number: number,
        text: text,
        detail: drags ? nil : detail,
        iconCaption: drags ? detail : nil,
        state: state,
        accessibilityLabel: "Step \(number), \(word), \(spoken)"
      )
    }

    private static let orPlus = "or click + there and choose Echo"
    private static let password = "macOS may ask for your password."
    private static let quitReopenDetail = "Echo opens again and picks up here."
    private static let turnOn = "Turn on Echo's switch"
    private static let isOn = "Make sure Echo's switch is on"

    /// Accessibility, as the guide opens on it from Setup with both permissions needed.
    static let guideAccessibility = GuideState(
      label: "1 of 2",
      title: "Turn on Accessibility",
      line: "So your other devices can click and type here.",
      steps: [
        step("drag", 1, "Drag this into the list", orPlus, .current),
        step("switch", 2, isOn, password, .later),
      ],
      listed: "Echo is already in the list?",
      status: .waiting("Waiting for you…"),
      close: "Close",
      showsGhost: true
    )

    /// Accessibility once System Settings took the drop.
    static let guideAccessibilityDropped = variant(guideAccessibility) { state in
      state.steps = [
        step("drag", 1, "Drag this into the list", orPlus, .done),
        step("switch", 2, isOn, password, .current),
      ]
      state.showsGhost = false
    }

    /// Screen Recording once the drop landed: the switch and Quit & Reopen lit together, with Reopen for Later.
    static let guideScreenRecording = GuideState(
      label: "2 of 2",
      title: "Turn on Screen & System Audio Recording",
      line: "So your other devices can see this screen.",
      steps: [
        step("drag", 1, "Drag this into the top list", orPlus, .done),
        step("switch", 2, turnOn, password, .current),
        step("quitReopen", 3, "Click Quit & Reopen", quitReopenDetail, .current),
      ],
      status: .waiting("Waiting for you…"),
      reopen: "Reopen",
      close: "Close",
      showsGhost: false
    )

    /// Accessibility turned on: every step ticked.
    static let guideOn = variant(guideAccessibility) { state in
      state.steps = [
        step("drag", 1, "Drag this into the list", orPlus, .done),
        step("switch", 2, isOn, password, .done),
      ]
      state.status = .on("Accessibility is on.")
      state.showsGhost = false
    }

    /// Screen Recording on after reopening, with nothing left.
    static let guideAllSet = variant(guideScreenRecording) { state in
      state.steps = [
        step("drag", 1, "Drag this into the top list", orPlus, .done),
        step("switch", 2, turnOn, password, .done),
        step("quitReopen", 3, "Click Quit & Reopen", quitReopenDetail, .done),
      ]
      state.status = .on("All set.")
      state.reopen = nil
    }

    /// Accessibility still off after macOS's notice: an old entry.
    static let guideStale = GuideState(
      label: "1 of 2",
      title: "Echo is listed, but still off",
      line: "An older copy of Echo may have left it there.",
      steps: [
        step("remove", 1, "Select Echo in the list and click −", nil, .current),
        step("drag", 2, "Drag this in again", orPlus, .later),
      ],
      status: .waiting("Waiting for you…"),
      close: "Close",
      showsGhost: true
    )

    /// Screen Recording still off after reopening, the drop having landed.
    static let guideStaleScreenRecording = variant(guideStale) { state in
      state.label = nil
      state.steps.append(step("quitReopen", 3, "Click Quit & Reopen", quitReopenDetail, .later))
      state.reopen = "Reopen"
    }

    /// Echo run from outside Applications.
    static let guideMoveFirst = GuideState(
      label: nil,
      title: "Quit Echo and move it to Applications",
      line: "Then open it from there.",
      steps: [],
      status: .waiting("Waiting for you…"),
      close: "Close",
      showInFinder: "Show in Finder",
      showsGhost: false
    )

    /// Echo reopening from the card.
    static let guideReopening = variant(guideScreenRecording) { state in
      state.status = .reopening("Reopening…")
      state.reopen = nil
    }

    /// Every guide state, by name.
    static let everyGuide: [(name: String, state: GuideState)] = [
      ("Accessibility", guideAccessibility),
      ("Accessibility, dropped", guideAccessibilityDropped),
      ("Screen Recording, dropped", guideScreenRecording),
      ("On", guideOn),
      ("All set", guideAllSet),
      ("An old entry", guideStale),
      ("An old entry, Screen Recording", guideStaleScreenRecording),
      ("Move first", guideMoveFirst),
      ("Reopening", guideReopening),
    ]
  }
#endif
