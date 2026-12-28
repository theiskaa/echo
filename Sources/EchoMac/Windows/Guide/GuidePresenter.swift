import EchoUI
import Foundation

/// The permission guide's state: which permission, where it sits among those this place needs and what it is for, what
/// to do as a checklist with the step to do now lit, and where it stands.
enum GuidePresenter {
  // The step that holds Echo's icon, by one name whatever its words, so a drag of the icon goes on as the steps change.
  private static let dragStep = "drag"

  /// The guide.
  ///
  /// - Parameters:
  ///   - progress: How far the person is with the permission guided.
  ///   - needed: The permissions this place needs, which the label counts.
  ///   - states: Where each permission stands.
  ///   - sharing: Whether this Mac is shared, which decides what the permission is for.
  ///   - macOS: This Mac's macOS, which names the permissions.
  ///   - translocated: Whether Echo runs from where macOS moves a downloaded app, so it must be moved first.
  ///   - reopening: Whether Echo is about to open again, reopening or closed for an update.
  /// - Returns: What the card draws.
  static func state(
    progress: GuideProgress,
    needed: Set<Permission>,
    states: [Permission: Bool],
    sharing: Bool,
    macOS: OperatingSystemVersion,
    translocated: Bool,
    reopening: Bool
  ) -> GuideState {
    let permission = progress.permission
    let name = permission.title(on: macOS)
    let last = GuideProgress.next(after: permission, needed: needed, states: states) == nil
    let status: GuideState.Status =
      if reopening {
        .reopening(SettingsWords.reopening)
      } else if progress.done {
        .on(last ? GuideWords.allSet : GuideWords.isOn(name))
      } else {
        .waiting(GuideWords.waiting)
      }
    guard !translocated else {
      return GuideState(
        label: nil,
        title: GuideWords.moveFirst,
        line: GuideWords.thenOpen,
        steps: [],
        status: status,
        close: GuideWords.close,
        showInFinder: SettingsWords.showInFinder,
        showsGhost: false
      )
    }
    let reopens = permission == .screenRecording
    let waiting = !progress.done && !reopening
    // Counted after the others already on, so the count goes up whichever the person turns on first.
    let count = needed.count { $0 != permission && states[$0] == true } + 1
    return GuideState(
      label: needed.count > 1 && needed.contains(permission) ? GuideWords.label(count, needed.count) : nil,
      title: progress.stale ? GuideWords.staleTitle : GuideWords.turnOn(name),
      line: progress.stale ? GuideWords.staleLine : permission.reason(sharing: sharing),
      steps: steps(progress),
      listed: asksListed(progress) ? GuideWords.listed : nil,
      status: status,
      reopen: reopens && (progress.dropped || progress.stale) && waiting ? SettingsWords.reopen : nil,
      close: GuideWords.close,
      showsGhost: waiting && !progress.dropped
    )
  }

  // Whether to ask if Echo is listed already: not on the steps for that, nor, for Screen Recording, from the drop on,
  // as Echo is listed as it should be then and has only to reopen.
  private static func asksListed(_ progress: GuideProgress) -> Bool {
    let isIn = progress.permission == .screenRecording && (progress.dropped || progress.done)
    return !progress.stale && !isIn
  }

  // The checklist: drag, the switch, and for Screen Recording Quit & Reopen; for an old entry, remove it and drag
  // Echo in again. The drag step is lit until a drag lands; then Screen Recording lights the rest together, as Echo
  // can't see its switch and macOS's sheet comes as it turns on, and Accessibility lights the next one.
  private static func steps(_ progress: GuideProgress) -> [GuideStep] {
    let reopens = progress.permission == .screenRecording
    let drag = reopens ? GuideWords.stepDragTop : GuideWords.stepDrag
    let turnOn = reopens ? GuideWords.stepSwitch : GuideWords.stepSwitchAccessibility
    let spokenDrag = reopens ? GuideWords.dragHelpTop : GuideWords.dragHelp
    let first: [(id: String, text: String, more: String?)] =
      progress.stale
      ? [("remove", GuideWords.stepRemove, nil), (dragStep, GuideWords.stepAddAgain, GuideWords.orPlus)]
      : [(dragStep, drag, GuideWords.orPlus), ("switch", turnOn, GuideWords.password)]
    let all = reopens ? first + [("quitReopen", GuideWords.stepQuitReopen, GuideWords.quitReopenDetail)] : first
    return all.enumerated()
      .map { index, step in
        let state = stepState(index, progress)
        let drags = step.id == dragStep
        let spoken = [drags ? spokenDrag : step.text, step.more].compactMap { $0 }
          .joined(separator: ", ")
        return GuideStep(
          id: step.id,
          number: index + 1,
          text: step.text,
          detail: drags ? nil : step.more,
          iconCaption: drags ? step.more : nil,
          state: state,
          accessibilityLabel: GuideWords.step(index + 1, word(state), spoken)
        )
      }
  }

  private static func stepState(_ index: Int, _ progress: GuideProgress) -> GuideStep.State {
    if progress.done {
      return .done
    }
    guard progress.dropped else {
      return index == 0 ? .current : .later
    }
    if index == 0 {
      return .done
    }
    return progress.permission == .screenRecording || index == 1 ? .current : .later
  }

  private static func word(_ state: GuideStep.State) -> String {
    switch state {
    case .done: GuideWords.stepDone
    case .current: GuideWords.stepNow
    case .later: GuideWords.stepLater
    }
  }
}
