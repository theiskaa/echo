import EchoWire
import Testing

@testable import EchoHost

struct FocusFieldRoleTests {
  @Test("a secure text field is a password field, whatever its role")
  func secret() {
    #expect(Focus.Field(role: "AXTextField", subrole: "AXSecureTextField") == .secret)
  }

  @Test("a text field, a search field among them, takes text")
  func textField() {
    #expect(Focus.Field(role: "AXTextField") == .text)
    #expect(Focus.Field(role: "AXTextField", subrole: "AXSearchField") == .text)
  }

  @Test("a text area takes text whether or not its value can be set, as a terminal's can't")
  func textArea() {
    #expect(Focus.Field(role: "AXTextArea") == .text)
    #expect(Focus.Field(role: "AXTextArea", settable: true) == .text)
  }

  @Test("an editable combo box takes text, and one whose value can't be set is a menu")
  func comboBox() {
    #expect(Focus.Field(role: "AXComboBox", settable: true) == .text)
    #expect(Focus.Field(role: "AXComboBox") == .notText)
  }

  @Test("another role takes text only with a selection and a value that can be set, or an editable ancestor")
  func otherRoles() {
    #expect(Focus.Field(role: "AXStaticText", selects: true) == .notText)
    #expect(Focus.Field(role: "AXGroup", settable: true, selects: true) == .text)
    #expect(Focus.Field(role: "AXGroup", editableAncestor: true) == .text)
    #expect(Focus.Field(role: "AXButton") == .notText)
  }

  @Test("an editable ancestor is asked only when nothing else says the element takes text")
  func ancestorAskedLast() {
    var asked = 0
    func ancestor() -> Bool {
      asked += 1
      return true
    }
    _ = Focus.Field(role: "AXTextField", editableAncestor: ancestor())
    _ = Focus.Field(role: "AXGroup", settable: true, selects: true, editableAncestor: ancestor())
    #expect(asked == 0)
    _ = Focus.Field(role: "AXGroup", editableAncestor: ancestor())
    #expect(asked == 1)
  }
}
