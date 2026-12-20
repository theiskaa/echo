import EchoViewer

/// A wait the window shows, which says what to check once it has lasted: connecting, or a picture paused while the
/// link is silent or reconnecting.
enum VisitWait: Equatable {
  /// Connecting, or connected before the first picture.
  case connecting
  /// The link went silent, or dropped and is tried again, over the paused picture.
  case reconnecting

  /// How long connecting goes on before the viewer says it is still connecting and what to check.
  static let stillConnecting = Duration.seconds(10)
  /// How long a picture stays paused, dimmed with Reconnecting in the header, before the chip says so over it too:
  /// the picture pauses after a second of silence, so the chip comes three seconds into a stall, which a standby
  /// link taking over usually beats.
  static let reconnectingChip = Duration.seconds(2)
  /// How long a reconnect goes on before the viewer says what to check and how long it keeps trying.
  static let stillReconnecting = Duration.seconds(15)

  /// The wait the window shows, if it shows one.
  ///
  /// - Parameter phase: The phase shown, as ``ViewerPresenter/shown(_:paused:)`` gives it.
  init?(_ phase: VisitPhase) {
    switch phase {
    case .connecting:
      self = .connecting
    case .connected(let watching) where watching.silent:
      self = .reconnecting
    case .connected(let watching):
      let drawing = watching.display != nil && watching.pictureShown && !watching.retrying
      let problem = watching.locked || watching.pictureProblem != nil || watching.cantDecode || watching.lidClosed
      guard !drawing, !problem else {
        return nil
      }
      self = .connecting
    case .reconnecting(let watching):
      // Echo reopening there says what is happening in its own words.
      guard !ReconnectRule.reopens(watching) else {
        return nil
      }
      self = .reconnecting
    case .waiting, .ended:
      return nil
    }
  }

  /// How long it lasts before the window says Reconnecting over the paused picture, if it ever does: most silences
  /// are handed over to a standby before.
  var reconnectingAfter: Duration? {
    switch self {
    case .connecting: nil
    case .reconnecting: Self.reconnectingChip
    }
  }

  /// How long it lasts before the window says what to check: a reconnect tries for longer than a dial.
  var patience: Duration {
    switch self {
    case .connecting: Self.stillConnecting
    case .reconnecting: Self.stillReconnecting
    }
  }
}
