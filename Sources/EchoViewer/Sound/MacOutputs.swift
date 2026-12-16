#if os(macOS)
  import CoreAudio

  /// This Mac's outputs as Core Audio reads them at the moment they are asked for, never as its change notices tell,
  /// which come late and in any order.
  enum MacOutputs {
    /// The default output now.
    ///
    /// - Returns: Its mark; unknown when there is none or it can't be read.
    static func current() -> OutputMark {
      guard let id = try? AudioHardwareSystem.shared.defaultOutputDevice?.id else {
        return OutputMark(output: .unknown)
      }
      return mark(of: id)
    }

    /// A device as an output's mark.
    ///
    /// - Parameter id: The device.
    /// - Returns: Its mark, with the devices it plays through when it gathers several; unknown when it isn't there or
    ///   what it gathers can't be read.
    static func mark(of id: AudioObjectID) -> OutputMark {
      guard isListed(id) else {
        return OutputMark(output: .unknown)
      }
      guard isAggregate(id) else {
        return OutputMark(output: .device(OutputMark.Device(id)))
      }
      guard let members = members(of: id), !members.isEmpty else {
        return OutputMark(output: .unknown)
      }
      return OutputMark(output: .device(OutputMark.Device(id, members: members)))
    }

    /// Whether a device is still there, with every device it played through.
    ///
    /// - Parameter device: The device.
    /// - Returns: Whether it is listed and alive, and plays through all it did; false when that can't be read.
    static func isThere(_ device: OutputMark.Device) -> Bool {
      guard isListed(device.id) else {
        return false
      }
      guard !device.members.isEmpty else {
        return true
      }
      return members(of: device.id)
        .map { device.members.isSubset(of: $0) } ?? false
    }

    // Whether a device is on this Mac and alive.
    private static func isListed(_ id: AudioObjectID) -> Bool {
      let devices = (try? AudioHardwareSystem.shared.devices) ?? []
      return devices.contains { $0.id == id } && (try? AudioHardwareDevice(id: id).isAlive) == true
    }

    private static func isAggregate(_ id: AudioObjectID) -> Bool {
      (try? AudioHardwareDevice(id: id).classID) == kAudioAggregateDeviceClassID
    }

    // The devices an aggregate plays through now; nil when they can't be read.
    private static func members(of id: AudioObjectID) -> Set<UInt32>? {
      guard let active = try? AudioHardwareAggregateDevice(id: id).activeSubdevices else {
        return nil
      }
      return Set(active.map(\.id))
    }
  }
#endif
