import Foundation

/// Which of the palette's rows match what the person typed, best first: those where it starts a word of the name, then
/// those holding it anywhere, each in the list's order. Case and accents don't count, nor spaces around it. Pure.
package enum PaletteMatch {
  /// How well a name matches.
  package enum Rank: Int, Comparable, Sendable {
    /// What was typed starts one of the name's words.
    case wordStart
    /// The name holds it elsewhere.
    case anywhere

    package static func < (lhs: Rank, rhs: Rank) -> Bool {
      lhs.rawValue < rhs.rawValue
    }
  }

  /// How well a name matches what was typed.
  ///
  /// - Parameters:
  ///   - name: The row's name.
  ///   - query: What was typed.
  /// - Returns: The rank; nil when the name doesn't hold it. Every name starts with nothing typed.
  package static func rank(_ name: String, _ query: String) -> Rank? {
    let wanted = folded(query.trimmingCharacters(in: .whitespacesAndNewlines))
    guard !wanted.isEmpty else {
      return .wordStart
    }
    let name = folded(name)
    var best: Rank?
    var from = name.startIndex
    while let found = name.range(of: wanted, range: from..<name.endIndex) {
      if found.lowerBound == name.startIndex || !Self.inWord(name[name.index(before: found.lowerBound)]) {
        return .wordStart
      }
      best = .anywhere
      from = name.index(after: found.lowerBound)
    }
    return best
  }

  /// The names that match what was typed, best first, each rank in their order.
  ///
  /// - Parameters:
  ///   - names: The names, in the list's order.
  ///   - query: What was typed.
  /// - Returns: The matching names' places in `names`, best first.
  package static func order(_ names: [String], _ query: String) -> [Int] {
    names.indices
      .compactMap { index in
        rank(names[index], query)
          .map { (index: index, rank: $0) }
      }
      .sorted { ($0.rank, $0.index) < ($1.rank, $1.index) }
      .map(\.index)
  }

  // Whether a character belongs to a word, so what follows it doesn't start one.
  private static func inWord(_ character: Character) -> Bool {
    character.isLetter || character.isNumber
  }

  private static func folded(_ text: String) -> String {
    text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
  }
}
