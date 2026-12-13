import Testing

@testable import EchoUI

struct SharingPageStateSummaryTests {
  @Test("this Mac heads Sharing as a device row with its name, icon, what its name is for and Edit, and no dot")
  func summary() {
    let sharing = PreviewStates.settingsSharing
    let summary = sharing.summary
    #expect(summary.name == sharing.name)
    #expect(summary.symbol == sharing.symbol)
    #expect(summary.status == sharing.nameDetail)
    #expect(summary.edit == sharing.edit)
    #expect(summary.isLive == nil)
  }
}
