import EchoFront
import EchoUI

/// The control note over the pane's picture: when it starts showing (``ControlNoteRule``), and the moment it holds
/// before it fades.
final class PaneNote {
  private var rule = ControlNoteRule()
  private var holds = false
  private let hold: Hold
  private let faded: () -> Void

  /// Creates the note, not showing.
  ///
  /// - Parameters:
  ///   - hold: Waits out the moment the note holds.
  ///   - faded: Called once the note's moment has passed, so the pane draws again without it.
  init(hold: Hold, faded: @escaping () -> Void) {
    self.hold = hold
    self.faded = faded
  }

  /// A new visit begins: no note shows, and one shows again the first time control begins.
  func newVisit() {
    rule.newVisit()
    holds = false
  }

  /// The visit's picture went, as the visit ended: the note's moment ends with it, telling nobody, and control begins
  /// afresh once a picture draws again.
  func pictureGone() {
    rule.pictureGone()
    hold.stop()
  }

  /// The visit as the pane draws it now: the note starts its moment when it is due.
  ///
  /// - Parameters:
  ///   - chrome: The visit as drawn.
  ///   - hasScreen: Whether the picture has the screen.
  /// - Returns: Whether the note shows over it.
  func shows(over chrome: ViewerChromeState, hasScreen: Bool) -> Bool {
    if rule.drawn(chrome, hasScreen: hasScreen) {
      holds = true
      // A new note takes the place of the last one's moment.
      hold.start(for: Motion.noteHold) { [weak self] in
        self?.holds = false
        self?.faded()
      }
    }
    return holds && ControlNoteRule.shows(chrome)
  }
}
