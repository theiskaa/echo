/// The output a press plays on, read as the person pressed and moved on with the speaker as it follows a new output:
/// what tells, later, whether that output went away, as headphones taken out do, so a press never goes on to play
/// from the speaker beside the person. A move to another output while the one before is still there isn't its
/// going, as the speaker playing goes on to it, unless the one before played to the person alone, as headphones and
/// AirPods do: then the move is as good as its going, so the room never hears what was meant for them.
struct OutputMark: Sendable, Equatable {
  /// A device the output is, and the devices it plays through when it gathers several.
  struct Device: Sendable, Equatable {
    /// The device.
    let id: UInt32
    /// The devices it plays through, when it gathers several; empty when it is one.
    let members: Set<UInt32>
    /// Whether it plays to the person alone, as headphones and AirPods do, rather than into the room, as it was read.
    let personal: Bool

    /// A device, and those it plays through.
    ///
    /// - Parameters:
    ///   - id: The device.
    ///   - members: Those it plays through when it gathers several.
    ///   - personal: Whether it plays to the person alone.
    init(_ id: UInt32, members: Set<UInt32> = [], personal: Bool = false) {
      self.id = id
      self.members = members
      self.personal = personal
    }
  }

  /// What the output was as the person pressed.
  enum Output: Sendable, Equatable {
    /// The device names no output: only the losses an audio session counts tell of its going.
    case unnamed
    /// This device.
    case device(Device)
    /// It couldn't be read: the press never plays on whatever came instead, and the person presses again.
    case unknown
  }

  /// How many times the output had gone away by then, where an audio session counts it; 0 where none does.
  let losses: UInt64
  /// The output then.
  let output: Output

  /// A mark of the output as it stands.
  ///
  /// - Parameters:
  ///   - losses: How many times the output had gone away.
  ///   - output: The output.
  init(losses: UInt64 = 0, output: Output = .unnamed) {
    self.losses = losses
    self.output = output
  }

  /// Whether the output went away since: more losses counted, the device or one it plays through no longer there,
  /// or an output that was never known, whatever order the notices of any of that came in.
  ///
  /// - Parameters:
  ///   - losses: How many times it has gone away now.
  ///   - isThere: Whether a device is there now, with every one it played through.
  /// - Returns: Whether it went.
  func gone(losses: UInt64, isThere: (Device) -> Bool) -> Bool {
    guard losses <= self.losses else {
      return true
    }
    return switch output {
    case .unnamed: false
    case .device(let device): !isThere(device)
    case .unknown: true
    }
  }

  /// Whether the output now is no longer the one it played on to the person alone: once it played to headphones or
  /// AirPods, any other device now, the same one turned to play into the room, or an output that can't be read, is
  /// as good as that one going, though it may still be there. One that played into the room never left this way.
  ///
  /// - Parameter now: The output now.
  /// - Returns: Whether it left the person's own output.
  func leftPersonal(for now: OutputMark) -> Bool {
    guard case .device(let device) = output, device.personal else {
      return false
    }
    guard case .device(let current) = now.output else {
      return true
    }
    return current.id != device.id || !current.personal
  }
}
