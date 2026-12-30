import EchoUI
import Foundation

/// The person talking to type, from the microphone key's tap to the words' end: what was heard so far, and what is to
/// happen to it once they tap one of three ends. Pure.
nonisolated struct Talk: Equatable {
  /// How far it is.
  enum Phase: Equatable {
    /// Nobody talks.
    case off
    /// The microphone opens.
    case opening
    /// The microphone is open.
    case listening
    /// The person chose the end, and the last words settle.
    case settling
  }

  /// How far it is.
  private(set) var phase = Phase.off
  /// The end that is lit: typing the words, and once the person chose, the one they chose.
  private(set) var end = TalkEnd.type
  /// The words heard that stand (``heard(settled:open:)``).
  private(set) var settled = ""
  /// The words after them that may still change.
  private(set) var open = ""

  /// Whether the person talks, or their last words settle.
  var isOn: Bool {
    phase != .off
  }

  /// All that was heard, on one line, with one space between words and none round them.
  var words: String {
    Self.line(settled + open)
  }

  /// The word at a letter of what was heard, as it is shown, for the person to fix.
  ///
  /// - Parameter letter: The letter, counted from the start of the settled words.
  /// - Returns: The word, in units of ``words``; nil where there is none.
  func word(at letter: Int) -> Range<Int>? {
    let heard = settled + open
    guard let word = WordAt.word(at: letter, in: heard) else {
      return nil
    }
    let start = heard.utf16.index(heard.startIndex, offsetBy: word.lowerBound)
    let end = heard.utf16.index(heard.startIndex, offsetBy: word.upperBound)
    // The word's end on the one line, less the word, which holds no space.
    let upper = Self.line(String(heard[..<end])).utf16.count
    return (upper - heard[start..<end].utf16.count)..<upper
  }

  private static func line(_ heard: String) -> String {
    heard
      .split(whereSeparator: \.isWhitespace)
      .joined(separator: " ")
  }

  /// The talk begins: the microphone is to open.
  mutating func begin() {
    self = Talk()
    phase = .opening
  }

  /// The microphone's first sound came.
  mutating func opened() {
    if phase == .opening {
      phase = .listening
    }
  }

  /// Words were heard. Those the engine settled stand, and so does all but the last word that it read the same twice
  /// running: Apple's settles nothing until the microphone closes (measured on a Mac), and they would all look unsure.
  ///
  /// - Parameters:
  ///   - settled: The words that won't change any more.
  ///   - open: The words after them, as it reads them now.
  mutating func heard(settled: String, open: String) {
    guard isOn else {
      return
    }
    let all = settled + open
    let same = all.commonPrefix(with: self.settled + self.open)
    let word = same.lastIndex(where: \.isWhitespace) ?? same.startIndex
    let stands = max(settled.count, same[..<word].count)
    self.settled = String(all.prefix(stands))
    self.open = String(all.dropFirst(stands))
  }

  /// The person chose an end: the last words settle.
  ///
  /// - Parameter end: The end they chose.
  mutating func choose(_ end: TalkEnd) {
    guard isOn, phase != .settling else {
      return
    }
    self.end = end
    phase = .settling
  }
}
