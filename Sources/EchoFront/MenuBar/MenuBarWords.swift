import Foundation

/// The words of the menu bar's items that Echo shows on a Mac and on iOS alike.
package enum MenuBarWords {
  package static let view = String(localized: "View", comment: "Main menu")
  package static let settings = String(
    localized: "Settings…",
    comment: "Main menu: Echo, and the panel: opens Settings"
  )
  package static let stats = String(
    localized: "Show Stats",
    comment: "Main menu: View, shows the stats over the picture"
  )
  package static let hideStats = String(localized: "Hide Stats", comment: "Main menu: View, hides the stats")
  package static func statsTitle(shown: Bool) -> String {
    shown ? hideStats : stats
  }

  package static let hearSound = String(
    localized: "Hear Sound",
    comment: "Main menu: View, plays the other Mac's sound here; greyed out while no Mac's sound can be heard"
  )

  package static let takeControl = String(
    localized: "Take Control",
    comment: "Main menu: View, the control shortcut while watching"
  )
  package static let giveBack = String(
    localized: "Give Back Control",
    comment: "Main menu: View, the control shortcut while controlling"
  )
  package static let zoomIn = String(
    localized: "Zoom In",
    comment: "Main menu: View, ⌘+, and VoiceOver on iOS: zooms the picture a step closer"
  )
  package static let zoomOut = String(
    localized: "Zoom Out",
    comment: "Main menu: View, ⌘-, and VoiceOver on iOS: zooms the picture a step back"
  )
  package static let fit = String(localized: "Fit", comment: "Main menu: View, ⌘0")
  package static let actualSize = String(localized: "Actual Size", comment: "Main menu: View, ⌘1")
}
