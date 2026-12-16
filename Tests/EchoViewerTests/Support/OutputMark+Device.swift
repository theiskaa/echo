@testable import EchoViewer

extension OutputMark {
  /// A press on this one device.
  static func on(_ id: UInt32) -> OutputMark {
    OutputMark(output: .device(Device(id)))
  }
}
