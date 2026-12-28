import EchoViewer
import Foundation
import SwiftUI

/// What the stage does as its scene moves between phases, apart from the scene, so it is tested without one. Inactive,
/// under Control Center or an alert, or on the way to or back from the background, the picture stops drawing, and a
/// visit under way that stays inactive for ``inactiveLimit`` leaves as in the background. In the background the stage
/// is away and a visit under way leaves at once: it pauses. Back active, a visit that left within its reconnect window
/// carries on, so a person sees the same patience after switching apps as after a network drop; within ``watching`` it
/// carries on to watch, control given back; later it ends, so a window that comes back hours on never starts a picture
/// on the shared Mac without them. Times are on a clock that
/// counts time asleep, as an iPad left locked sleeps.
nonisolated struct SceneRule {
  /// What the stage does.
  enum Step: Equatable {
    /// The picture stops drawing, its last frame still in place under whatever covers the scene.
    case stopDrawing
    /// The picture draws again.
    case draw
    /// The wait of ``inactiveLimit`` starts.
    case startWait
    /// The wait stops, no longer wanted.
    case cancelWait
    /// The stage is away: its picture hides before the system takes the app's snapshot, and it tells the Mac no size
    /// as the system lays the scene out for it.
    case away
    /// The stage is back from the background: its picture shows again.
    case back
    /// The visit leaves: it pauses, and is kept as left.
    case pause
    /// The visit carries on: it reconnects, showing the last picture dimmed meanwhile.
    case resume
    /// The visit carries on to watch, after this long away: it reconnects as after a shorter time, control given back.
    case resumeWatching(away: Duration)
    /// The visit ends: the Mac's page shows, with Open.
    case end
  }

  /// How long away a visit still carries on as it was: as long as it reconnects after a drop.
  static let lasting = ReconnectRule.lasting
  /// How long away a visit still carries on to watch: a call or a message answered, not an afternoon. Unmeasured.
  static let watching = Duration.seconds(15 * 60)
  /// How long the scene may stay inactive before a visit under way leaves as it does in the background.
  static let inactiveLimit = Duration.seconds(60)

  /// The phase the scene is in.
  private(set) var phase = ScenePhase.active
  /// When the visit left, if it has, as time on the stage's clock.
  private(set) var leftAt: Duration?
  // Whether the wait of `inactiveLimit` is under way.
  private var waiting = false

  /// The scene moved to `next`.
  ///
  /// - Parameters:
  ///   - next: The phase it is in now.
  ///   - now: When, on the stage's clock.
  ///   - visitUnderWay: Whether a visit is under way, one that hasn't ended.
  /// - Returns: What the stage does, in order.
  mutating func enter(_ next: ScenePhase, at now: Duration, visitUnderWay: Bool) -> [Step] {
    let was = phase
    phase = next
    var steps: [Step] = []
    switch next {
    case .active:
      steps += stopWaiting()
      steps += was == .background ? [.back] : []
      steps += was == .active ? [] : [.draw]
      if let leftAt {
        self.leftAt = nil
        steps.append(Self.step(away: now - leftAt))
      }
    case .background:
      steps += was == .active ? [.stopDrawing] : []
      steps += stopWaiting()
      steps += was == .background ? [] : [.away]
      steps += leave(at: now, visitUnderWay: visitUnderWay)
    default:
      steps += was == .active ? [.stopDrawing] : []
      steps += was == .background ? [.back] : []
      if visitUnderWay, leftAt == nil, !waiting {
        waiting = true
        steps.append(.startWait)
      }
    }
    return steps
  }

  /// The wait of ``inactiveLimit`` ended: a visit under way leaves, if the scene is still inactive.
  ///
  /// - Parameters:
  ///   - now: When, on the stage's clock.
  ///   - visitUnderWay: Whether a visit is under way, one that hasn't ended.
  /// - Returns: What the stage does, in order.
  mutating func waitEnded(at now: Duration, visitUnderWay: Bool) -> [Step] {
    guard waiting, phase != .active, phase != .background else {
      return []
    }
    waiting = false
    return leave(at: now, visitUnderWay: visitUnderWay)
  }

  /// Whether a scene made again, after iOS ended Echo, dials the Mac it showed at once, as Open would, to watch: only
  /// when it left within ``watching``, by the date it was kept with.
  ///
  /// - Parameters:
  ///   - leftAt: When the visit left, as kept.
  ///   - now: Now.
  /// - Returns: Whether to dial at once.
  static func dials(leftAt: Date, now: Date) -> Bool {
    step(away: .seconds(now.timeIntervalSince(leftAt))) != .end
  }

  // What a visit does as this device is back after `away`; a clock set back says nothing of how long, so it ends.
  private static func step(away: Duration) -> Step {
    guard away >= .zero, away <= watching else {
      return .end
    }
    return away <= lasting ? .resume : .resumeWatching(away: away)
  }

  private mutating func stopWaiting() -> [Step] {
    guard waiting else {
      return []
    }
    waiting = false
    return [.cancelWait]
  }

  // A visit under way that hasn't left leaves now.
  private mutating func leave(at now: Duration, visitUnderWay: Bool) -> [Step] {
    guard visitUnderWay, leftAt == nil else {
      return []
    }
    leftAt = now
    return [.pause]
  }
}
