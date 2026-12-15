import EchoWire
import Testing

@testable import EchoLink

struct FileGraceTests {
  @Test("the other mac is given ten seconds to end its side, more than the credit window takes at the slowest pace")
  func coversTheWindow() {
    #expect(FileGrace.lingering == .seconds(10))
    let window = Duration.seconds(Double(FileCredit.window) / Double(SidePace.rates.lowerBound))
    #expect(window < FileGrace.lingering)
  }
}
