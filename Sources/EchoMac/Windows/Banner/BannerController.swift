import AppKit
import EchoFront
import EchoUI

/// The banner at the top right of the screen when another Mac connects, or what it may do changes, with Stop. It fades
/// after a few seconds, as the glyph goes on showing the session and the panel has Stop, so it never sits over the
/// person's work, or over the picture the other Mac sees. When this Mac can't give what was asked (no picture without
/// Screen Recording, no control without Accessibility), it stays, with the permission's next step, until that is
/// fixed or the session stopped. While the Mac connected asks to hear this one it stays too, until the person answers
/// or the session ends; Allow counts only once the question has been up a moment, and goes at once only for the
/// person's own click (``HearPress``). It never takes the keyboard.
final class BannerController {
  private let handler: SettingsHandler
  private let hosting = CardHostingView(rootView: BannerView(state: BannerPresenter.placeholder) { _ in })
  private let window: CardWindow
  private let fade: CardFade
  private var shown: BannerState?
  private let hold: Hold
  private let now: () -> Date
  // Whether the banner follows the permissions, which it does while it offers a fix.
  private var watching = false
  // What the answer to the Mac asking to hear this one does, by the rule Sound in Settings follows too.
  private let hear: HearPress
  // When the question to hear this Mac came up on screen, for whether a press on Allow counts.
  private var askedAt: Date?

  /// Creates the banner, hidden until a Mac connects.
  ///
  /// - Parameters:
  ///   - handler: Where the session is and what the fix's step does, as the permission rows do it.
  ///   - hold: Waits out the time the banner holds before it fades.
  ///   - now: The time now, for a session whose start wasn't noted.
  init(handler: SettingsHandler, hold: Hold = Hold(), now: @escaping () -> Date = { .now }) {
    self.handler = handler
    self.hold = hold
    self.now = now
    hear = HearPress(echo: handler.echo)
    hosting.sizingOptions = [.intrinsicContentSize]
    window = CardWindow(content: hosting.pinnedToTop(), onEverySpace: true, keyboard: .never)
    window.level = .floating
    fade = CardFade(window)
    hosting.resized = { [weak self] in
      self?.fit($0)
    }
    follow { [echo = handler.echo, permissions = handler.permissions, preferences = handler.preferences, now] in
      BannerPresenter.banner(
        echo.host,
        since: echo.personSince ?? now(),
        permissions: permissions.states,
        asked: preferences.asked,
        reopening: echo.reopening,
        looks: echo.looks
      )
    } apply: { [weak self] state in
      self?.show(state)
    }
  }

  private func show(_ state: BannerState?) {
    watch(state?.fix != nil)
    if state?.ask?.id != shown?.ask?.id {
      // Another question, or none: a confirmation of the last one goes, and this one counts from when it shows.
      askedAt = nil
      hear.stop()
    }
    guard let state else {
      shown = nil
      hold.stop()
      fade.hide()
      return
    }
    // Shown again only for a new session or a change in it, not for every update of the same one.
    guard state != shown else {
      return
    }
    shown = state
    guard draw(state) else {
      return
    }
    if state.ask != nil, askedAt == nil {
      askedAt = now()
    }
    fade.show()
    hold.stop()
    guard state.fix == nil, state.ask == nil else {
      return
    }
    // Held until the session ends or changes, and no longer.
    hold.start(for: Motion.bannerHold) { [weak self] in
      self?.fade.hide()
    }
  }

  // The banner drawn. One already up keeps its place and follows its content's size; one coming in takes its place
  // at the top right of the screen at once. False without a screen to put it on.
  private func draw(_ state: BannerState) -> Bool {
    hosting.rootView = BannerView(state: state) { [weak self] in self?.handle($0) }
    guard !window.isVisible else {
      return true
    }
    guard let screen = NSScreen.main else {
      return false
    }
    let size = hosting.fittingSize
    let visible = screen.visibleFrame
    window.setCard(
      NSRect(
        x: visible.maxX - ApprovalLayout.bannerInset - size.width,
        y: visible.maxY - ApprovalLayout.bannerInset - size.height,
        width: size.width,
        height: size.height
      ),
      display: true
    )
    return true
  }

  // A fix row coming, going or changing its step resizes the banner in step with it, its top right corner kept.
  private func fit(_ size: NSSize) {
    guard window.isVisible else {
      return
    }
    window.fitCard(size, keepingRight: true, over: Motion.crossFade)
  }

  private func handle(_ event: BannerEvent) {
    switch event {
    case .stop:
      handler.echo.send(.endSession)
    case .fix(let step):
      // The guide counts and comes back to what Settings shows: the banner has no list of its own.
      handler.handle(step, from: .settings)
    case .hear(let allows, let ask):
      // Read first, while AppKit is still handling the click that ran the action, if one did.
      let origin = PressOrigin.now(in: window)
      let echo = handler.echo
      // Counted from when the banner showed the question, its own clock.
      let upFor = AllowRule.elapsed(since: askedAt, now: now())
      // Only the question on screen now is answered, and Allow only once it has been up a moment.
      guard shown?.ask?.id == ask, echo.host.askingToHear == ask, let key = echo.host.viewerKey,
        let own = echo.host.viewer, !allows || AllowRule.settled(upFor)
      else {
        return
      }
      let name = echo.looks.look(ofKey: key)
        .shownName(own: own)
      hear.answer(key, name: name, allows: allows, from: origin) {
        echo.host.askingToHear == ask && echo.host.viewerKey == key
      }
    }
  }

  // A fix follows the permission as the person turns it on, with nothing polled.
  private func watch(_ on: Bool) {
    guard on != watching else {
      return
    }
    watching = on
    if on {
      handler.permissions.begin()
    } else {
      handler.permissions.end()
    }
  }
}
