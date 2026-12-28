#if os(iOS)
  import AVFAudio

  /// Whether the device's sound plays to the person alone, as headphones and AirPods do, rather than into the room,
  /// read from the outputs of its route: what a Mac reads from its devices (`MacOutputs`).
  enum RouteOutputs {
    // A speaker joined by Bluetooth or USB reads as headphones joined so do: leaving one mutes, which is the safe way.
    private static let personal: Set<AVAudioSession.Port> = [
      .headphones, .bluetoothA2DP, .bluetoothLE, .bluetoothHFP, .usbAudio,
    ]

    /// Whether the outputs there are now play to the person alone.
    static func isPersonal() -> Bool {
      isPersonal(
        AVAudioSession.sharedInstance()
          .currentRoute.outputs.map(\.portType)
      )
    }

    /// Whether these outputs play to the person alone: every one of them does, and there is one.
    ///
    /// - Parameter ports: The outputs' kinds.
    /// - Returns: Whether they do.
    static func isPersonal(_ ports: [AVAudioSession.Port]) -> Bool {
      !ports.isEmpty && personal.isSuperset(of: ports)
    }
  }
#endif
