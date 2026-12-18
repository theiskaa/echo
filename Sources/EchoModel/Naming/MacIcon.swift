/// The kinds of device a Mac or a viewer can be drawn as, each a real SF Symbol.
public enum MacIcon: String, CaseIterable, Codable, Sendable {
  /// A laptop of no particular year: what a Mac is drawn as when its name says nothing else.
  case laptop = "laptopcomputer"
  /// The MacBook with a notch.
  case macBook = "macbook"
  /// An iMac.
  case iMac = "desktopcomputer"
  /// A Mac mini.
  case macMini = "macmini"
  /// A Mac Studio.
  case macStudio = "macstudio"
  /// A Mac Pro.
  case macPro = "macpro.gen3"
  /// A display.
  case display
  /// An iPad, which views a Mac and is never shared.
  case iPad = "ipad.landscape"
  /// An iPhone, which views a Mac and is never shared.
  case iPhone = "iphone"

  /// The Macs, in the order the editor offers them.
  public static let macs: [MacIcon] = [.laptop, .macBook, .iMac, .macMini, .macStudio, .macPro, .display]

  /// The SF Symbol it is drawn with.
  public var symbol: String {
    rawValue
  }
}
