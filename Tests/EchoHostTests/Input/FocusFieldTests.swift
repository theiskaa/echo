import EchoWire
import Testing

@testable import EchoHost

struct FocusFieldTests {
  @Test("a secure text field is a password field, whatever its role")
  func secret() {
    #expect(FocusField(role: "AXTextField", subrole: "AXSecureTextField").field == .secret)
  }

  @Test("a text field, a search field among them, takes text")
  func textField() {
    #expect(FocusField(role: "AXTextField").field == .text)
    #expect(FocusField(role: "AXTextField", subrole: "AXSearchField").field == .text)
  }

  @Test("a text area takes text whether or not its value can be set, as a terminal's can't")
  func textArea() {
    #expect(FocusField(role: "AXTextArea").field == .text)
  }

  @Test("an editable combo box takes text, and one whose value can't be set is a menu")
  func comboBox() {
    #expect(FocusField(role: "AXComboBox", settable: true).field == .text)
    #expect(FocusField(role: "AXComboBox").field == .notText)
  }

  @Test("another role takes text only with a selection and a value that can be set, or an editable ancestor")
  func otherRoles() {
    #expect(FocusField(role: "AXStaticText", selects: true).field == .notText)
    #expect(FocusField(role: "AXGroup", settable: true, selects: true).field == .text)
    #expect(FocusField(role: "AXGroup", editableAncestor: true).field == .text)
    #expect(FocusField(role: "AXButton").field == .notText)
  }
}
