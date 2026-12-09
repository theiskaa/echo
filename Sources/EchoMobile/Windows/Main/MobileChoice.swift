import EchoFront
import EchoUI

/// The person's choice in a window: the row chosen, and which of the list of Macs and the page is in front while the
/// window is one column wide. The window's scene keeps it, so a window iOS makes again, as after it let one go in the
/// background, opens on it.
nonisolated struct MobileChoice: Equatable {
  /// The row chosen, if any.
  var chosen: Chosen?
  /// Which is in front while the window is one column wide: the list until the person chooses a row, opens or pairs,
  /// and again once they go back.
  var front = MobileFront.list
}

nonisolated extension MobileChoice: RawRepresentable {
  /// The choice as the scene keeps it: which is in front, then the row, as "page mac <its id>", "list add" or "list".
  var rawValue: String {
    let row: [String] =
      switch chosen {
      case .mac(let choiceID): ["mac", choiceID]
      case .add: ["add"]
      case nil: []
      }
    let words = [front == .page ? "page" : "list"] + row
    return words.joined(separator: " ")
  }

  /// The choice a scene kept.
  ///
  /// - Parameter rawValue: The choice as the scene kept it; nil when it is not one.
  init?(rawValue: String) {
    let words = rawValue.split(separator: " ", maxSplits: 2)
      .map(String.init)
    guard let first = words.first, first == "list" || first == "page" else {
      return nil
    }
    let row = Array(words.dropFirst())
    switch row.first {
    case nil:
      chosen = nil
    case "add" where row.count == 1:
      chosen = .add
    case "mac" where row.count == 2:
      chosen = .mac(choiceID: row[1])
    default:
      return nil
    }
    front = first == "page" ? .page : .list
  }
}
