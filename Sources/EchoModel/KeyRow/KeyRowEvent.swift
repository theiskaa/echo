import CoreGraphics
import Foundation

/// What the person does on the keys row and the tip over it.
public enum KeyRowEvent: Equatable, Sendable {
  /// A finger landed on a key: it goes down; for More, the shortcut keys swap in or out. A command goes once, All Keys
  /// opens the list of every key and the like (``KeyRowKey/pressesAtLift``) as the finger lifts. In a middle that
  /// scrolls, every key goes down at the lift, or, a modifier or a key that repeats, once the finger has stayed
  /// (``landed(_:)``).
  case press(KeyRowKey)
  /// A finger landed on a key in a middle that scrolls, or on one pressed at the lift, whose press waits: nothing goes
  /// yet, but a modifier waiting there goes down at once if another input comes, as a hold.
  case landed(KeyRowKey)
  /// A finger landed on the row while its keys are dimmed, and pressed none of them.
  case touchedDimmed
  /// The finger lifted: the key comes up, and a modifier's tap moves its latch on.
  case lift(KeyRowKey)
  /// The touch on a key ended with no lift, as when the finger slid off it, the system took it or the key went away:
  /// the key comes up, and a modifier's touch counts as no tap.
  case cancel(KeyRowKey)
  /// The finger on the arrows' joystick is this far from the stick's middle: where it landed,
  /// trailing it once it is past the rim.
  case slide(CGSize)
  /// VoiceOver, Full Keyboard Access or Switch Control pressed a key: it goes down and up together.
  case activate(KeyRowKey)
  /// The finger on ⌘, which shows the Mac's commands when held, is at this point of the row's room
  /// (``KeyRowLayout/rowSpace``).
  case moved(KeyRowKey, CGPoint)
  /// The panel of the Mac's commands laid out: where each of its commands stands in the row's room.
  case commandsLaidOut([MacCommand: CGRect])
  /// A command on the panel was tapped, or chosen with VoiceOver.
  case command(MacCommand)
  /// ⌘'s action shows the panel of the Mac's commands, as holding ⌘ does.
  case showCommands
  /// The panel's Close, or VoiceOver's escape on it.
  case closeCommands
  /// Something on the card of the Mac's windows, or its button.
  case windows(WindowCardEvent)
  /// One of a talk's three keys was tapped, or VoiceOver's escape threw the words away.
  case endTalk(TalkEnd)
  /// A letter of the words a talk heard was tapped, counted from their start, so the word there is to be fixed before
  /// they go; nil for all of them, as VoiceOver asks.
  case fixWord(at: Int?)
  /// The list of every key closed, by Close or a touch outside it.
  case closeAllKeys
  /// A key held in the list of every key was added to the favorites, or taken off them.
  case favorite(KeyRowKey, Bool)
  /// The middle came to rest with this key first in view; nil at its start.
  case middleStart(KeyRowKey?)
  /// The row laid out anew: every key fitting, or a middle that scrolls.
  case laidOut(KeyRowMode)
  /// The middle showed once that it scrolls, the first time it did: it slid toward its keys waiting and back, or,
  /// with Reduce Motion, it didn't slide, for a tip to say so instead.
  case nudged(slid: Bool)
  /// Whether the tip waits, as the page has no room for it now, so its time to be read starts once it shows.
  case tipWaits(Bool)
  /// The tip's ✕.
  case closeTip
  /// The paste tip's Open Settings: Echo's page in the system's Settings, where Paste from Other Apps is set.
  case openSystemSettings
  /// The button of the tip when Paste sent nothing: a plain ⌘V pastes what the Mac's own clipboard holds.
  case pasteMacCopy
}
