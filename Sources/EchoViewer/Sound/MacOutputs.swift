#if os(macOS)
  import CoreAudio

  /// This Mac's outputs as Core Audio reads them at the moment they are asked for, never as its change notices tell,
  /// which come late and in any order.
  enum MacOutputs {
    /// The default output now, when it is still there.
    ///
    /// - Returns: Its device; nil when there is none, it can't be read, or it is going.
    static func current() -> UInt32? {
      guard let id = try? AudioHardwareSystem.shared.defaultOutputDevice?.id, isThere(id) else {
        return nil
      }
      return id
    }

    /// Whether a device is still there.
    ///
    /// - Parameter id: The device.
    /// - Returns: Whether it is listed and alive.
    static func isThere(_ id: UInt32) -> Bool {
      let devices = (try? AudioHardwareSystem.shared.devices) ?? []
      return devices.contains { $0.id == id } && (try? AudioHardwareDevice(id: id).isAlive) == true
    }
  }
#endif
