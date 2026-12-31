import SwiftUI
import Testing

@testable import EchoUI

struct MobileMainViewSizeTests {
  @Test("the window's view stays small, as each closure in it copies all of it onto a stack of 1 MB")
  func small() {
    #expect(MemoryLayout<MobileMainView<EmptyView, EmptyView, EmptyView, EmptyView>>.size < 1024)
  }
}
