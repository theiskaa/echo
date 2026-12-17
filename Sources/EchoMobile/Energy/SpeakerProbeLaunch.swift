#if DEBUG
  import EchoViewer

  /// A debug build launched with `-speakerProbe <seconds>` checks this device's speaker alone as it starts: a made-up
  /// tone played silently for that long, and one line of what the speaker made of it logged. Read from the launch's
  /// arguments (``MobileConfiguration``), and started once a launch however many scenes open.
  struct SpeakerProbeLaunch: Equatable {
    /// How long the tone plays, in seconds.
    let seconds: Int

    /// The check a launch's arguments ask for.
    ///
    /// - Parameter arguments: The launch's arguments, by name; nil when they ask for no check, or for one of no time.
    init?(arguments: [String: Any]) {
      let asked = (arguments["speakerProbe"] as? String)
        .flatMap(Int.init)
      guard let seconds = asked, seconds > 0 else {
        return nil
      }
      self.seconds = seconds
    }

    /// Starts the check.
    ///
    /// - Parameter session: The audio session the app's speakers share.
    func start(sharing session: SpeakerSession) {
      // Unstructured: one check beside the app, for the launch's life, which nothing waits on.
      Task.detached { [seconds] in
        let line = await SpeakerProbe.run(for: seconds, sharing: session)
        Log.sound.notice("\(line, privacy: .public)")
      }
    }
  }
#endif
