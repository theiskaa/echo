import EchoUI
import EchoWire
import Testing

@testable import EchoMac

@MainActor
struct QRModulesTests {
  @Test("a code is made at level Q: the longest invite is version 13, 69 modules a side, and a usual one version 8")
  func size() async throws {
    let longest = try #require(Invite.longestFixture)
    let usual = try #require(Invite.usualFixture)
    #expect(longest.text.utf8.count == Invite.longestText)
    #expect(await QRModules.make(longest.text)?.side == 69)
    #expect(await QRModules.make(usual.text)?.side == 49)
  }

  @Test("the code's three corner marks are at the top left, the top right and the bottom left, as a code's are")
  func corners() async throws {
    let usual = try #require(Invite.usualFixture)
    let code = try #require(await QRModules.make(usual.text))
    let side = code.side
    func isMark(row: Int, column: Int) -> Bool {
      // A corner mark's outer ring: seven dark modules along its top and its bottom.
      let ring = 0..<7
      return ring.allSatisfy { code.dark[row * side + column + $0] && code.dark[(row + 6) * side + column + $0] }
    }
    #expect(isMark(row: 0, column: 0))
    #expect(isMark(row: 0, column: side - 7))
    #expect(isMark(row: side - 7, column: 0))
    #expect(!isMark(row: side - 7, column: side - 7))
  }
}
