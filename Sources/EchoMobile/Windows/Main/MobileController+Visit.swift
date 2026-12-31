import EchoFront
import EchoUI

/// A visit under way, or how it ended: what the person asks of it from its page, its bar and its menus.
extension MobileController {
  /// Does what the person asked of the visit; what the window has no part in goes to the visit alone.
  ///
  /// - Parameter event: What they did.
  func answer(_ event: ViewerEvent) {
    switch event {
    case .scale(let scale) where stage != nil:
      // Fit or 100% from any zoom: the stage zooms there, and tells the visit as the window's controls name it.
      stage?.pane.ask(scale)
    case .wantSound where talks:
      // The Mac's sound would be heard as words.
      break
    case .scanAgain:
      send(.main(.viewer(.leave)))
      scan.open()
    case .openSystemSettings:
      openSettings()
    case .again where typedUnanswered:
      // Tailscale may be on by now, or the Mac heard on this network, so the name typed may lead elsewhere.
      pairTyped()
    default:
      if event == .again || event == .pairAgain, visit?.shown?.ended == true {
        navigation.startsAgain()
      }
      if event == .control || event == .toggleControl {
        uncoverToControl()
      }
      if case .showDisplay = event, let pane = stage?.pane, pane.chosenWindow?.isReached == false {
        // A window waited for on a display that never came on isn't gone to there; a window opened with this display is
        // chosen after it.
        pane.leaveWindow()
      }
      // No look starts by itself as the visit is changed, so the Macs still read as they did before it; only a list of
      // a tailnet's Macs heard during it starts one.
      let wasShown = visit?.shown != nil
      slidingAway {
        visit?.send(event)
        if wasShown, visit?.shown == nil {
          visitLeft()
        }
      }
    }
  }

  // Control asked for while watching, from the card, the bar or the menu, puts away the list of Macs over the picture
  // first, so the picture takes the person's input as the bar and the ring say it does.
  func uncoverToControl() {
    if visit?.shown?.chrome.chosen == .watching {
      uncover()
    }
  }

  // The visit was left: the window lands, and the Macs are looked for, as no look started by itself during it.
  func visitLeft() {
    fullScreen.leave()
    navigation.left()
    lookForMacs(asked: false)
  }
}
