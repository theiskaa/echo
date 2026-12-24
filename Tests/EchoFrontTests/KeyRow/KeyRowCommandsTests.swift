import EchoModel
import Testing

@testable import EchoFront

struct KeyRowCommandsTests {
  @Test(
    "until the person changes them the panel shows the editing commands, Find, Save, New Tab, Close Window and Switch App, in that order"
  )
  func standard() {
    #expect(
      KeyRowCommands.standard == [
        .undo, .redo, .cut, .copy, .paste, .selectAll, .find, .save, .newTab, .closeWindow, .switchApp,
      ]
    )
  }

  @Test(
    "every command stands in the catalog once: those that edit, the windows' and the app's, the screenshots, ⌘B, and Quit App last"
  )
  func catalog() {
    #expect(
      KeyRowCommands.catalog == [
        .undo, .redo, .cut, .copy, .paste, .selectAll, .find, .save, .newTab, .closeWindow, .switchApp, .minimize,
        .hideApp, .screenshot, .screenshotToolbar, .commandB, .quitApp,
      ]
    )
    #expect(Set(KeyRowCommands.catalog) == Set(MacCommand.allCases))
    #expect(Set(KeyRowCommands.catalog).count == KeyRowCommands.catalog.count)
  }
}
