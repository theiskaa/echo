import EchoUI
import Foundation

/// What an ask from outside the window to show a Mac comes to. It waits for the scene to be active, so the scene's own
/// step for a visit it paused comes first (``SceneRule``), and for the paired Macs to be read. Then the Mac is opened
/// whatever the last look said of it, as that look is stale by the time an ask comes and the dial itself says what is
/// wrong. An ask never ends a visit: the visit under way is shown when it is the Mac asked for or the ask is for the
/// Mac opened last, and another Mac's page shows in its place otherwise. A Mac that isn't paired opens nothing. Pure.
nonisolated enum GlanceRule {
  /// The step for an ask.
  ///
  /// - Parameters:
  ///   - ask: The ask.
  ///   - sceneActive: Whether the scene is active, its step for a visit it paused taken.
  ///   - paired: The paired Macs' ids, in the order they were paired; nil until they are read.
  ///   - lastOpened: When each Mac was last opened, by its id.
  ///   - visiting: The Mac of the visit under way, shown and not ended, by its id; nil with none.
  ///   - left: The visit the stage left as the scene went to the background, if it is still kept.
  ///   - now: Now.
  /// - Returns: What the window does.
  static func step(
    for ask: GlanceAsk,
    sceneActive: Bool,
    paired: [String]?,
    lastOpened: [String: Date],
    visiting: String?,
    left: StageLeft?,
    now: Date
  ) -> GlanceStep {
    guard sceneActive, let paired else {
      return .wait
    }
    let choiceID: String
    switch ask {
    case .recent:
      // A Mac being opened or paired for the first time isn't yet the one opened last, and is never dropped for it.
      guard visiting == nil else {
        return .show
      }
      guard let recent = GlanceList.recent(of: paired, lastOpened: lastOpened) else {
        return .add
      }
      choiceID = recent
    case .mac(let asked):
      choiceID = asked
    }
    guard paired.contains(choiceID) else {
      // With no Mac paired and none being paired, the home would say only that there are none, as where leaving a
      // visit lands has it.
      return paired.isEmpty && visiting == nil ? .add : .home
    }
    guard let visiting else {
      let dials = left.map { $0.choiceID == choiceID && SceneRule.dials(leftAt: $0.at, now: now) } ?? false
      return .open(choiceID: choiceID, scale: dials ? left?.scale : nil)
    }
    return visiting == choiceID ? .show : .page(choiceID: choiceID)
  }
}
