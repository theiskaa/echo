@testable import EchoViewer

extension OutputMark {
  /// A press on this one device.
  static func on(_ id: UInt32) -> OutputMark {
    OutputMark(output: .device(Device(id)))
  }

  /// A press on this one device playing to the person alone, as headphones or AirPods.
  static func personal(_ id: UInt32) -> OutputMark {
    OutputMark(output: .device(Device(id, personal: true)))
  }
}
