/// The waits for the other Mac's pictures, one at a time, on every front end alike: for the picture of another display
/// to start, for the first one of the generation placed, then for those that sharpen it. While the first two bring
/// nothing the other Mac is asked again, a few times at most, after which the visit says no picture drew. What a
/// picture tells counts only while the generation it is of is the latest placed.
@MainActor
package final class PictureWaits {
  /// How many times the other Mac is asked again while a start, or a first picture, doesn't come.
  package static let tries = 3

  private enum Awaited {
    case start
    case pictures(of: UInt32)
  }

  private let drawn: DrawnPicture
  private let hold: Hold
  private let first: Duration
  private let sharper: Duration
  private let isHeld: () -> Bool
  private let ask: () -> Void
  private let answered: () -> Void
  private let lost: () -> Void
  // What was awaited last since the visit or the display began, kept once it came.
  private var awaited: Awaited?

  /// Counts each generation, display and visit, so what began for one of them acts only while it is the latest.
  package private(set) var turn = 0

  /// Creates the waits, with none under way.
  ///
  /// - Parameters:
  ///   - drawn: The pictures drawn.
  ///   - clock: What the waits are timed on.
  ///   - first: How long a start or a first picture is waited for before the other Mac is asked again.
  ///   - sharper: How long after its first picture a generation's sharper ones are waited for.
  ///   - isHeld: Whether asking now would bring nothing, so a wait that ends spends no try and starts over.
  ///   - ask: Asks the other Mac for the picture again.
  ///   - answered: Told as a generation's picture draws, which answers what was last asked of the other Mac.
  ///   - lost: Told as no picture drew though the other Mac was asked every time.
  package init(
    drawn: DrawnPicture,
    clock: any Clock<Duration>,
    first: Duration,
    sharper: Duration,
    isHeld: @escaping () -> Bool,
    ask: @escaping () -> Void,
    answered: @escaping () -> Void,
    lost: @escaping () -> Void
  ) {
    self.drawn = drawn
    hold = Hold(on: clock)
    self.first = first
    self.sharper = sharper
    self.isHeld = isHeld
    self.ask = ask
    self.answered = answered
    self.lost = lost
  }

  /// Another display shows, or the visit begins or ends: nothing is awaited, and nothing under way counts.
  package func end() {
    turn &+= 1
    awaited = nil
    hold.stop()
  }

  /// The display shown changed its size before anything of it was placed: what is on its way to be placed no longer
  /// counts, and a wait under way goes on.
  package func supersede() {
    turn &+= 1
  }

  /// Waits for the other Mac to start the picture of the display shown.
  package func awaitStart() {
    awaited = .start
    wait()
  }

  /// The other Mac started a picture of a display other than the one shown: nothing of the one shown on its way counts,
  /// and its start is waited for, a wait for it under way going on as it was, as the other Mac may offer the display
  /// before again and again.
  package func startedElsewhere() {
    turn &+= 1
    if case .start = awaited {
      return
    }
    awaitStart()
  }

  /// Waits for pictures of the generation just placed to take the place of what stands for the picture before.
  ///
  /// - Parameters:
  ///   - generation: The generation.
  ///   - bar: The coarsest encoding that may take the still's place (``StillSwap/bar(over:detail:)``); nil for any.
  ///   - stale: The last frame of it that doesn't count when drawn again, nor does any before it; nil for none.
  ///   - shown: Told once one takes its place, with whether it fades in.
  package func awaitPictures(
    of generation: UInt32,
    bar: UInt8?,
    stale: UInt32? = nil,
    shown: @escaping (_ fades: Bool) -> Void
  ) {
    turn &+= 1
    let turn = turn
    awaited = .pictures(of: generation)
    drawn.await(generation, bar: bar, stale: stale) { [weak self] in
      guard let self, self.turn == turn else {
        return
      }
      answered()
      hold.start(for: sharper) { [drawn] in
        drawn.enough(generation)?()
      }
    } drawn: { [weak self] fades in
      guard let self, self.turn == turn else {
        return
      }
      answered()
      hold.stop()
      shown(fades)
    }
    wait()
  }

  /// The wait under way for a start or a first picture starts over with every try.
  ///
  /// - Parameter forStart: Whether a start is waited for where nothing was yet, as the person asked for the picture.
  package func startOver(forStart: Bool = false) {
    switch awaited {
    case .start:
      wait()
    case .pictures(let generation):
      if drawn.awaitsFirst(of: generation) {
        wait()
      }
    case nil:
      if forStart {
        awaitStart()
      }
    }
  }

  private func wait(tries: Int = PictureWaits.tries) {
    hold.start(for: first) { [weak self] in
      self?.waited(tries: tries)
    }
  }

  // A wait ended: unless its picture drew, it starts over, with one try fewer once the other Mac was asked again.
  private func waited(tries: Int) {
    if case .pictures(let generation) = awaited, !drawn.awaitsFirst(of: generation) {
      return
    }
    if isHeld() {
      wait(tries: tries)
    } else if tries > 0 {
      Log.picture.notice("No picture drew in time: asked for it again")
      ask()
      wait(tries: tries - 1)
    } else {
      Log.picture.notice("No picture drew after asking again: the visit says so")
      lost()
    }
  }
}
