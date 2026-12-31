import CoreGraphics
import EchoLink
import EchoWire
import Foundation

/// This Mac's input as a session uses it: a seam, live through `CGEvent` and faked in tests.
struct Posting: Sendable {
  /// Puts what the viewer pasted on the clipboard and pastes it, as ``paste`` says.
  typealias Paste =
    @Sendable (
      _ pasted: @escaping @Sendable () -> ClipboardFiles?,
      _ goes: @escaping @Sendable () -> Bool
    ) async -> FileFailure?

  /// Posts one message from the viewer, after those before it; never waits. Returns whether the screen was locked, and
  /// how many times it had locked, as posting knew them as the message was queued: a lock or an unlock right after it
  /// never shows as the one it was posted under.
  let post: @Sendable (InputMessage) -> (locked: Bool, locks: Int)
  /// Holds modifiers from now on, in turn with ``post``, with none of their keys pressed, so a click, a scroll or text
  /// posted after goes with them; nothing unless said.
  var hold: @Sendable (Modifiers) -> Void = { _ in }
  /// The picture now shows this display, which positions are fractions of, at this place: input aimed at another
  /// place lands nowhere.
  let show: @Sendable (_ display: UInt32, _ place: UInt32) -> Void
  /// Whether Echo may control this Mac.
  let mayControl: @Sendable () -> Bool
  /// Where a point the viewer sent is on this Mac's screen, on the display shown; nil when none is.
  let point: @Sendable (_ x: UInt16, _ y: UInt16) async -> CGPoint?
  /// Drops files at a point ``point`` gave, as a person's drag would, in turn with the input, which waits for it, and
  /// only while it is on the display shown: whether the place there took them.
  let drop: @Sendable (_ files: [URL], _ point: CGPoint) async -> Bool
  /// What was copied on this Mac since the last look, read only where macOS doesn't ask: text, files or a picture.
  let copied: @Sendable () async -> ClipboardCopy?
  /// The files or picture handed out last go again at the next look, as they never reached the viewer; unless a newer
  /// copy was looked at since.
  let again: @Sendable () async -> Void
  /// The clipboard's change count, which macOS never asks about: a copy made since one was looked at changes it.
  var copyCount: @Sendable () async -> Int = { 0 }
  /// Takes what was on the clipboard at a change count, or is on it now for none, as looked at, so nothing copied
  /// before, as the session before pasted, goes.
  var skipCopies: @Sendable (_ through: Int?) async -> Void = { _ in }
  /// The change count of the last copy here that goes no more: looked at, or pasted by the viewer.
  var copiesSeen: @Sendable () async -> Int = { 0 }
  /// Puts what the viewer pasted on this Mac's clipboard and posts ⌘V, as one step in turn with the input, only if it
  /// still goes then and as it is written: nil once pasted; ``FileFailure/cancelled`` when it no longer went, before
  /// `pasted` made it; ``FileFailure/couldntWrite`` when `pasted` made nothing, as its files couldn't be kept, or the
  /// clipboard didn't take it.
  let paste: Paste
  /// What a drag on this Mac carries.
  let drags: DragLook
  /// Whether the screen is locked: now, then on every change, each notice numbered in order.
  let locks: AsyncStream<LockNotice>
  /// The pointer's shape now, in whichever app shows it, nil when macOS gives none; nil where none is read.
  let pointerShape: (@Sendable () async -> PointerShape?)?
  /// How a held key repeats on this Mac now, as its Keyboard settings say; nil where none is read, and the viewer
  /// repeats at macOS's own pace.
  var keyRepeat: (@Sendable () async -> KeyRepeatPace)? = nil
  /// Follows the focus in the app in front on this display, or stops; each change is told in `focuses`. Asking, the
  /// viewer wants the focus, rather than only the part of the display it shows, so a Chromium app in front is asked
  /// for its accessibility tree.
  let follow: @Sendable (_ display: UInt32?, _ asking: Bool) async -> Void
  /// Looks at the focus followed, a moment after the viewer's input that may have moved it, only if it still goes just
  /// before the look.
  let look: @Sendable (FocusLook, _ goes: @escaping @Sendable () -> Bool) async -> Void
  /// Waits until everything posted before now went, as a drop ahead may hold it, so a look at what it moved comes
  /// after it; at once unless said.
  var settled: @Sendable () async -> Void = {}
  /// The focus while followed, the newest only, so one that waits is replaced.
  let focuses: AsyncStream<Focus>
  /// When the focus followed was last newly placed, or began to be followed, in nanoseconds of this Mac's host time,
  /// read at once, ahead of ``focuses``; nil while none is followed.
  var focusPlaced: @Sendable () -> UInt64? = { nil }
  /// Each system action that couldn't be carried out, every time: its shortcut is off or missing, its app didn't open,
  /// or the shortcuts couldn't be read.
  let refusals: AsyncStream<SystemAction>
  /// What a viewer opens here by name; nothing unless said.
  var here = ThingsHere.none
  /// The ask of each thing the viewer named that wasn't opened, every time.
  var notOpened = AsyncStream<UInt32> { $0.finish() }
  /// Tells ``notOpened`` of one that never came to be posted, as one that came late.
  var tellNotOpened: @Sendable (_ ask: UInt32) -> Void = { _ in }
  /// Where each window the viewer opened stands then, every time.
  var windowsPlaced = AsyncStream<WindowPlaced> { $0.finish() }
  /// The viewer's primary press posted here and still held, with the drag pasteboard's count as it went down and
  /// whether a move of its own dragged it; nil when none is: one refused, let go of, or released by Echo itself, as the
  /// display shown changed, the screen locked or the viewer let go, from the moment that is queued; and nil for good
  /// once someone at this Mac pressed the button too.
  var pressed: @Sendable () -> HeldPress? = { nil }
  /// Each time the viewer carried its pointer out of the picture, in turn with the input before it: the press posted
  /// and still held then, nil when none is, so a press still waiting its turn is never taken for one refused.
  var exits = AsyncStream<HeldPress?> { $0.finish() }
  /// Whether the screen is locked, and how many times it has locked, as posting knows it at once.
  var lockState: @Sendable () -> (locked: Bool, locks: Int) = { (false, 0) }
  /// The newest notice of the lock told so far, read at once, in the order of ``locks``.
  var lockNotice: @Sendable () -> LockNotice = { .none }
  /// Whether this viewer's password, its one message a locked Mac takes, reaches this account's own lock screen, from
  /// the input queued after this: only while the person here let it unlock this Mac and it may control it.
  var unlocks: @Sendable (Bool) -> Void = { _ in }
  /// Whether this Mac's lid is closed with nothing keeping it awake (``LidState``): now, then on every change.
  var lids = AsyncStream<Bool> { $0.finish() }
  /// Drops everything still waiting to be posted, keys, clicks, text and drops alike, at once, as the session ends,
  /// before it waits for anything.
  var cut: @Sendable () -> Void = {}

  /// Lets go of every key and button held and ends the posting's queue, as the session ends, before anything else is
  /// waited for. The service adds to it, so it hears once all is let go.
  var release: @Sendable () async -> Void
  /// Once nothing of the session can call in any more: lets go of anything still held, stops watching the lock, the
  /// layout and the focus, and ends `locks`, so no watcher a late call set up outlives the session.
  var finish: @Sendable () async -> Void

  /// Lets go of everything and stops watching at once, for a session that never ran, where nothing can call in late.
  func close() async {
    await release()
    await finish()
  }
}
