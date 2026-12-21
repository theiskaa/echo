import EchoWire

extension DisplayInfo {
  static let retina14 = screen(1, width: 1512, height: 982)
  static let retina16 = screen(1, width: 1728, height: 1117)
  static let retina15 = screen(1, width: 1440, height: 900)

  static func screen(_ id: UInt32, width: Int, height: Int, scale: Int = 2) -> DisplayInfo {
    DisplayInfo(
      id: id,
      name: "",
      pixelWidth: .init(width * scale),
      pixelHeight: .init(height * scale),
      pointWidth: .init(width),
      pointHeight: .init(height)
    )
  }
}
