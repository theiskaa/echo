/// The kinds of device a Mac or a viewer can be drawn as, each a real SF Symbol but Omarchy's, which Echo draws.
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
  /// A computer that runs Omarchy, drawn as its mark.
  case omarchy
  /// An iPad, which views a Mac and is never shared.
  case iPad = "ipad.landscape"
  /// An iPhone, which views a Mac and is never shared.
  case iPhone = "iphone"

  /// The computers, in the order the editor offers them.
  public static let macs: [MacIcon] = [.laptop, .macBook, .iMac, .macMini, .macStudio, .macPro, .display, .omarchy]

  /// The name of what it is drawn with: an SF Symbol, or for ``omarchy`` the mark Echo draws by that name.
  public var symbol: String {
    rawValue
  }
}
