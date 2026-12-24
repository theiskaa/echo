import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct EvenRowsTests {
  private static func width(of content: some View, in room: CGFloat? = nil) throws -> Int {
    let renderer = ImageRenderer(content: content.font(Typography.introductionTitle))
    renderer.proposedSize = ProposedViewSize(width: room, height: nil)
    return try #require(renderer.cgImage).width
  }

  @Test("a title's rows are made even without breaking its longest word")
  func wholeWords() throws {
    let word = try Self.width(of: Text(verbatim: "Welcome"))
    let title = EvenRows {
      Text(verbatim: "Welcome to Echo")
        .fixedSize(horizontal: false, vertical: true)
      Text(verbatim: "Welcome\nto\nEcho")
        .hidden()
    }
    #expect(try Self.width(of: title, in: CGFloat(word) * 1.5) >= word)
  }
}
