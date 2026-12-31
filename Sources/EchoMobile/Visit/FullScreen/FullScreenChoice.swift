import EchoUI

/// Full screen as the person has it, as they chose in Settings › Full Screen, and whether they were told how it works.
nonisolated struct FullScreenChoice: Equatable, Sendable {
  /// The side Actions and the keys' tools stand at; the person's keys stand at the other.
  var tools = StageStand.Side.trailing
  /// Where the handle that brings both sides stands.
  var handle = FullScreenHandlePlace.trailing
  /// When what came goes away.
  var goes = FullScreenGoes.touch
  /// What moves the picture.
  var moves = FullScreenMoves.edge
  /// Where the card of what the person says stands.
  var talk = TalkEdge.bottom
  /// How many times the person sent what they said from that card, as far as ``talksTold``.
  private(set) var talksSent = 0
  /// Whether a Mac opens in full screen.
  var opensFull = false
  /// Whether the person was told how it works, and said they got it.
  var taught = false

  /// How many times the person sends what they said before the card no longer says how: enough to know it by hand. Not
  /// measured.
  static let talksTold = 3

  /// As the person has it.
  ///
  /// - Parameter talksSent: How many times they sent what they said.
  init(talksSent: Int = 0) {
    self.talksSent = min(max(talksSent, .zero), Self.talksTold)
  }

  /// The person sent what they said.
  mutating func sentTalk() {
    talksSent = min(talksSent + 1, Self.talksTold)
  }

  /// The sides the tools may stand at, in the order Settings lists them: the one most thumbs are at first.
  static let sides = [StageStand.Side.trailing, .leading]
}
