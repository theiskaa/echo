#if os(iOS)
  import EchoUI
  import SwiftUI
  import UIKit

  /// What the window's app and its scene tell each other. It tells the scene what the system shows of it: its title,
  /// in the app switcher and the window's menus, and the least size its window may be made, where windows can be
  /// resized at all. It reads whether the window fills its screen (``SceneFill``), as it is laid out whenever its
  /// window's room changes: as the device turns, the window is made smaller or put beside another app, or the device
  /// folds. And it says the scene's phase in the system's own notifications, before they return, so what must happen
  /// before the system takes the app's snapshot has.
  final class SceneBridgeView: UIView {
    /// The scene's title; nil for the app's name.
    var title: String? {
      didSet {
        if title != oldValue {
          tellTitle()
        }
      }
    }

    private let fills: (Bool) -> Void
    private let phase: (ScenePhase) -> Void
    // What it last said of each, so the same answer is said once.
    private var saidFills: Bool?
    private var saidPhase: ScenePhase?

    /// Creates the view.
    ///
    /// - Parameters:
    ///   - title: The scene's title; nil for the app's name.
    ///   - fills: Receives whether the window fills its screen.
    ///   - phase: Receives the scene's phase.
    init(title: String?, fills: @escaping (Bool) -> Void, phase: @escaping (ScenePhase) -> Void) {
      self.title = title
      self.fills = fills
      self.phase = phase
      super.init(frame: .zero)
      isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      let center = NotificationCenter.default
      center.removeObserver(self)
      setNeedsLayout()
      guard let scene = window?.windowScene else {
        return
      }
      scene.sizeRestrictions?.minimumSize = MainLayout.leastSize
      tellTitle()
      let phases = [
        UIScene.willDeactivateNotification,
        UIScene.didEnterBackgroundNotification,
        UIScene.willEnterForegroundNotification,
        UIScene.didActivateNotification,
      ]
      for name in phases {
        center.addObserver(self, selector: #selector(phaseChanged), name: name, object: scene)
      }
      say(Self.phase(of: scene.activationState))
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      guard let window, let screen = window.windowScene?.screen else {
        return
      }
      let fillsScreen = SceneFill.fills(window: window.bounds.size, screen: screen.bounds.size)
      guard fillsScreen != saidFills else {
        return
      }
      saidFills = fillsScreen
      fills(fillsScreen)
    }

    private func tellTitle() {
      window?.windowScene?.title = title
    }

    // Leaving the foreground and on the way back to it the scene is inactive, as SwiftUI's phases say.
    @objc private func phaseChanged(_ notification: Notification) {
      switch notification.name {
      case UIScene.didEnterBackgroundNotification:
        say(.background)
      case UIScene.didActivateNotification:
        say(.active)
      default:
        say(.inactive)
      }
    }

    private func say(_ next: ScenePhase) {
      guard next != saidPhase else {
        return
      }
      saidPhase = next
      phase(next)
    }

    private static func phase(of state: UIScene.ActivationState) -> ScenePhase {
      switch state {
      case .foregroundActive:
        .active
      case .foregroundInactive:
        .inactive
      default:
        .background
      }
    }
  }
#endif
