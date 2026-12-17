#if os(macOS)
  import CoreAudio

  /// Watches what a device's output plays from, as a built-in output switches between its speakers and the headphones
  /// in its jack while the device itself stays, so the speaker hears of it though the engine may not: tells each
  /// change, on no particular thread, until it stops.
  final class OutputSourceWatch: PropertyListenerDelegate, Sendable {
    private let device: AudioHardwareDevice
    private let changed: @Sendable () -> Void

    /// Starts watching a device; nil when it has no such choice to watch.
    ///
    /// - Parameters:
    ///   - id: The device.
    ///   - changed: Told each change, on no particular thread.
    init?(device id: AudioObjectID, changed: @escaping @Sendable () -> Void) {
      let device = AudioHardwareDevice(id: id)
      guard device.hasProperty(address: MacOutputs.source) else {
        return nil
      }
      self.device = device
      self.changed = changed
      device.delegates.append(self)
      do {
        try device.addListener(forProperties: [MacOutputs.source])
      } catch {
        device.delegates = []
        return nil
      }
    }

    /// What the device plays from changed.
    ///
    /// - Parameter properties: What changed.
    func propertiesChanged(properties: [AudioObjectPropertyAddress]) {
      changed()
    }

    /// Stops watching, for good.
    func stop() {
      try? device.removeListener(forProperties: [MacOutputs.source])
      device.delegates = []
    }
  }
#endif
