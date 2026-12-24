#if os(iOS)
  import EchoUI
  import SwiftUI
  import UIKit

  /// What the window's app and its scene tell each other. It tells the scene what the system shows of it: its title, in
  /// the app switcher and the window's menus, and the least size its window may be made, where windows can be resized
  /// at all. It reads whether the window fills its screen, as it is laid out whenever its window's room changes: as the
  /// device turns, the window is made smaller or put beside another app, or the device folds. It says the scene's phase
  /// in the system's own notifications, before they return, so what must happen before the system takes the app's
  /// snapshot has. And it says how far up the window's foot Echo's own keyboard reaches (``KeyboardRoom``), from the
  /// keyboard's own notifications, which iPadOS sends every app in sight of a keyboard: another app's leaves it at
  /// zero; and where Echo's own floats over the window, as it moves. From the same, it says whether Echo's own keyboard
  /// tells of a hardware keyboard (``KeyboardShown``).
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
    private let keyboard: (CGFloat, Double, Animation?) -> Void
    private let hardwareKeyboard: (Bool) -> Void
    private let floating: (CGRect?) -> Void
    // What it last said of each, so the same answer is said once.
    private var saidFills: Bool?
    private var saidPhase: ScenePhase?
    private var saidKeyboard: CGFloat = .zero
    private var saidFloating: CGRect?
    // The keyboard as it last ended, on the screen, and whether it was Echo's, so the room is worked out again as the
    // window's room changes.
    private var lastKeyboard: (frame: CGRect, isLocal: Bool)?

    /// Creates the view.
    ///
    /// - Parameters:
    ///   - title: The scene's title; nil for the app's name.
    ///   - fills: Receives whether the window fills its screen.
    ///   - phase: Receives the scene's phase.
    ///   - keyboard: Receives how far up the window's foot Echo's own keyboard reaches, how long it takes to get there,
    ///     in seconds, and the animation it gets there on, from the keyboard's own duration and curve; nil for at once.
    ///   - hardwareKeyboard: Receives whether a hardware keyboard is attached, as Echo's own keyboard tells.
    ///   - floating: Receives where Echo's own keyboard floats over the window, in its coordinates; nil while it is
    ///     docked or down.
    init(
      title: String?,
      fills: @escaping (Bool) -> Void,
      phase: @escaping (ScenePhase) -> Void,
      keyboard: @escaping (CGFloat, Double, Animation?) -> Void,
      hardwareKeyboard: @escaping (Bool) -> Void,
      floating: @escaping (CGRect?) -> Void
    ) {
      self.title = title
      self.fills = fills
      self.phase = phase
      self.keyboard = keyboard
      self.hardwareKeyboard = hardwareKeyboard
      self.floating = floating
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
      for name in [UIResponder.keyboardWillChangeFrameNotification, UIResponder.keyboardWillHideNotification] {
        center.addObserver(self, selector: #selector(keyboardChanged), name: name, object: nil)
      }
      say(Self.phase(of: scene.activationState))
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      guard let window, let screen = window.windowScene?.screen else {
        return
      }
      tellKeyboard(on: nil)
      // A window fills its screen when it is as large as the screen: in full screen, on any device and however it is
      // turned, and never while it stands among others or beside another app.
      let fillsScreen = window.bounds.size == screen.bounds.size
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

    // The keyboard is coming up, moving or going down, Echo's own or another app's.
    @objc private func keyboardChanged(_ notification: Notification) {
      // A keyboard on another screen, as an external display's, covers none of this window.
      if let screen = notification.object as? UIScreen, screen !== window?.windowScene?.screen {
        return
      }
      let info = notification.userInfo
      let frame = (info?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue ?? .zero
      let isLocal = info?[UIResponder.keyboardIsLocalUserInfoKey] as? Bool ?? true
      let hiding = notification.name == UIResponder.keyboardWillHideNotification
      lastKeyboard = hiding ? nil : (frame, isLocal)
      if !hiding, let screen = window?.windowScene?.screen,
        let attached = KeyboardShown.hardwareKeyboard(keyboard: frame, isLocal: isLocal, screen: screen.bounds)
      {
        hardwareKeyboard(attached)
      }
      let duration = info?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? .zero
      let told = info?[UIResponder.keyboardAnimationCurveUserInfoKey] as? Int
      let curve = told ?? UIView.AnimationCurve.easeInOut.rawValue
      tellKeyboard(over: duration, on: Motion.keyboard(duration: duration, curve: curve))
    }

    // How far up the window's foot Echo's own keyboard reaches now, over the time and on the animation it moves on,
    // and where it floats over the window, each said when it changed: a floating keyboard moved keeps its height, so
    // where it stands is said apart.
    private func tellKeyboard(over duration: Double = .zero, on animation: Animation?) {
      var room = CGFloat.zero
      var floats: CGRect?
      if let lastKeyboard, let window, let screen = window.windowScene?.screen {
        let frame = window.convert(lastKeyboard.frame, from: screen.coordinateSpace)
        let bounds = window.convert(screen.bounds, from: screen.coordinateSpace)
        room = KeyboardRoom.height(
          keyboard: frame,
          isLocal: lastKeyboard.isLocal,
          window: window.bounds,
          screen: bounds
        )
        floats = KeyboardRoom.floating(
          keyboard: frame,
          isLocal: lastKeyboard.isLocal,
          window: window.bounds,
          screen: bounds
        )
      }
      if floats != saidFloating {
        saidFloating = floats
        floating(floats)
      }
      guard room != saidKeyboard else {
        return
      }
      // A page that slides away takes the keyboard on it along, so what stands on the keyboard stays till the slide has
      // ended. The room is worked out again then: the keyboard is up again where the slide turned back.
      if room == .zero, let slide = window?.rootViewController?.leavingSlide {
        slide.animate(alongsideTransition: nil) { [weak self] _ in
          self?.setNeedsLayout()
        }
        return
      }
      saidKeyboard = room
      keyboard(room, duration, animation)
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
