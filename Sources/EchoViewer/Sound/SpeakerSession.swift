import Foundation
import Synchronization

/// The audio session this device's speakers share, for the app's life: made once as the app is put together and
/// handed to every speaker. One speaker at a time holds it, so a late stop of an earlier speaker leaves a newer one
/// playing. Each speaker takes it and turns the session on, or lets it go and turns it off, under this one lock, so no
/// two of those calls ever cross.
public final class SpeakerSession: Sendable {
  /// What turns the device's audio session on and off.
  struct Switch: Sendable {
    /// Sets the session up to play, before a speaker holds it; throws when it can't.
    var prepare: @Sendable () throws -> Void
    /// Turns the session on; throws when it can't.
    var activate: @Sendable () throws -> Void
    /// Turns the session off, letting other apps have it back; throws when it can't.
    var deactivate: @Sendable () throws -> Void
  }

  private let switching: Switch
  // Where it watches the output from: the app's notification center, live.
  private let center: NotificationCenter
  // The speaker holding the session; nil while none does.
  private let holder = Mutex<ObjectIdentifier?>(nil)
  // What it watches the output by, removed as it goes.
  private let watches = Mutex<[any NSObjectProtocol]>([])
  private let lost = Mutex<UInt64>(0)

  /// A session turned on and off by `switching`.
  ///
  /// - Parameters:
  ///   - switching: What turns the device's audio session on and off.
  ///   - center: Where it watches the output from.
  init(switching: Switch, center: NotificationCenter) {
    self.switching = switching
    self.center = center
  }

  deinit {
    watches.withLock { watches in
      for watch in watches {
        center.removeObserver(watch)
      }
      watches = []
    }
  }

  /// Counts each time the device's output goes away, for as long as the session lasts.
  ///
  /// - Parameter watching: Starts the watches for it on the session's notification center, which tell it by the closure
  ///   given, and which the session removes as it goes.
  func countLosses(
    by watching: @Sendable (NotificationCenter, @escaping @Sendable () -> Void) -> [any NSObjectProtocol]
  ) {
    let lost: @Sendable () -> Void = { [weak self] in self?.outputLost() }
    watches.withLock { $0 += watching(center, lost) }
  }

  /// Sets the session up and turns it on for a speaker, which holds it from then, even when turning it on fails, so its
  /// stop turns it off again.
  ///
  /// - Parameter speaker: The speaker.
  /// - Throws: What setting the session up or turning it on threw.
  func take(for speaker: ObjectIdentifier) throws {
    try holder.withLock { holder in
      try switching.prepare()
      holder = speaker
      try switching.activate()
    }
  }

  /// How many times the device's output went away under the app, as headphones taken out, another app interrupting
  /// or the media services restarting, for the app's life.
  var losses: UInt64 {
    lost.withLock { $0 }
  }

  /// The device's output went away under the app: counted at once, on whatever thread said so.
  func outputLost() {
    lost.withLock { $0 &+= 1 }
  }

  /// Turns the session off for a speaker that holds it; nothing when a newer speaker holds it by then.
  ///
  /// - Parameter speaker: The speaker.
  func letGo(for speaker: ObjectIdentifier) {
    holder.withLock { holder in
      guard holder == speaker else {
        return
      }
      holder = nil
      do {
        try switching.deactivate()
      } catch {
        Log.sound.error("The speaker didn't let go: \(error, privacy: .public)")
      }
    }
  }
}
