import Testing

@testable import EchoUI

struct StatsStateTests {
  private func stats(_ count: Int) -> StatsState {
    let numbers = Array(0..<count)
    return StatsState(lines: numbers.map { StatsLine(label: "label \($0)", value: "\($0)") })
  }

  @Test("the lines fill the columns in their order, each column as long as the next or one longer, none empty")
  func columns() {
    for count in 0...13 {
      for columns in 1...4 {
        let state = stats(count)
        let runs = state.columns(columns)
        let lengths = runs.map(\.count)
        let steps = zip(lengths, lengths.dropFirst())
        #expect(Array(runs.joined()) == state.lines)
        #expect(runs.count == min(columns, count))
        #expect(steps.allSatisfy { $0 - $1 == 0 || $0 - $1 == 1 }, "\(count) lines in \(columns): \(lengths)")
      }
    }
  }

  @Test("seven lines in three columns go three, two and two, not three, three and one")
  func sevenInThree() {
    let lengths = stats(7)
      .columns(3)
      .map(\.count)
    #expect(lengths == [3, 2, 2])
  }

  @Test("two columns hold the first half, the longer where the lines are odd, then the rest; one holds them all")
  func oneAndTwo() {
    for count in 1...13 {
      let state = stats(count)
      let half = (count + 1) / 2
      let two = [Array(state.lines.prefix(half)), Array(state.lines.dropFirst(half))]
      #expect(state.columns(2) == two.filter { !$0.isEmpty })
      #expect(state.columns(1) == [state.lines])
      #expect(state.columns(0) == [state.lines])
    }
    let none = stats(0)
    #expect(none.columns(2).isEmpty)
  }
}
