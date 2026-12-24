import EchoUI
import Foundation
import Testing

@testable import EchoMac

@MainActor
struct GuidePresenterTests {
  private let tahoe = OperatingSystemVersion(majorVersion: 26, minorVersion: 2, patchVersion: 0)
  private let both: Set<Permission> = [.accessibility, .screenRecording]

  private func state(
    _ progress: GuideProgress,
    needed: Set<Permission>? = nil,
    states: [Permission: Bool] = [:],
    sharing: Bool = true,
    translocated: Bool = false,
    reopening: Bool = false
  ) -> GuideState {
    GuidePresenter.state(
      progress: progress,
      needed: needed ?? both,
      states: states,
      sharing: sharing,
      macOS: tahoe,
      translocated: translocated,
      reopening: reopening
    )
  }

  private func states(_ state: GuideState) -> [GuideStep.State] {
    state.steps.map(\.state)
  }

  @Test(
    "Accessibility's guide is titled with it, lights the drag step, which alone holds the icon, and asks who is listed"
  )
  func accessibility() {
    let guide = state(GuideProgress(permission: .accessibility))
    #expect(guide.title == GuideWords.turnOn(SettingsWords.accessibility))
    #expect(guide.steps.map(\.text) == [GuideWords.stepDrag, GuideWords.stepSwitchAccessibility])
    #expect(guide.steps.map(\.iconCaption) == [GuideWords.orPlus, nil])
    #expect(guide.steps.map(\.detail) == [nil, GuideWords.password])
    #expect(states(guide) == [.current, .later])
    #expect(guide.listed == GuideWords.listed)
    #expect(guide.status == .waiting(GuideWords.waiting))
    #expect(guide.reopen == nil)
    #expect(guide.showsGhost)
  }

  @Test(
    "the guide says what the permission is for, which for Accessibility is the shortcuts on a Mac that isn't shared"
  )
  func reason() {
    let line = { (permission: Permission, sharing: Bool) in
      self.state(GuideProgress(permission: permission), sharing: sharing).line
    }
    #expect(line(.accessibility, true) == PermissionWords.othersControl)
    #expect(line(.accessibility, false) == PermissionWords.shortcutsGo)
    #expect(line(.screenRecording, false) == PermissionWords.othersSee)
  }

  @Test("after the drop, the switch step is lit and the drag step ticked, still with the icon, and the ghost rests")
  func dropped() {
    let guide = state(GuideProgress(permission: .accessibility, dropped: true))
    #expect(states(guide) == [.done, .current])
    #expect(guide.steps.map(\.iconCaption) == [GuideWords.orPlus, nil])
    #expect(!guide.showsGhost)
  }

  @Test("whether Echo is listed already is asked, for Screen Recording only until its drop, and counts while it waits")
  func listed() {
    let asks = { (progress: GuideProgress) in self.state(progress).listed != nil }
    #expect(asks(GuideProgress(permission: .accessibility)))
    #expect(asks(GuideProgress(permission: .accessibility, dropped: true)))
    #expect(asks(GuideProgress(permission: .screenRecording)))
    #expect(!asks(GuideProgress(permission: .screenRecording, dropped: true)))
    #expect(!asks(GuideProgress(permission: .screenRecording, done: true)))
    #expect(state(GuideProgress(permission: .accessibility)).isWaiting)
    #expect(!state(GuideProgress(permission: .accessibility, done: true)).isWaiting)
    #expect(!state(GuideProgress(permission: .accessibility), reopening: true).isWaiting)
  }

  @Test("Screen Recording's guide points at the top list and ends with Quit & Reopen, with Reopen once Echo landed")
  func screenRecording() {
    let start = state(GuideProgress(permission: .screenRecording))
    #expect(start.title == GuideWords.turnOn(SettingsWords.screenRecording))
    #expect(start.steps.map(\.text) == [GuideWords.stepDragTop, GuideWords.stepSwitch, GuideWords.stepQuitReopen])
    #expect(states(start) == [.current, .later, .later])
    #expect(start.reopen == nil)
    let dropped = state(GuideProgress(permission: .screenRecording, dropped: true))
    #expect(states(dropped) == [.done, .current, .current])
    #expect(dropped.reopen == SettingsWords.reopen)
    let reopening = state(GuideProgress(permission: .screenRecording, dropped: true), reopening: true)
    #expect(reopening.status == .reopening(SettingsWords.reopening))
    #expect(reopening.reopen == nil)
  }

