#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct HomeMacRowTests {
    @Test("a Mac's info button says what it shows, not the words of the row it stands on")
    func infoSaysWhatItShows() {
      let mac = PreviewStates.homeWork
      let row = HomeMacRow(mac: mac, isChosen: false, corner: 0, tap: {}, info: {})
      let size = CGSize(width: PreviewStates.phoneWidth, height: HomeLayout.row)
      #expect(Set(UnseenWindow.spoken(in: row, size: size)) == [mac.info, "\(mac.summary.spoken), \(mac.hint)"])
    }
  }
#endif
