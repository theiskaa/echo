import EchoWire

extension Here {
  /// What its hello says it is to a Mac it opens.
  package var viewer: ViewerKind {
    switch self {
    case .mac: .mac
    case .iPad: .iPad
    case .iPhone: .iPhone
    }
  }
}
