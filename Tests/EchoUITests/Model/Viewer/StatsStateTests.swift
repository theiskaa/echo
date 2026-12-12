import Testing

@testable import EchoUI

struct StatsStateTests {
  private func stats(_ count: Int) -> StatsState {
    let numbers = Array(0..<count)
    return StatsState(lines: numbers.map { StatsLine(label: "label \($0)", value: "\($0)") })
  }

  @Test("the lines fill the columns in their order, each column as long as the next or one longer")
  func columns() {
    for count in 0...9 {
      for columns in 1...3 {
        let state = stats(count)
        let runs = state.columns(columns)
        let lengths = runs.map(\.count)
        #expect(Array(runs.joined()) == state.lines)
        #expect(runs.count <= columns)
        #expect(lengths == lengths.sorted(by: >))
        #expect(lengths.allSatisfy { $0 > 0 })
      }
    }
  }

  @Test("five lines in two columns go three and two, and fewer than one column is one")
  func uneven() {
    let five = stats(5)
    #expect(five.columns(2) == [Array(five.lines.prefix(3)), Array(five.lines.suffix(2))])
    #expect(five.columns(0) == [five.lines])
  }
}