  @Test("the label counts only what this place needs, and one permission alone has none")
  func label() {
    #expect(state(GuideProgress(permission: .accessibility)).label == GuideWords.label(1, 2))
    #expect(state(GuideProgress(permission: .accessibility), needed: [.accessibility]).label == nil)
  }

  @Test("the label's count goes up whichever permission is turned on first")
  func labelCounts() {
    for (first, second) in [(Permission.accessibility, Permission.screenRecording), (.screenRecording, .accessibility)]
    {
      let start = state(GuideProgress(permission: first)).label
      #expect(start == GuideWords.label(1, 2))
      let on = state(GuideProgress(permission: first, done: true), states: [first: true]).label
      #expect(on == start)
      let next = state(GuideProgress(permission: second), states: [first: true]).label
      #expect(next == GuideWords.label(2, 2))
    }
  }

  @Test("a permission turned on says so, and All set once nothing is left")
  func on() {
    let accessibility = state(
      GuideProgress(permission: .accessibility, done: true),
      states: [.accessibility: true, .screenRecording: false]
    )
    #expect(accessibility.status == .on(GuideWords.isOn(SettingsWords.accessibility)))
    #expect(states(accessibility) == [.done, .done])
    #expect(!accessibility.showsGhost)
    let last = state(
      GuideProgress(permission: .screenRecording, done: true),
      states: [.accessibility: true, .screenRecording: true]
    )
    #expect(last.status == .on(GuideWords.allSet))
    #expect(last.reopen == nil)
  }

  @Test("an old entry turns the steps into remove with −, then drag in again, the icon's step still the same one")
  func stale() {
    let accessibility = state(GuideProgress(permission: .accessibility, stale: true))
    #expect(accessibility.title == GuideWords.staleTitle)
    #expect(accessibility.line == GuideWords.staleLine)
    #expect(accessibility.steps.map(\.text) == [GuideWords.stepRemove, GuideWords.stepAddAgain])
    #expect(states(accessibility) == [.current, .later])
    #expect(accessibility.steps.map(\.iconCaption) == [nil, GuideWords.orPlus])
    #expect(accessibility.steps.last?.id == state(GuideProgress(permission: .accessibility)).steps.first?.id)
    #expect(accessibility.listed == nil)
    #expect(accessibility.showsGhost)
    let recording = state(GuideProgress(permission: .screenRecording, stale: true))
    #expect(recording.steps.map(\.text) == [GuideWords.stepRemove, GuideWords.stepAddAgain, GuideWords.stepQuitReopen])
    #expect(recording.reopen == SettingsWords.reopen)
  }

  @Test("Echo outside Applications is asked to move there first, with no steps or ghost")
  func translocated() {
    let guide = state(GuideProgress(permission: .accessibility), translocated: true)
    #expect(guide.title == GuideWords.moveFirst)
    #expect(guide.line == GuideWords.thenOpen)
    #expect(guide.showInFinder == SettingsWords.showInFinder)
    #expect(guide.label == nil)
    #expect(guide.steps.isEmpty)
    #expect(guide.listed == nil)
    #expect(!guide.showsGhost)
  }

  @Test("advice to move Echo to Applications says to quit it first: a copy opened beside a running one gives way to it")
  func quitsBeforeMoving() {
    #expect(GuideWords.moveFirst.hasPrefix("Quit Echo"))
    #expect(SettingsWords.needsApplications.hasPrefix("Quit Echo"))
  }

  @Test("every step reads as one sentence to VoiceOver, with the other way to do it, and the drag step names Echo")
  func spoken() {
    let guide = state(GuideProgress(permission: .accessibility, dropped: true))
    #expect(
      guide.steps.map(\.accessibilityLabel) == [
        GuideWords.step(1, GuideWords.stepDone, GuideWords.dragHelp + ", " + GuideWords.orPlus),
        GuideWords.step(2, GuideWords.stepNow, GuideWords.stepSwitchAccessibility + ", " + GuideWords.password),
      ]
    )
    let recording = state(GuideProgress(permission: .screenRecording)).steps.first
    let top = GuideWords.dragHelpTop + ", " + GuideWords.orPlus
    #expect(recording?.accessibilityLabel == GuideWords.step(1, GuideWords.stepNow, top))
  }
}
