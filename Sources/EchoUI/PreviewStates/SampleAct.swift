#if DEBUG
  /// What a sample does by itself as it is filmed, each as the person's own touch would.
  enum SampleAct: String {
    case control
    case watch
    case windows
    case more
    case talk
    case endTalk
    case palette
    case closePalette
    case fullScreen
    case understood

    /// Between two.
    static let every = Duration.seconds(1.5)

    /// The event it sends.
    var event: MobileEvent {
      switch self {
      case .control: .main(.viewer(.control))
      case .watch: .main(.viewer(.watch))
      case .windows: .keys(.windows(.toggle))
      case .more: .keys(.press(.more))
      case .talk: .keys(.press(.talk))
      case .endTalk: .keys(.endTalk(.discard))
      case .palette: .openPalette
      case .closePalette: .palette(.close)
      case .fullScreen: .main(.toggleFullScreen)
      case .understood: .fullScreen(.understood)
      }
    }
  }
#endif
