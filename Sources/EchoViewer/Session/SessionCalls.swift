import EchoLink
import EchoWire

/// What a session tells the app as it goes, each on no particular thread.
struct SessionCalls: Sendable {
  /// The connection moved on.
  let report: @Sendable (ViewerState) -> Void
  /// Text was copied on the shared Mac.
  let copied: @Sendable (ClipboardText) -> Void
  /// The shared Mac said its let go sent nothing copied there.
  let nothingCopied: @Sendable (NothingCopied) -> Void
  /// Files or a picture copied on the shared Mac were offered, with the session's turn at fetching.
  let offered: @Sendable (FilesOffered, Fetches.Session) -> Void
  /// The files a drag on the shared Mac carries were offered, with the session's turn at fetching.
  let dragged: @Sendable (DragOffered, Fetches.Session) -> Void
  /// The shared Mac's pointer changed shape; nil for a viewer that doesn't draw the pointer itself.
  let pointerShape: (@Sendable (PointerShape) -> Void)?
  /// Where the shared Mac's focus is; nil for a viewer that never asks.
  let focus: (@Sendable (Focus) -> Void)?
  /// How the shared Mac repeats a held key; nil for a viewer that never asks.
  let keyRepeat: (@Sendable (KeyRepeatPace) -> Void)?
  /// The shared Mac couldn't carry out a system action.
  let refused: @Sendable (SystemAction) -> Void
  /// The shared Mac said what can be opened there by name, or that what was named wasn't opened.
  let things: @Sendable (ThingsHeard) -> Void
  /// The Macs on the shared Mac's tailnet, with its key; nil for a viewer that reads Tailscale itself and never asks.
  let tailnetMacs: (@Sendable (KeyHash, [TailnetMac]) -> Void)?
}
