import EchoUI

extension HomeState {
  /// Every Mac the home shows, as rows: the card of the Mac opened last first, then the other paired Macs, then those
  /// found nearby.
  var everyMac: [HomeMacState] {
    let card = last.map { last in
      HomeMacState(
        id: last.id,
        summary: last.summary,
        action: last.isOpening ? .busy : .open,
        hint: "",
        info: ""
      )
    }
    return (card.map { [$0] } ?? []) + macs + nearby
  }
}
