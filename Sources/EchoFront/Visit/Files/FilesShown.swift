import EchoViewer

/// What a visit's files show now: whether files are dragged over the picture, the files an app still hands over, and
/// the transfer and the fetch the one card may show.
struct FilesShown: Equatable {
  /// Whether files are being dragged over the picture.
  var dragging = false
  /// The first promised file's name while an app still hands them over.
  var getting: String?
  /// The transfer under way, or how the last one ended while that shows.
  var transfer: TransferReport?
  /// The offer or fetch shown, or how the last one ended while that shows.
  var fetch: FetchReport?
  /// Whether the fetch began after the transfer.
  var fetchFirst = false
}
