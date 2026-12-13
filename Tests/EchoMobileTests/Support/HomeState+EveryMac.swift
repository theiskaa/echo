import EchoUI

extension HomeState {
  /// Every Mac the home shows, as rows: the card of the Mac opened last first, then the other paired Macs, then those
  /// found nearby.
  var everyMac: [HomeMacState] {
    let card = last.map { last in
      HomeMacState(
        id: last.id,
        name: last.name,
        symbol: last.symbol,
        status: last.status,
        line: last.line,
        dot: last.dot,
        isDimmed: last.isDimmed,
        action: last.action,
        spoken: last.spoken,
        hint: "",
        info: ""
      )
    }
    return (card.map { [$0] } ?? []) + macs + nearby
  }
}
