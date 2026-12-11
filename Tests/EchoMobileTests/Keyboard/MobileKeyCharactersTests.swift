import EchoFront
import Testing

@testable import EchoMobile

struct MobileKeyCharactersTests {
  @Test("UIKit's names for keys that type nothing are the Mac's characters, and F1 to F12 its function keys")
  func named() {
    #expect(MobileKeyCharacters.mac(MobileKeyCharacters.escape) == KeyCharacters.escape)
    #expect(MobileKeyCharacters.mac("UIKeyInputUpArrow") == "\u{F700}")
    #expect(MobileKeyCharacters.mac("UIKeyInputPageDown") == "\u{F72D}")
    #expect(MobileKeyCharacters.mac("UIKeyInputF1") == "\u{F704}")
    #expect(MobileKeyCharacters.mac("UIKeyInputF12") == "\u{F70F}")
  }

  @Test("any other key's characters stay as they are")
  func others() {
    #expect(MobileKeyCharacters.mac("`") == "`")
    #expect(MobileKeyCharacters.mac("UIKeyInputF") == "UIKeyInputF")
    #expect(MobileKeyCharacters.mac("") == "")
  }
}
