#if os(iOS)
  import UIKit

  extension HapticPlayer {
    /// UIKit's: one generator for each impact, one for selections and one for a task's end, made once. UIKit plays
    /// nothing where the person turned System Haptics off.
    static let live: HapticPlayer = {
      let selection = UISelectionFeedbackGenerator()
      let impacts: [Haptic: UIImpactFeedbackGenerator] = [
        .light: UIImpactFeedbackGenerator(style: .light),
        .medium: UIImpactFeedbackGenerator(style: .medium),
        .rigid: UIImpactFeedbackGenerator(style: .rigid),
        .soft: UIImpactFeedbackGenerator(style: .soft),
      ]
      let notification = UINotificationFeedbackGenerator()
      return HapticPlayer(
        prepare: { haptic in
          switch haptic {
          case .selection: selection.prepare()
          case .light, .medium, .rigid, .soft: impacts[haptic]?.prepare()
          case .success, .warning, .error: notification.prepare()
          }
        },
        play: { haptic, intensity in
          switch haptic {
          case .selection: selection.selectionChanged()
          case .light, .medium, .rigid, .soft: impacts[haptic]?.impactOccurred(intensity: intensity)
          case .success: notification.notificationOccurred(.success)
          case .warning: notification.notificationOccurred(.warning)
          case .error: notification.notificationOccurred(.error)
          }
        }
      )
    }()
  }
#endif
