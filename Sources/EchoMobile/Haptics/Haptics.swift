/// Where Echo's haptics are played, and the one rule they keep: only where allowed, a moment of a stroke once in it,
/// and the same moment never twice within ``least``, so a held arrow or a resting pinch never buzz; but a click, each
/// of which the Mac counts, is felt every time.
final class Haptics {
  /// The least time between two of the same moment.
  static let least = Duration.milliseconds(100)

  /// What plays them; nothing until the app gives its own.
  var player = HapticPlayer.none
  /// Whether they play now: where the device plays haptics, and for touches where the person keeps them on.
  var allowed: () -> Bool = { false }
  private let now: () -> Duration
  // The moments played in strokes still under way.
  private var felt: Set<HapticMoment> = []
  // When each moment last played.
  private var played: [HapticMoment: Duration] = [:]

  /// Creates them.
  ///
  /// - Parameters:
  ///   - now: The time, which the least time between two of a moment is counted on.
  ///   - player: What plays them; nothing unless given.
  ///   - allowed: Whether they play now; never unless given.
  init(now: @escaping () -> Duration, player: HapticPlayer = .none, allowed: @escaping () -> Bool = { false }) {
    self.now = now
    self.player = player
    self.allowed = allowed
  }

  /// Readies what the moments play, ahead of them.
  ///
  /// - Parameter moments: The moments soon to come.
  func ready(_ moments: [HapticMoment]) {
    guard allowed() else {
      return
    }
    for haptic in Set(moments.map(\.haptic)) {
      player.prepare(haptic)
    }
  }

  /// The moment came: it plays, unless haptics aren't allowed, it played already in its stroke, or it played less
  /// than ``least`` ago.
  ///
  /// - Parameter moment: The moment.
  func feel(_ moment: HapticMoment) {
    guard allowed() else {
      return
    }
    if moment.stroke != nil {
      guard felt.insert(moment).inserted else {
        return
      }
    }
    let time = now()
    if !moment.everyTime, let last = played[moment], time - last < Self.least {
      return
    }
    played[moment] = time
    player.play(moment.haptic, moment.intensity)
  }

  /// The stroke ended: its moments play again in the next.
  ///
  /// - Parameter stroke: The stroke.
  func ended(_ stroke: HapticStroke) {
    felt = felt.filter { $0.stroke != stroke }
  }
}
