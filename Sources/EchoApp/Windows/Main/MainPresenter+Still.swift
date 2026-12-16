import EchoFront
import EchoUI

extension MainPresenter {
  /// What the open Mac's still does, by the rule the home's card on iOS follows (``HomeLive``): one made now and each
  /// second while the window is on screen and shows the open Mac's page with its still, three times slower while
  /// this Mac saves energy; the last one kept, with none made, while the page or the window is out of sight; and none
  /// from the visit's end, or while it has no picture.
  ///
  /// - Parameters:
  ///   - state: What the window draws.
  ///   - visit: The visit open, if any.
  ///   - isVisible: Whether any of the window is on screen.
  /// - Returns: What the still does.
  static func still(_ state: MainState, visit: VisitShown?, isVisible: Bool) -> HomeLive.Still {
    let pageShowsStill =
      if case .mac(let page) = state.stage {
        page.showsStill
      } else {
        false
      }
    return HomeLive(
      cardInSight: pageShowsStill,
      sceneActive: isVisible,
      covered: state.prompt != nil,
      picture: HomeLive.picture(of: visit),
      saving: visit?.chrome.saving != nil
    )
    .still
  }
}
