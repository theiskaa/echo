extension MobileStageState {
  /// Whether it is a page of lists, which stands on their ground as the home beside it does: the welcome, a Mac's page
  /// and the page for adding one, also before any shows. A visit stands on its own ground: the picture's room,
  /// connecting and every message.
  var isListPage: Bool {
    switch self {
    case .welcome, .mac, .add, .ground: true
    case .connecting, .message, .picture: false
    }
  }
}
