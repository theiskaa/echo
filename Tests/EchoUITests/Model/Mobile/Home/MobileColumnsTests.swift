import SwiftUI
import Testing

@testable import EchoUI

struct MobileColumnsTests {
  @Test("both columns ask the split view for all of them, never what it would choose itself")
  func bothIsAll() {
    #expect(MobileColumns.both.visibility == .all)
    #expect(MobileColumns.page.visibility == .detailOnly)
  }

  @Test("whatever the split view writes but the page alone reads as both")
  func everyOtherWriteIsBoth() {
    #expect(MobileColumns(.detailOnly, oneColumn: false) == .page)
    #expect(MobileColumns(.all, oneColumn: false) == .both)
    #expect(MobileColumns(.automatic, oneColumn: false) == .both)
    #expect(MobileColumns(.doubleColumn, oneColumn: false) == .both)
  }

  @Test("what the split view writes in a window one column wide says nothing of the list")
  func oneColumnWritesNothing() {
    #expect(MobileColumns(.detailOnly, oneColumn: true) == nil)
    #expect(MobileColumns(.all, oneColumn: true) == nil)
  }
}
