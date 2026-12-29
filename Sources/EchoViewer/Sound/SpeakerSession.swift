import Foundation
import Synchronization

/// The audio session this device's speakers and its microphone share, for the app's life: made once as the app is put
/// together and handed to each of them. One at a time holds it, so a late stop of an earlier speaker leaves a newer one
/// playing, or the microphone open; while the microphone holds it no speaker can take it. Each takes it and turns the
/// session on, or lets it go and turns it off, under this one lock, so no two of those calls ever cross.
public final class SpeakerSession: Sendable {
  /// What turns the device's audio session on and off.
  struct Switch: Sendable {
    /// Sets the session up to play, before a speaker holds it; throws when it can't.
    var prepare: @Sendable () throws -> Void
    /// Sets the session up to hear, before the microphone holds it; throws when it can't.
    var prepareToListen: @Sendable () throws -> Void
    /// Turns the session on; throws when it can't.
    var activate: @Sendable () throws -> Void
    /// Turns the session off, letting other apps have it back; throws when it can't.
    var deactivate: @Sendable () throws -> Void
  }

  /// Why a speaker can't take the session: the microphone holds it.
  struct MicrophoneOpen: Error {}

  private enum Holder: Equatable {
    case speaker(ObjectIdentifier)
    case microphone(ObjectIdentifier)

    var id: ObjectIdentifier {
      switch self {
      case .speaker(let id), .microphone(let id): id
      }
    }
  }

  private let switching: Switch
  // Where it watches the output from: the app's notification center, live.
  private let center: NotificationCenter
  // What holds the session; nil while nothing does.
  private let holder = Mutex<Holder?>(nil)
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
  /// - Throws: ``MicrophoneOpen`` while the microphone holds the session, or what setting it up or turning it on threw.
  func take(for speaker: ObjectIdentifier) throws {
    try holder.withLock { holder in
      if case .microphone = holder {
        throw MicrophoneOpen()
      }
      try switching.prepare()
      holder = .speaker(speaker)
      try switching.activate()
    }
  }

  /// Sets the session up to hear and turns it on for the microphone, which holds it from then, in place of any speaker,
  /// even when turning it on fails, so ``letGo(for:)`` turns it off again.
  ///
  /// - Parameter microphone: What has the microphone open.
  /// - Throws: What setting the session up or turning it on threw, as when a call has the microphone.
  public func listen(for microphone: ObjectIdentifier) throws {
    try holder.withLock { holder in
      try switching.prepareToListen()
      holder = .microphone(microphone)
      try switching.activate()
    }
  }

  /// How many times the device's output went away under the app, as headphones taken out, another app interrupting
  /// or the media services restarting, for the app's life.
  public var losses: UInt64 {
    lost.withLock { $0 }
  }

  /// The device's output went away under the app: counted at once, on whatever thread said so.
  func outputLost() {
    lost.withLock { $0 &+= 1 }
  }

  /// Turns the session off for the speaker or microphone that holds it; nothing when a newer one holds it by then.
  ///
  /// - Parameter id: The speaker, or what had the microphone open.
  public func letGo(for id: ObjectIdentifier) {
    holder.withLock { holder in
      guard holder?.id == id else {
        return
      }
      holder = nil
      do {
        try switching.deactivate()
      } catch {
        Log.sound.error("The audio session wasn't let go: \(error, privacy: .public)")
      }
    }
  }
}
