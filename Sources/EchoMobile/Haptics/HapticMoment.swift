import CoreGraphics
import EchoUI

/// A moment Echo marks with a haptic, each with what it plays, how strongly, and the stroke it plays once in, if it
/// does. Choices tick, grabs are rigid, drops soft, a click is light and a right-click firmer, a task's end says how
/// it went; nothing marks continuous motion.
nonisolated enum HapticMoment: Hashable {
  /// A finger landed on this key of the keys row.
  case keyDown(KeyRowKey)
  /// A modifier of the keys row locked.
  case latchLocked
  /// An arrow went from the joystick, a repeat too.
  case arrowStep
  /// The joystick's knob reached its rim leaning to this arrow.
  case joystickRim(KeyRowKey)
  /// ⌘ held still opened the panel of the Mac's commands.
  case commandsShown
  /// The finger that opened that panel came over another of its commands.
  case commandUnder
  /// A slide on the pad stepped the Mac's switcher while Switch Apps is held.
  case appStep
  /// A tap clicked at Trackpad mode's pointer.
  case click
  /// A tap right-clicked there: in the pad's corner, or two fingers'.
  case secondaryClick
  /// A finger on the picture put Trackpad mode's pointer under it.
  case place
  /// One finger's hold pressed its button down, to drag.
  case grab
  /// That hold let it up.
  case drop
  /// Touch mode's ring filled: lifting now right-clicks.
  case holdFull
  /// A pinch passed 100%, or met Fit or the closest zoom.
  case zoomStop
  /// A finger swiped in from the picture's edge, taking the Mac's pointer to it.
  case edgeReached
  /// Fingers' system swipe asked the Mac for its action.
  case systemSwipe
  /// Typed text went to the Mac from the strip, as Line's Insert.
  case lineSent
  /// The keys row's Paste sent nothing, as nothing here may go.
  case pasteRefused
  /// A step of the trackpad's lesson was passed.
  case lessonStep
  /// The person took control.
  case tookControl
  /// The person gave control back.
  case gaveBack
  /// A Mac's code was read and taken.
  case scanRead
  /// A Mac the person paired with, or asked again, let this device in.
  case answered
  /// A Mac the person opened, paired with or asked again ended the visit without letting this device in.
  case notReached
  /// The password typed for a locked Mac left it locked.
  case unlockMissed

  /// What it plays.
  var haptic: Haptic {
    switch self {
    case .keyDown, .click, .holdFull, .zoomStop, .edgeReached, .systemSwipe, .lineSent, .commandsShown: .light
    case .latchLocked, .tookControl, .secondaryClick: .medium
    case .arrowStep, .commandUnder, .appStep: .selection
    case .joystickRim, .grab: .rigid
    case .place, .drop, .gaveBack: .soft
    case .pasteRefused: .warning
    case .lessonStep, .scanRead, .answered: .success
    case .notReached, .unlockMissed: .error
    }
  }

  /// How strongly, of the haptic's full strength: a tap to click a little under, as a trackpad's click is felt.
  var intensity: CGFloat {
    self == .click ? TouchLayout.tapFeel : 1
  }

  /// Whether it plays each time it comes, however soon after the last: a click, so each click of a double click is
  /// felt, and a right-click.
  var everyTime: Bool {
    self == .click || self == .secondaryClick
  }

  /// The stroke it plays once in; nil where each time it comes plays.
  var stroke: HapticStroke? {
    switch self {
    case .keyDown(let key): .key(key)
    case .joystickRim: .key(.arrows)
    case .place, .grab, .drop, .holdFull, .edgeReached, .systemSwipe: .stage
    default: nil
    }
  }
}
