#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct HeaderTitleTests {
    private static func width(
      _ name: String,
      sound: Bool,
      keepsNameLine: Bool,
      room: CGFloat = 2000
    ) -> CGFloat {
      var header = PreviewStates.headerOnStage
      header.name = name
      let title = HeaderTitle(
        header: header,
        stacked: true,
        keepsNameLine: keepsNameLine,
        sound: sound ? PreviewStates.soundButtons[0] : nil
      )
      return NSHostingController(rootView: title)
        .sizeThatFits(in: CGSize(width: room, height: 100))
        .width
    }

    private static func markWidens(_ name: String, keepsNameLine: Bool) -> Bool {
      width(name, sound: true, keepsNameLine: keepsNameLine) > width(name, sound: false, keepsNameLine: keepsNameLine)
    }

    @Test("on a bar one column wide the sound's mark stands on the line under the name, and else after the name")
    func soundUnderName() {
      let long = "Everly’s MacBook Pro"
      #expect(Self.markWidens(long, keepsNameLine: false))
      #expect(!Self.markWidens(long, keepsNameLine: true))
      #expect(Self.markWidens("Mac", keepsNameLine: true))
    }

    @Test("on a narrow bar with no room for both, the sound's mark gives way to where the Mac stands")
    func markGivesWay() {
      let state = Self.width("Mac", sound: false, keepsNameLine: true)
      #expect(Self.width("Mac", sound: true, keepsNameLine: true, room: state + 1) == state)
    }
  }
#endif
