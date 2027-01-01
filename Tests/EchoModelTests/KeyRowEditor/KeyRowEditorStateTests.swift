import EchoModel
import Testing

struct KeyRowEditorStateTests {
  @Test("a key has a menu only while a part takes it, it can be taken off, or it can be edited")
  func menus() {
    var key = KeyRowEditorState.Row.sample(.tab, in: .left)
    key.removable = false
    #expect(key.hasMenu)
    key.places = key.places.map { KeyRowEditorState.Place(title: $0.title, part: $0.part, isEnabled: false) }
    #expect(!key.hasMenu)
    key.edit = "e"
    #expect(key.hasMenu)
    key.edit = nil
    key.removable = true
    #expect(key.hasMenu)
  }
}
