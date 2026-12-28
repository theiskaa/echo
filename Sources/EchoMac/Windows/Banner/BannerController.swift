import AppKit
import EchoFront
import EchoHost
import EchoUI
import SwiftUI

/// The banner at the top right of the screen when another Mac connects, or what it may do changes, with Stop, and again
/// once the person is back at this Mac, if they may have missed it (``BannerShowing``). It fades after a few seconds,
/// as the glyph goes on showing the session and the panel has Stop, so it never sits over the person's work, or over
/// the picture the other Mac sees. When this Mac can't give what was asked (no picture without Screen Recording, no
/// control without Accessibility), it stays, with the permission's next step, until that is fixed or the session
/// stopped. While the Mac connected asks to hear this one it stays too, until the person answers or the session ends;
/// Allow counts only once the question has been up a moment, and goes at once only for the person's own click
/// (``LeavePress``). It never takes the keyboard.
final class BannerController {
  private let handler: SettingsHandler
  private let hosting = CardHostingView(rootView: BannerView(state: BannerPresenter.placeholder) { _ in })
  private let window: CardWindow
  private let card: CardOnScreen
  private var showing = BannerShowing()
  private let hold: Hold
  // Whether the banner follows the permissions, which it does while it offers a fix.
  private var watching = false
  // What the answer to the Mac asking to hear this one does, by the rule Sound in Settings follows too.
  private let hear: LeavePress
  // When the question to hear this Mac came up on screen, for whether a press on Allow counts.
  private var askedAt: Date?
  private let now: () -> Date

  /// Creates the banner, hidden until a Mac connects.
  ///
  /// - Parameters:
  ///   - handler: Where the session is and what the fix's step does, as the permission rows do it.
  ///   - onScreen: The banner's way on and off the screen; its window's own unless given.
  ///   - clock: What the time before the banner fades is counted on.
  ///   - now: The time now, against which the time a question has been up is counted.
  ///   - confirm: Asks macOS to confirm the owner, as ``LeavePress`` does; macOS's own dialog unless given.
  init(
    handler: SettingsHandler,
    onScreen: @MainActor (CardWindow) -> CardOnScreen = CardOnScreen.live,
    clock: any Clock<Duration> = ContinuousClock(),
    now: @escaping () -> Date = { .now },
    confirm: @escaping (String) async -> Bool = { await OwnerCheck.confirm($0) }
  ) {
    self.handler = handler
    self.now = now
    hold = Hold(on: clock)
    hear = LeavePress(.hear, echo: handler.echo, confirm: confirm)
    hosting.sizingOptions = [.intrinsicContentSize]
    window = CardWindow(content: hosting.pinnedToTop(), onEverySpace: true, keyboard: .never)
    window.level = .floating
    card = onScreen(window)
    hosting.resized = { [weak self] in
      self?.fit($0)
    }
    let stands = { @MainActor [handler, echo = handler.echo, now] in
      let state = BannerPresenter.banner(
        echo.host,
        on: handler.configuration.macOS,
        since: echo.personSince ?? now(),
        permissions: handler.permissions.states,
        asked: handler.preferences.asked,
        reopening: echo.isClosed,
        looks: echo.looks
      )
      return (state, echo.host.lock)
    }
    follow(stands) { [weak self] state, lock in
      self?.show(state, lock: lock)
    }
    // A screen coming changes nothing the banner says, so one that had none to go on is tried again here.
    NotificationCenter.default.addObserver(
      forName: NSApplication.didChangeScreenParametersNotification,
      object: nil,
      queue: .main
    ) { [weak self] _ in
      MainActor.assumeIsolated {
        let (state, lock) = stands()
        self?.show(state, lock: lock)
      }
    }
  }

  private func show(_ state: BannerState?, lock: ScreenLock) {
    watch(state?.fix != nil)
    let shown = showing.shown
    let comesUp = showing.comesUp(state, lock: lock)
    if state?.ask?.id != shown?.ask?.id {
      // Another question, or none: a confirmation of the last one goes, and this one counts from when it shows.
      askedAt = nil
      hear.stop()
    }
    guard let state else {
      hold.stop()
      card.hide()
      return
    }
    guard comesUp else {
      return
    }
    guard draw(state) else {
      showing.hadNoScreen()
      return
    }
    if state.ask != nil, askedAt == nil {
      askedAt = now()
    }
    card.show()
    if let said = showing.said {
      AccessibilityNotification.Announcement(said)
        .post()
    }
    hold.stop()
    guard state.fix == nil, state.ask == nil else {
      return
    }
    // Held until the session ends or changes, and no longer.
    hold.start(for: Motion.bannerHold) { [weak self] in
      self?.card.hide()
    }
  }

  // The banner drawn. One already up keeps its place and follows its content's size; one coming in takes its place
  // at the top right of the screen at once. False without a screen to put it on.
  private func draw(_ state: BannerState) -> Bool {
    hosting.rootView = BannerView(state: state) { [weak self] in self?.handle($0) }
    window.setAccessibilityTitle(state.title)
    guard !card.isUp() else {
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
    guard card.isUp() else {
      return
    }
    window.fitCard(size, keepingRight: true, over: Motion.crossFade)
  }

  /// The person pressed something on the banner.
  ///
  /// - Parameter event: What they pressed.
  func handle(_ event: BannerEvent) {
    switch event {
    case .stop:
      handler.echo.send(.endSession)
    case .fix(let step):
      handler.handle(step, from: .banner(introducing: handler.preferences.isIntroducing))
    case .hear(let allows, let ask):
      // Read first, while AppKit is still handling the click that ran the action, if one did.
      let origin = PressOrigin.now(in: window)
      let echo = handler.echo
      // Counted from when the banner showed the question, its own clock.
      let upFor = AllowRule.elapsed(since: askedAt, now: now())
      // Only the question on screen now is answered, and Allow only once it has been up a moment.
      guard showing.shown?.ask?.id == ask, echo.host.askingToHear == ask, let key = echo.host.viewerKey,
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
