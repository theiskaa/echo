import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import Foundation
import Observation
import SwiftUI

#if os(iOS)
  import UIKit
#endif

/// This device's visits: a ``Visit`` on the stage's pane, given this device's key and paired Macs, its name and the
/// person's choices. It only watches, so the visit's clipboard reads and writes nothing and brought files have nowhere
/// to land. As the scene leaves, the picture stops drawing, then the visit pauses, its link closed politely, and is
/// kept for a scene made again soon after; as it comes back, ``ReturnRule`` says whether the visit carries on or ends.
/// While the scene is active the screen stays lit as the visit says.
@Observable
final class StageController {
  // How long the screen stays lit after the last frame came, on a Mac screen that stays still.
  private static let quietAfter = Duration.seconds(300)
  #if os(iOS)
    private static let closing = "Close the visit's link"
  #endif

  /// Every visit in turn.
  let visit: Visit
  /// Where each visit's picture shows.
  let pane: StagePane

  // Whether the scene is active, as the screen stays lit only then.
  private var isActive = false
  @ObservationIgnored private let preferences: MobilePreferences
  // When the visit left, which says on the return whether it carries on.
  @ObservationIgnored private var returning = ReturnRule()
  // Leaves once the scene has stayed inactive a minute; cancelled as it comes back.
  @ObservationIgnored private var inactive: Task<Void, Never>?
  // The scale a visit opened by a scene made again shows once its picture draws: the one it left at.
  @ObservationIgnored private var restoring: (serial: Int, scale: ViewerScale)?
  #if os(iOS)
    // The time iOS gives a pause to close its link.
    @ObservationIgnored private var closingTime = UIBackgroundTaskIdentifier.invalid
  #endif

  /// Creates the controller; nothing is opened until the visit connects.
  ///
  /// - Parameters:
  ///   - device: This device's key and paired Macs.
  ///   - preferences: Its name, when each Mac was last opened from it, and the visit the stage left.
  ///   - rule: When a dropped link is tried again.
  ///   - dial: How each link is reached: Echo's port at the Mac's address, unless a test says otherwise.
  ///   - onChange: Called after a visit moves on or learns which paired Mac it is at, so the paired Macs can be read
  ///     again.
  init(
    device: ThisIPad,
    preferences: MobilePreferences,
    rule: ReconnectRule = ReconnectRule(),
    dial: @escaping ViewerSession.Dial = ViewerSession.dialDirectly,
    onChange: @escaping () -> Void
  ) {
    let pane = StagePane()
    self.pane = pane
    self.preferences = preferences
    let visit = Visit(
      front: VisitFront(
        identity: device.identity,
        store: device.store,
        facts: { [preferences] in
          VisitFacts(
            name: MobileWords.iPad,
            here: .iPad,
            looks: preferences.looks,
            showsStats: false,
            keys: "",
            keysCapped: ""
          )
        },
        opened: { [preferences] in preferences.lastOpened[$0] = .now },
        dial: dial,
        rule: rule,
        awake: .screen(quietAfter: Self.quietAfter),
        clipboard: { .unused },
        arriving: { .refusing },
        surface: .stage(pane),
        present: {},
        download: {},
        changed: { onChange() }
      )
    )
    self.visit = visit
    pane.told = { [weak visit] in visit?.resize($0) }
    // A scale kept for a visit applies once its picture first draws.
    follow { [weak self] in
      self?.visit.shown
    } apply: { [weak self] _ in
      self?.restoreScale()
    }
    #if os(iOS)
      // The screen stays lit only while the scene is active and the visit says so.
      follow { [weak self] in
        self.map { $0.isActive && $0.visit.screenAwake } ?? false
      } apply: {
        UIApplication.shared.isIdleTimerDisabled = $0
      }
    #endif
  }

