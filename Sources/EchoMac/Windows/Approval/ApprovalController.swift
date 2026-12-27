import AppKit
import EchoFront
import EchoLink
import EchoUI
import SwiftUI

/// The prompt near the top of the screen while an unknown Mac asks. It never takes the keyboard from the person's
/// work: once the person clicks the card, Esc doesn't allow, and Return does nothing, so one meant for something else
/// never lets a Mac in. It counts down the time left, and when nobody answered in time it says so for a moment, taking
/// no clicks.
final class ApprovalController {
  // The countdown shows whole seconds.
  private static let tick = Duration.seconds(1)

  private let echo: EchoController
  private let hosting = CardHostingView(rootView: ApprovalView(state: ApprovalPresenter.placeholder) { _ in })
  private let window: CardWindow
  private let fade: CardFade
  private var ticking: Task<Void, Never>?
  // What a press on Allow does, by the rule the sheet that pairs an iPhone or iPad follows too.
  private let press: AllowPress
  // The request the prompt shows, for what it says once that goes unanswered.
  private var prompted: PairingRequest?
  // The time the prompt holds once its request ran out, saying so.
  private let ranOut: Hold
  private let pause: (Duration) async throws -> Void
  private let now: () -> Date

  /// Creates the prompt, hidden until an unknown Mac asks.
  ///
  /// - Parameters:
  ///   - echo: The app's state.
  ///   - pause: Waits for a while, or throws once cancelled; the real clock unless given.
  ///   - now: The time now, against which the time left to answer is counted from the request's receipt.
  init(
    echo: EchoController,
    pause: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
    now: @escaping () -> Date = { .now }
  ) {
    self.echo = echo
    self.pause = pause
    self.now = now
    ranOut = Hold(pause: pause)
    press = AllowPress(echo: echo)
    hosting.sizingOptions = [.intrinsicContentSize]
    window = CardWindow(content: hosting.pinnedToTop(), onEverySpace: true, keyboard: .afterClick)
    window.level = .floating
    fade = CardFade(window)
    // A prompt up takes a new size at once, as for a longer name: what it shows changes without motion.
    hosting.resized = { [weak self] in
      self?.placeShown($0)
    }
    follow { [echo] in
      (echo.host.request, echo.prompt, echo.requestSince)
    } apply: { [weak self] request, choice, since in
      self?.show(request, choice: choice, since: since)
    }
  }

  private func show(_ request: PairingRequest?, choice: PromptChoice, since: Date?) {
    guard let request = AllowRule.prompted(request) else {
      went()
      return
    }
    ranOut.stop()
    window.ignoresMouseEvents = false
    prompted = request
    // Counted from when this Mac received the request, which is how long the Mac asking waits.
    let left = AllowRule.left(after: AllowRule.elapsed(since: since, now: now()))
    let state = ApprovalPresenter.prompt(request, choice: choice, left: left)
    hosting.rootView = ApprovalView(state: state) { [weak self] in self?.handle($0, request) }
    window.setAccessibilityTitle(state.title)
    // Each request is seen before it can be allowed, also one that replaced another on the same prompt, and never
    // inherits the keyboard from the last: Esc answers only a request the person clicked.
    let isNew = press.shows(request)
    if isNew, window.isKeyWindow {
      fade.drop()
    }
    // A prompt already counting down is only redrawn, and placed again once its size changed; one taken off for a new
    // request is placed for it, as it hears of no size while it is off, and comes back without the keyboard.
    if ticking == nil || !window.isVisible {
      place(hosting.fittingSize)
    }
    fade.show()
    if isNew {
      AccessibilityNotification.Announcement("\(state.title) \(state.message)")
        .post()
    }
    guard ticking == nil else {
      return
    }
    // Unstructured: the countdown redraws once a second while the prompt is up.
    ticking = Task { [weak self, pause] in
      while (try? await pause(Self.tick)) != nil {
        guard let self else {
          return
        }
        self.show(self.echo.host.request, choice: self.echo.prompt, since: self.echo.requestSince)
      }
    }
  }

  // The request went: the prompt says so for a moment when it ran out unanswered, else goes at once.
  private func went() {
    ticking?.cancel()
    ticking = nil
    press.stop()
    // Already saying it ran out: that holds its time.
    guard !ranOut.isHolding else {
      return
    }
    defer { prompted = nil }
    guard let request = prompted, AllowRule.ranOut(upFor: press.upFor, answered: press.answered) else {
      // A prompt the person clicked goes at once, so a request that comes during a fade can't find it holding the
      // keyboard.
      if window.isKeyWindow {
        fade.drop()
      } else {
        fade.hide()
      }
      return
    }
    showRanOut(request)
  }

  // Held without the keyboard, and letting clicks through to what is under it, until its time is up or a new request
  // replaces it.
  private func showRanOut(_ request: PairingRequest) {
    if window.isKeyWindow {
      fade.drop()
    }
    let state = ApprovalPresenter.ranOut(request)
    window.ignoresMouseEvents = true
    // The prompt dips out and the smaller card comes in its place, rather than snapping to it.
    fade.swap { [weak self] in
      guard let self else {
        return
      }
      self.hosting.rootView = ApprovalView(state: state) { _ in }
      self.window.setAccessibilityTitle(state.title)
      self.place(self.hosting.fittingSize)
    }
    AccessibilityNotification.Announcement(state.title)
      .post()
    // Held until a new request takes its place, and no longer.
    ranOut.start(for: Motion.promptRanOut) { [weak self] in
      self?.fade.hide()
    }
  }

  private func placeShown(_ size: NSSize) {
    guard window.isVisible else {
      return
    }
    place(size, on: window.screen)
  }

  // On the display with the keyboard as it comes up, and from then on the one it is on, wherever the keyboard goes.
  private func place(_ size: NSSize, on shown: NSScreen? = nil) {
    guard let screen = shown ?? NSScreen.main else {
      return
    }
    let frame = screen.frame
    window.setCard(
      NSRect(
        x: frame.midX - size.width / 2,
        y: frame.maxY - ApprovalLayout.top - size.height,
        width: size.width,
        height: size.height
      ),
      display: true
    )
  }

  private func handle(_ event: ApprovalEvent, _ request: PairingRequest) {
    // Read first, while AppKit is still handling the click or key that ran the action, if one did.
    let origin = PressOrigin.now(in: window)
    switch event {
    case .letControl(let on):
      press.choiceChanged(by: origin)
      echo.send(.letControl(on))
    case .remember(let on):
      press.choiceChanged(by: origin)
      echo.send(.remember(on))
    case .letHear(let on):
      press.choiceChanged(by: origin)
      echo.send(.promptHear(on))
    case .letUnlock(let on):
      press.choiceChanged(by: origin)
      echo.send(.promptUnlock(on))
    case .allow:
      press.allow(request, from: origin)
    case .deny:
      press.deny(request)
    }
  }
}
