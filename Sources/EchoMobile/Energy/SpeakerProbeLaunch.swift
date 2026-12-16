#if DEBUG
  import EchoViewer
  import Foundation
  import Synchronization

  /// A debug build launched with `-speakerProbe <seconds>` checks this device's speaker alone as it starts: a made-up
  /// tone played silently for that long, and one line of what the speaker made of it logged. Read once from the
  /// launch's arguments alone, so nothing kept in the defaults starts it, and once a launch however many scenes open.
  enum SpeakerProbeLaunch {
    private static let started = Mutex(false)

    /// Starts the check, if the launch asked for one and it hasn't started yet.
    ///
    /// - Parameter session: The audio session the app's speakers share.
    static func start(sharing session: SpeakerSession) {
      let first = started.withLock { started in
        defer { started = true }
        return !started
      }
      guard first else {
        return
      }
      let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
      let asked = (arguments["speakerProbe"] as? String)
        .flatMap(Int.init)
      guard let seconds = asked, seconds > 0 else {
        return
      }
      // Unstructured: one check beside the app, for the launch's life, which nothing waits on.
      Task.detached {
        let line = await SpeakerProbe.run(for: seconds, sharing: session)
        Log.sound.notice("\(line, privacy: .public)")
      }
    }
  }
#endif
