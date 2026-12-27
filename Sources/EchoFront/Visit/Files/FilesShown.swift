import EchoViewer

/// What a visit's files show now: whether files are dragged over the picture, the files an app still hands over, and
/// the transfer and the fetch the one card may show.
struct FilesShown: Equatable {
  /// Whether files are being dragged over the picture.
  var dragging = false
  /// Whether the display asked for is shown, so files let go on the picture land where they were let go.
  var placed = true
  /// Whether files let go on the picture while input doesn't reach the Mac take control first, where the device does
  /// that and the person could take it now.
  var takes = false
  /// What the card calls the promised files while an app still hands them over.
  var getting: String?
  /// The transfer under way, or how the last one ended while that shows.
  var transfer: TransferReport?
  /// The offer or fetch shown, or how the last one ended while that shows.
  var fetch: FetchReport?
  /// Whether the fetch began after the transfer.
  var fetchFirst = false
  /// Which transfer it is, counted as each begins, so two that end in the same words are told apart.
  var transferNumber = 0
  /// Which offer or fetch it is, counted as each begins.
  var fetchNumber = 0
}
