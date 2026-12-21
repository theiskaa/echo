import EchoWire

extension DisplayInfo {
  package static func retina(id: UInt32, name: String, width: UInt32, height: UInt32) -> DisplayInfo {
    DisplayInfo(
      id: id,
      name: name,
      pixelWidth: width * 2,
      pixelHeight: height * 2,
      pointWidth: width,
      pointHeight: height
    )
  }
}
