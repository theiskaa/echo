#if os(iOS)
  import UIKit

  /// The stage's window and its scene: who has the keys, and what comes up as they go.
  extension StageView {
    override func didMoveToWindow() {
      super.didMoveToWindow()
      let center = NotificationCenter.default
      // Any window's key changing, and any scene's coming to the front or leaving it, may move the keys to or from
      // the stage (``StageFocus``): each is read again.
      let changes = [
        UIWindow.didBecomeKeyNotification, UIWindow.didResignKeyNotification, UIScene.didActivateNotification,
        UIScene.willDeactivateNotification,
      ]
      for name in changes {
        center.removeObserver(self, name: name, object: nil)
        if window != nil {
          center.addObserver(self, selector: #selector(keyChanged), name: name, object: nil)
        }
      }
      // This app's keyboard going and the scene going each let everything held come up on the Mac; the stage's own
      // window losing the key does as the stage is no longer in front (``StageInput/keyChanged(_:inFront:in:for:)``).
      for name in [UIResponder.keyboardWillHideNotification, UIScene.didDisconnectNotification] {
        center.removeObserver(self, name: name, object: nil)
      }
      if let window {
        center.addObserver(
          self,
          selector: #selector(keyboardWillHide),
          name: UIResponder.keyboardWillHideNotification,
          object: nil
        )
        center.addObserver(
          self,
          selector: #selector(sceneDisconnected),
          name: UIScene.didDisconnectNotification,
          object: window.windowScene
        )
      }
      keyChanged()
      guardSwipeBack()
      keepSwipeBack()
      // A zoom under way stops as the stage leaves its window, so its refreshes never run on without it.
      if window == nil {
        stopZoom()
      }
      setNeedsLayout()
    }

    // A keyboard is going: this app's own, not another app's beside it, and while this stage's window is the key one,
    // whose text input it belongs to.
    @objc private func keyboardWillHide(_ notification: Notification) {
      guard notification.userInfo?[UIResponder.keyboardIsLocalUserInfoKey] as? Bool ?? true,
        window?.isKeyWindow == true
      else {
        return
      }
      pane?.input.keyboardWillHide()
    }

    // The stage's scene disconnected.
    @objc private func sceneDisconnected() {
      pane?.input.sceneDisconnected()
    }

    @objc func keyChanged() {
      let scene = window?.windowScene
      let role = (scene?.session.role ?? .windowApplication).rawValue
      // Only the app's own scenes count: a scene of the system's in the app, as the keyboard's, has a role of its own.
      let others = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .filter { $0 !== scene }
        .map { other -> StageFocus.Scene in
          (other.session.role.rawValue, other.activationState == .foregroundActive, other.keyWindow != nil)
        }
      let windowIsKey = window?.isKeyWindow == true
      // A stage out of its window says nothing, so one leaving never takes the keys from one that came in its place.
      let hasKeys = window.map { _ in StageFocus.has(windowIsKey: windowIsKey, role: role, others: others) }
      let frontmost = traitCollection.activeAppearance != .inactive
      let inFront = StageFocus.inFront(windowIsKey: windowIsKey, frontmost: frontmost)
      pane?.input.keyChanged(hasKeys, inFront: hasKeys.map { _ in inFront }, in: canvas.bounds.size, for: self)
      askForKeys()
    }
  }
#endif
