import EchoModel
import Testing

struct DeviceNameStateTests {
  private func name(_ name: String, editing: Bool) -> DeviceNameState {
    DeviceNameState(symbol: "s", name: name, own: "iPhone", label: "l", isEditing: editing, clear: "c", footnote: "f")
  }

  @Test("the button that empties the name shows only while the name is changed and has something in it")
  func clearShows() {
    #expect(name("Desk", editing: true).showsClear)
    #expect(!name("", editing: true).showsClear)
    #expect(!name("Desk", editing: false).showsClear)
  }
}
