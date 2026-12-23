import Testing

@testable import EchoHost

@MainActor
struct PostedDropTests {
  @Test("the panel a drop is made from stays when Echo is hidden, as one that hides would bring all of Echo back")
  func panelStaysWhenHidden() {
    #expect(!PostedDrop.panel().canHide)
  }
}
