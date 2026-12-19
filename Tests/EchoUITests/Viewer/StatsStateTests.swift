import Testing

@testable import EchoUI

struct StatsStateTests {
  private func stats(_ count: Int) -> StatsState {
    let numbers = Array(0..<count)
    return StatsState(lines: numbers.map { StatsLine(label: "label \($0)", value: "\($0)") })
  }

  @Test("the lines fill the columns in their order, each as long as any other or one longer, the longer first")
  func columns() {
    for count in 0...13 {
      for columns in 1...4 {
        let state = stats(count)
        let runs = state.columns(columns)
        let lengths = runs.map(\.count)
        let spread = (lengths.max() ?? 0) - (lengths.min() ?? 0)
        #expect(Array(runs.joined()) == state.lines)
        #expect(runs.count == min(columns, count))
        #expect(lengths.allSatisfy { $0 > 0 })
        #expect(lengths == lengths.sorted(by: >) && spread <= 1, "\(count) lines in \(columns): \(lengths)")
      }
    }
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
