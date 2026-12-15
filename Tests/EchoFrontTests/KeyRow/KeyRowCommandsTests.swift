import EchoUI
import Testing

@testable import EchoFront

struct KeyRowCommandsTests {
  @Test("the panel shows every command but Screenshot and Quit App until the person changes them")
  func standard() {
    #expect(KeyRowCommands.standard.count == 11)
    #expect(!KeyRowCommands.standard.contains(.quitApp))
    #expect(!KeyRowCommands.standard.contains(.screenshot))
    #expect(Set(KeyRowCommands.catalog) == Set(MacCommand.allCases))
  }

  @Test("the panel's commands stand in the catalog's order, the standard ones first")
  func order() {
    #expect(Array(KeyRowCommands.catalog.prefix(KeyRowCommands.standard.count)) == KeyRowCommands.standard)
    #expect(Set(KeyRowCommands.catalog).count == KeyRowCommands.catalog.count)
  }
}
