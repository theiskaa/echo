#if os(iOS)
  import SwiftUI

  /// The window's scene, in the window's SwiftUI (``SceneBridgeView``): put behind the window's content, it takes the
  /// content's room, so it is laid out again whenever the window's room changes.
  struct SceneBridge: UIViewRepresentable {
    /// The scene's title; nil for the app's name.
    let title: String?
    /// Receives whether the window fills its screen, at first and each time it changes.
    let fills: (Bool) -> Void
    /// Receives the scene's phase, at first and each time it changes, before the system goes on.
    let phase: (ScenePhase) -> Void
    /// Receives how far up the window's foot Echo's own keyboard reaches, each time it changes, how long it takes to
    /// get there, in seconds, as it tells, and the animation it gets there on (``Motion/keyboard(duration:curve:)``);
    /// nil for at once.
    let keyboard: (CGFloat, Double, Animation?) -> Void
    /// Receives whether a hardware keyboard is attached, each time Echo's own keyboard tells.
    let hardwareKeyboard: (Bool) -> Void
    /// Receives where Echo's own keyboard floats over the window, in its coordinates, each time it moves; nil while it
    /// is docked or down.
    let floating: (CGRect?) -> Void

    func makeUIView(context: Context) -> SceneBridgeView {
      SceneBridgeView(
        title: title,
        fills: fills,
        phase: phase,
        keyboard: keyboard,
        hardwareKeyboard: hardwareKeyboard,
        floating: floating
      )
    }

    func updateUIView(_ view: SceneBridgeView, context: Context) {
      view.title = title
    }
  }
#endif
