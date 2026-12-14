#if DEBUG
  import EchoViewer
  import Foundation

  /// A debug build launched with `-speakerProbe <seconds>` checks this device's speaker alone as it starts: a made-up
  /// tone played silently for that long, and one line of what the speaker made of it logged. Read once from the
  /// launch's arguments alone, so nothing kept in the defaults starts it.
  enum SpeakerProbeLaunch {
    /// Starts the check, if the launch asked for one.
    static func start() {
      let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
      let asked = (arguments["speakerProbe"] as? String)
        .flatMap(Int.init)
      guard let seconds = asked, seconds > 0 else {
        return
      }
      // Unstructured: one check beside the app, for the launch's life, which nothing waits on.
      Task.detached {
        let line = await SpeakerProbe.run(for: seconds)
        Log.sound.notice("\(line, privacy: .public)")
      }
    }
  }
#endif
