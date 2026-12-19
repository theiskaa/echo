#if os(macOS)
  import CoreAudio

  /// This Mac's outputs as Core Audio reads them at the moment they are asked for, never as its change notices tell,
  /// which come late and in any order.
  enum MacOutputs {
    /// What a device's output plays from: its data source, as a built-in output's jack switches it.
    static let source = PropertyAddress(kAudioDevicePropertyDataSource, scope: kAudioObjectPropertyScopeOutput)
    // How a device is joined to this Mac when it plays to the person alone, as AirPods are.
    private static let personalTransports: Set<UInt32> = [
      kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE,
    ]
    // A built-in output playing from the headphones in its jack: 'hdpn', as the Mac's audio drivers name that source.
    private static let headphonesSource: UInt32 = 0x6864_706E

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
    /// - Returns: Its mark, with the devices it plays through when it gathers several and whether it plays to the
    ///   person alone, as one that gathers several does when all it plays through do; unknown when it isn't there or
    ///   what it gathers can't be read.
    static func mark(of id: AudioObjectID) -> OutputMark {
      guard isListed(id) else {
        return OutputMark(output: .unknown)
      }
      guard isAggregate(id) else {
        return OutputMark(output: .device(OutputMark.Device(id, personal: isPersonal(id))))
      }
      guard let members = members(of: id), !members.isEmpty else {
        return OutputMark(output: .unknown)
      }
      let personal = members.allSatisfy(isPersonal)
      return OutputMark(output: .device(OutputMark.Device(id, members: members, personal: personal)))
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

    // Whether a device plays to the person alone, rather than into the room: one joined by Bluetooth, as AirPods
    // are, or headphones, as a device's own output reads them or a built-in output's jack plays from them. One whose
    // joining can't be read counts as theirs, so leaving it mutes: the safe way.
    private static func isPersonal(_ id: AudioObjectID) -> Bool {
      let device = AudioHardwareDevice(id: id)
      guard let transport = try? device.transportType else {
        return true
      }
      if personalTransports.contains(transport) {
        return true
      }
      let streams = (try? device.streams) ?? []
      let headphones = streams.contains { stream in
        (try? stream.direction) == .output && (try? stream.terminalType) == kAudioStreamTerminalTypeHeadphones
      }
      return headphones || source(of: device) == headphonesSource
    }

    // What a device's output plays from; nil when it has no such choice or it can't be read.
    private static func source(of device: AudioHardwareDevice) -> UInt32? {
      guard let data = try? device.propertyData(address: source), data.count == MemoryLayout<UInt32>.size else {
        return nil
      }
      // In this Mac's own byte order, little-endian, as Core Audio hands it over.
      return data.reversed()
        .reduce(0) { $0 << 8 | UInt32($1) }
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
