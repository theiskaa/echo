import SwiftUI

/// Talking to type: the sizes of the three keys, the meter and the words, and the room the words need. Pure.
enum TalkLayout {
  /// The round fill under the lit key at the default text size: larger than a row's key's
  /// (``KeyRowLayout/highlight``), as it is the one to tap, and 4 pt in from its card's round end all along it.
  static let highlight: CGFloat = 40
  /// The least room the keys and the meter stand in across, at the default text size, on a row of few keys.
  static let leastRow: CGFloat = 300
  /// The least width of a row, at the default text size, whose own line holds the words (``TalkLine``), as an iPad's
  /// and an open Duo's held sideways: about thirty letters beside the keys. The most such a line takes across, which
  /// is still read at a glance. And how wide the meter beside the words is.
  static let leastLine: CGFloat = 600
  static let mostLine: CGFloat = 760
  static let lineMeter: CGFloat = 120

  /// How large the words are at each size the person can choose, by the standard one's: 20, 24, 28, 35 and 42 pt at the
  /// default text size. Set by eye and not measured: the smallest is a little over the hint under them, and the largest
  /// leaves a phone's pad about eighteen letters on a line.
  ///
  /// - Parameter size: The size.
  /// - Returns: Its share.
  static func share(_ size: TalkSize) -> CGFloat {
    switch size {
    case .smallest: 0.7
    case .smaller: 0.85
    case .standard: 1
    case .larger: 1.25
    case .largest: 1.5
    }
  }

  /// A width of the row's own line as it stands for words so large: larger ones need more of it for as many letters,
  /// and smaller ones leave it as it is.
  ///
  /// - Parameters:
  ///   - width: The width for the standard words, at the default text size.
  ///   - words: How large the words are.
  /// - Returns: The width for these.
  static func line(_ width: CGFloat, for words: TalkSize) -> CGFloat {
    width * max(share(words), 1)
  }

  /// A size at the default text size as it stands beside keys so tall.
  ///
  /// - Parameters:
  ///   - size: The size.
  ///   - key: A key's height, as scaled.
  /// - Returns: It, grown as the keys are.
  static func grown(_ size: CGFloat, key: CGFloat) -> CGFloat {
    size * key / KeyRowLayout.key
  }

  /// A bar of the meter across, and from one bar to the next.
  static let barWidth: CGFloat = 3
  static let barStep: CGFloat = 6
  /// How much of the meter's card the loudest sound's bar stands across.
  static let barReach = 0.55
  /// The most bars the meter shows: 1440 pt of them, more than the widest iPad's row leaves it.
  static let mostBars = 240
  /// How strong a bar of the meter is, and over how much of the line it fades: long at the far end, where the sounds
  /// are old, and short where the newest comes in, under two bars of it. Set by eye on film, not measured.
  static let barInk = 0.8
  static let oldFade: CGFloat = 60
  static let newFade: CGFloat = 9
  /// The meter's ends from its card's.
  static let meterInset = Spacing.l
  /// The loudness a bar begins to rise at and the one it stands whole at, in decibels under the loudest the microphone
  /// can tell: speech at an arm's length peaks between about -34 and -10. Unmeasured on a device.
  static let loudness = -46.0 ... -6.0

  /// How tall the bar of a sound stands, as an ear hears loudness, so quiet speech shows too.
  ///
  /// - Parameter level: The sound's peak, from 0 to 1 in even steps of its own height.
  /// - Returns: The bar's height, from 0 to 1.
  static func bar(_ level: Float) -> Double {
    let decibels = 20 * log10(Double(max(level, .leastNormalMagnitude)))
    let risen = (decibels - loudness.lowerBound) / (loudness.upperBound - loudness.lowerBound)
    return min(max(risen, .zero), 1)
  }

  /// How strong a bar is where it stands.
  ///
  /// - Parameters:
  ///   - middle: Its middle, from the line's far end.
  ///   - along: How long the line is.
  /// - Returns: Its opacity, none at either end.
  static func ink(_ middle: CGFloat, along: CGFloat) -> Double {
    barInk * min(max(min(middle / oldFade, (along - middle) / newFade), .zero), 1)
  }

  /// What follows the words unseen: with fewer than about ten characters on the last line, a text takes a word of the
  /// line before down to it (measured on macOS 27.0.1), and back up as the next is heard.
  static let wordsEnd = String(repeating: "\u{200B}", count: 16)

  /// Round the words and the hint under them; over the words it is also where older ones fade out.
  static let padding = Spacing.xl
  /// How older words come into sight down the padding: only the foot of the line there, faintly, as one seen up to the
  /// card's edge reads as cut by it.
  static let fade = Gradient(colors: [.clear, .clear, .black.opacity(0.12), .black.opacity(0.4)])
  /// Between the words and the hint.
  static let gap = Spacing.m
  /// The widest the words run, so a line of them is read at a glance on an iPad.
  static let column: CGFloat = 640
  /// The card the words stand on where the pad has no room for them: its widest beside a sideways picture, and its
  /// corner.
  static let cardWidth: CGFloat = 440
  static let cardCorner = Spacing.xxl
  /// How much of the page's own colour lies under the words on the glass, so the ones that may still change read at 4.5
  /// to 1 at least over any picture: on the glass alone they came to 2.2 to 1 in the dark over a violet one, and with
  /// 0.75 to 4.3 in the light over a black one. The panel of the Mac's commands has it too: over black and over white,
  /// in the light and in the dark, a command's keys read at 5.6 to 1 at least and its Close at 4.5.
  static let cardGround = 0.85
  /// The most lines of words the card grows to, and the fewest a pad must hold.
  static let cardLines = 3
  static let leastLines = 2

  /// Round the words' sample in Settings, in its group.
  static let sampleInset = EdgeInsets(top: Spacing.l, leading: Spacing.l, bottom: Spacing.m, trailing: Spacing.l)

  /// The room so many lines of words take, with the hint under them and the room round both.
  ///
  /// - Parameters:
  ///   - lines: How many lines of words.
  ///   - size: The text's size, which grows no further than the keys'.
  ///   - words: How large the person chose the words.
  /// - Returns: The height.
  static func height(lines: Int, at size: DynamicTypeSize, words: TalkSize = .standard) -> CGFloat {
    let line = line(at: size)
    let tall = ceil(line.words * share(words))
    return padding * 2 + CGFloat(lines) * tall + gap + line.hint
  }

  /// How many lines of words a card shows in a room, one at least.
  ///
  /// - Parameters:
  ///   - room: The room's height.
  ///   - size: The text's size.
  ///   - words: How large the person chose the words.
  /// - Returns: The most lines.
  static func lines(in room: CGFloat, at size: DynamicTypeSize, words: TalkSize = .standard) -> Int {
    let counts = 1...cardLines
    return counts.last { height(lines: $0, at: size, words: words) <= room } ?? 1
  }

  // How tall a line of words stands, and the hint, which takes two lines on an iPhone SE from the third
  // size on: the system's own line heights for the two styles.
  private static func line(at size: DynamicTypeSize) -> (words: CGFloat, hint: CGFloat) {
    switch size {
    case ...DynamicTypeSize.large: (34, 20)
    case .xLarge: (37, 22)
    case .xxLarge: (39, 48)
    case .xxxLarge: (41, 56)
    default: (46, 62)
    }
  }
}
