extension ViewerMode {
  /// What choosing it sends: Watch for watching, Control for controlling.
  var event: ViewerEvent {
    switch self {
    case .watching: .watch
    case .controlling: .control
    }
  }

  /// The other mode, which the one button for Watch and Control switches to.
  var other: ViewerMode {
    switch self {
    case .watching: .controlling
    case .controlling: .watching
    }
  }
}
