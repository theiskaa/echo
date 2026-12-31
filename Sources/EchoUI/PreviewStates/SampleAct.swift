#if DEBUG
  /// What a sample does by itself as it is filmed, each as the person's own touch would.
  enum SampleAct: String {
    case control
    case watch
    case windows
    case more
    case talk
    case endTalk
    case moveTalk
    case palette
    case closePalette
    case fullScreen
    case understood
    case sides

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
      case .moveTalk: .fullScreen(.talk(TalkPlace(x: 1, y: 0, width: 360, height: 180)))
      case .palette: .openPalette
      case .closePalette: .palette(.close)
      case .fullScreen: .main(.toggleFullScreen)
      case .understood: .fullScreen(.understood)
      case .sides: .fullScreen(.brought)
      }
    }
  }
#endif
