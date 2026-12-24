import EchoFront
import EchoLink
import EchoUI

/// The introduction, over the window while a new person is on one of its pages (``MobileIntroductionPresenter``). On
/// its last page Echo looks for the Macs again and again until one is found, as ``IntroductionLook`` says, and only
/// while that page is what is in front: a sheet over it, or the splash, holds the next look, and Back stops one under
/// way. Not Now, or a Mac that let this device in, ends it, and Echo looks as it does every day from then on. A visit
/// left once its Mac let this device in ends it as it goes, so no page comes back for a moment.
extension MobileController {
  /// Whether a page of it shows, or may as soon as the paired Macs are read, so nothing else opens over the window
  /// but its own sheets.
  var introducing: Bool {
    !preferences.introduction.isOver && !visitEndsIntroduction
  }

  /// What the page goes by; nil while none shows, as until the paired Macs are read, or a kept page would show for a
  /// moment over a visit coming back.
  ///
  /// - Parameters:
  ///   - listed: The Macs listed, as the draw read them.
  ///   - looks: The names and icons shown.
  /// - Returns: The facts.
  func introductionFacts(listed: [ListedMac], looks: MacLooks) -> MobileIntroductionFacts? {
    guard introducing, pairedRead, stage != nil, let step = preferences.introduction.step else {
      return nil
    }
    return MobileIntroductionFacts(
      step: step,
      here: kind.here,
      macs: listed,
      looks: looks,
      last: search.lastLook?.browse,
      looking: search.isLooking,
      visit: visit?.shown
    )
  }

  /// Does what the person did on a page. Once Not Now ended it, Echo looks as it does every day, and the home is in
  /// front with nothing chosen, as a Mac asked for that never let this device in had turned the window to its page.
  ///
  /// - Parameter event: What they did.
  func answer(_ event: IntroductionEvent) {
    guard preferences.introduction.step != nil else {
      return
    }
    switch event {
    case .next:
      preferences.introduction.next()
      lookedHere = false
    case .back:
      preferences.introduction.back()
      search.stop()
    case .skip:
      preferences.introduction.skip()
    case .otherWays:
      send(.scan(.otherWays))
    case .openSystemSettings:
      openSettings()
    case .resume, .share, .settings:
      // The Mac's alone.
      break
    }
    if preferences.introduction.isOver, visit?.shown == nil {
      goHome()
      lookForMacs(asked: false)
    }
  }

  /// Echo is in front again: on the last page a look still under way stops, as one begun before the system's Local
  /// Network question was answered never learns the answer, and the page looks afresh. The sheet for adding a Mac holds
  /// the page's own looks back and shows what they find itself, so one goes at once with it up and no visit.
  func returnToIntroduction() {
    guard onLastPage else {
      return
    }
    search.stop()
    lookedHere = scan.isUp && visit?.shown == nil
    if lookedHere {
      lookForMacs(asked: true)
    }
  }

  /// Nothing is left of the introduction, as this device has a Mac to open.
  func finishIntroduction() {
    if preferences.introduction.step != nil {
      preferences.introduction.finish()
    }
  }

  /// Follows the visit that ends it, and when to look next on its last page.
  ///
  /// - Returns: What stops them.
  func followIntroduction() -> [Following] {
    let ending = follow { [weak self] in
      self?.visitEndsIntroduction ?? false
    } apply: { [weak self] ends in
      if ends {
        self?.finishIntroduction()
      }
    }
    let nextLook = follow { [weak self] in
      self?.nextLook
    } apply: { [weak self] in
      self?.wait(toLook: $0)
    }
    return [ending, nextLook]
  }

  // Whether the visit ends it: by its picture, or, once its Mac let this device in, by ending or being left before.
  private var visitEndsIntroduction: Bool {
    guard let shown = visit?.shown else {
      return letIn
    }
    return shown.endsIntroduction || (letIn && shown.ended)
  }

  private var onLastPage: Bool {
    introducing && pairedRead && stage != nil && preferences.introduction.mayLook
  }

  // The wait before the next look on the last page; nil for none. A visit nothing answered while Local Network is off
  // holds none back: a look is what finds it on again.
  private var nextLook: Duration? {
    let unpaired = search.directory.listed.filter { $0.pairedKey == nil }
    return IntroductionLook(
      onLastPage: onLastPage,
      inFront: isActive,
      isCovered: isUnderSplash || settings.isOpen || gesturesOpen || scan.isUp,
      visiting: visit?.shown.map { !($0.unanswered && search.localNetworkOff) } ?? false,
      looking: search.isLooking,
      mayBeHeld: search.lastLook == nil && search.directory.onNetwork.isEmpty,
      found: !unpaired.isEmpty && unpaired.allSatisfy { $0.sharing == true },
      lookedHere: lookedHere,
      last: search.lastLook?.browse
    )
    .wait
  }

  // Waits, then looks, or stops the look held all that while. An answer that stays the same goes on with the wait it
  // began.
  private func wait(toLook wait: Duration?) {
    guard wait != lookWait?.length else {
      return
    }
    lookWait?.task.cancel()
    lookWait = wait.map { length in
      // Unstructured: one wait before a look, cancelled as the rule's answer changes and as the window goes.
      let task = Task { [weak self, clock] in
        guard (try? await clock.sleep(for: length)) != nil, !Task.isCancelled, let self else {
          return
        }
        lookWait = nil
        guard !search.isLooking else {
          // The next waits its moment, as one begun before this one is gone would count as the launch's first too.
          search.stop()
          lookedHere = false
          return
        }
        lookedHere = true
        lookForMacs(asked: true)
      }
      return (length, task)
    }
  }
}
