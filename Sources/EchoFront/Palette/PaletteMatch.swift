import Foundation

/// Which of the palette's rows match what the person typed, best first: those where it starts a word of the name, then
/// those holding it anywhere, in each those opened or run lately before the rest. Case and accents don't count, nor
/// spaces around it. Pure.
package struct PaletteMatch {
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

  /// Where what matches stands in the list: a better rank first, and in each what was opened or run lately.
  package struct Order: Comparable, Sendable {
    /// How well it matches.
    package let rank: Rank
    /// Whether it was opened or run lately.
    package let lately: Bool

    package static func < (lhs: Order, rhs: Order) -> Bool {
      lhs.rank == rhs.rank ? lhs.lately && !rhs.lately : lhs.rank < rhs.rank
    }
  }

  // What was typed, folded once for every name.
  private let wanted: String

  /// Creates it.
  ///
  /// - Parameter query: What was typed.
  package init(_ query: String) {
    wanted = Self.folded(query.trimmingCharacters(in: .whitespacesAndNewlines))
  }

  /// How well a name matches what was typed.
  ///
  /// - Parameter name: The row's name.
  /// - Returns: The rank; nil when the name doesn't hold it. Every name starts with nothing typed.
  package func rank(_ name: String) -> Rank? {
    wanted.isEmpty ? .wordStart : place(in: Self.folded(name))?.rank
  }

  /// Where what was typed matches a name, as its letters' places there, for the name to show them: the first place it
  /// starts a word, else the first place it stands.
  ///
  /// - Parameter name: The row's name.
  /// - Returns: The places; nil with nothing typed or no match.
  package func letters(_ name: String) -> Range<Int>? {
    let folded = Self.folded(name)
    guard !wanted.isEmpty, folded.count == name.count, let place = place(in: folded)?.place else {
      return nil
    }
    let start = folded.distance(from: folded.startIndex, to: place.lowerBound)
    let end = folded.distance(from: folded.startIndex, to: place.upperBound)
    return start..<end
  }

  /// What matches by any of its names, in its order: what was opened or run lately the latest first, the rest as
  /// listed.
  ///
  /// - Parameters:
  ///   - things: The list.
  ///   - names: What one of it goes by.
  ///   - lately: How many were opened or run since one of it was; nil for one that wasn't lately.
  /// - Returns: The places in the list of what matches, with their orders.
  package func best<Thing>(
    _ things: [Thing],
    names: (Thing) -> [String],
    lately: (Thing) -> Int?
  ) -> [(place: Int, order: Order)] {
    things.indices
      .compactMap { place in
        names(things[place])
          .compactMap(rank)
          .min()
          .map { rank in
            let since = lately(things[place])
            return (place: place, since: since ?? .max, order: Order(rank: rank, lately: since != nil))
          }
      }
      .sorted { ($0.order, $0.since, $0.place) < ($1.order, $1.since, $1.place) }
      .map { ($0.place, $0.order) }
  }

  // Where a folded name holds what was typed: the first place it starts a word, else the first place it stands.
  private func place(in name: String) -> (place: Range<String.Index>, rank: Rank)? {
    var first: Range<String.Index>?
    var from = name.startIndex
    while let found = name.range(of: wanted, range: from..<name.endIndex) {
      if found.lowerBound == name.startIndex || !Self.inWord(name[name.index(before: found.lowerBound)]) {
        return (found, .wordStart)
      }
      first = first ?? found
      from = name.index(after: found.lowerBound)
    }
    return first.map { ($0, .anywhere) }
  }

  // Whether a character belongs to a word, so what follows it doesn't start one.
  private static func inWord(_ character: Character) -> Bool {
    character.isLetter || character.isNumber
  }

  private static func folded(_ text: String) -> String {
    text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
  }
}