  /// Opens the Mac at `address` at `scale` once its picture draws, as a scene made again soon after iOS ended Echo
  /// opens the Mac it left.
  ///
  /// - Parameters:
  ///   - address: Its address, as the list of Macs has it.
  ///   - name: The name it gives itself.
  ///   - key: The key it was paired with, if it was.
  ///   - scale: Fit, or 100%.
  func open(_ address: String, called name: String, expecting key: KeyHash?, at scale: ViewerScale) {
    visit.connect(to: address, called: name, expecting: key)
    restoring = visit.shown.map { ($0.serial, scale) }
  }

  /// The scene's phase changed. Inactive, the picture stops drawing, and a minute later the visit leaves as in the
  /// background; in the background it leaves at once. Back active, it carries on or ends, as ``ReturnRule`` says.
  ///
  /// - Parameter phase: The phase it is in now.
  func enter(_ phase: ScenePhase) {
    isActive = phase == .active
    switch phase {
    case .active:
      comeBack()
    case .background:
      leave()
    default:
      stopDrawing()
    }
  }

  // The picture can't be wholly seen, under Control Center or an alert, or on the way to or back from the background:
  // it stops drawing, and a visit under way that hasn't left leaves after a minute of it.
  private func stopDrawing() {
    visit.showPicture(false)
    guard inactive == nil, returning.leftAt == nil, visit.shown?.ended == false else {
      return
    }
    // Unstructured: waits out the minute; cancelled as the scene comes back or goes to the background.
    inactive = Task { [weak self] in
      guard (try? await Task.sleep(for: ReturnRule.inactiveLimit)) != nil else {
        return
      }
      self?.leave()
    }
  }

  // Nothing is told the Mac while away, and a visit under way pauses, kept as left in the preferences.
  private func leave() {
    inactive?.cancel()
    inactive = nil
    visit.showPicture(false)
    pane.hold(.background)
    guard returning.leftAt == nil, let shown = visit.shown, !shown.ended else {
      return
    }
    returning.left(at: .now)
    preferences.left = StageLeft(choiceID: shown.choiceID, scale: pane.scale, at: .now)
    pause()
  }

  // A visit that left carries on or ends; then the picture draws again, and the stage's size is told if it changed.
  private func comeBack() {
    inactive?.cancel()
    inactive = nil
    visit.showPicture(true)
    if let step = returning.back(at: .now) {
      preferences.left = nil
      switch step {
      case .resume:
        visit.resume()
      case .end:
        visit.disconnect()
      }
    }
    pane.release(.background)
  }

  // Pauses the visit within the time iOS gives an app going to the background, ended once its link has closed, or at
  // once if that time runs out first.
  private func pause() {
    #if os(iOS)
      endClosingTime()
      closingTime = UIApplication.shared.beginBackgroundTask(withName: Self.closing) { [weak self] in
        self?.endClosingTime()
      }
      let taken = closingTime
      // Unstructured: the pause lasts as long as the let go and the link's close.
      Task { [weak self, visit] in
        await visit.pause()
        self?.endClosingTime(taken)
      }
    #else
      // Unstructured: the pause lasts as long as the let go and the link's close.
      Task { [visit] in
        await visit.pause()
      }
    #endif
  }

  #if os(iOS)
    // Ends the time taken: the one taken for `taken`'s pause, unless a later pause took its own since, or, with none
    // named, whichever is held.
    private func endClosingTime(_ taken: UIBackgroundTaskIdentifier? = nil) {
      guard closingTime != .invalid, taken == nil || taken == closingTime else {
        return
      }
      UIApplication.shared.endBackgroundTask(closingTime)
      closingTime = .invalid
    }
  #endif

  // The scale kept for the visit shown, once its picture first draws; a visit that is not the one kept for lets it go.
  private func restoreScale() {
    guard let restoring, let shown = visit.shown, shown.onStage else {
      return
    }
    self.restoring = nil
    if shown.serial == restoring.serial {
      visit.show(scale: restoring.scale)
    }
  }
}
