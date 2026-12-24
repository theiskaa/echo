import Foundation

/// The permission guide's words.
enum GuideWords {
  static func label(_ number: Int, _ count: Int) -> String {
    String(
      localized: "\(number) of \(count)",
      comment: "Permission guide: over its title, which permission this is among those this place needs"
    )
  }

  static func turnOn(_ name: String) -> String {
    String(
      localized: "Turn on \(name)",
      comment: "Permission guide: the title, with the permission's name in System Settings"
    )
  }

  static let dragHelp = String(
    localized: "Drag Echo into the list in System Settings",
    comment: "Permission guide: Echo's icon's tooltip, and the drag step as VoiceOver reads it"
  )
  static let dragHelpTop = String(
    localized: "Drag Echo into the top list in System Settings",
    comment: "Permission guide: Screen Recording's drag step as VoiceOver reads it; its page has a second list"
  )
  static let iconName = String(localized: "Echo", comment: "Permission guide: Echo's icon, as VoiceOver names it")
  static let stepDrag = String(
    localized: "Drag this into the list",
    comment: "Permission guide: a step, over Echo's icon; the list is in System Settings"
  )
  static let stepDragTop = String(
    localized: "Drag this into the top list",
    comment: "Permission guide: a step, over Echo's icon, for Screen Recording, whose page has a second list under it"
  )
  static let orPlus = String(
    localized: "or click + there and choose Echo",
    comment: "Permission guide: under Echo's icon in the drag step, the other way; + is under the list"
  )
  static let stepSwitchAccessibility = String(
    localized: "Make sure Echo's switch is on",
    comment: "Permission guide: a step, for Accessibility, which macOS turns on as Echo is added"
  )
  static let stepSwitch = String(localized: "Turn on Echo's switch", comment: "Permission guide: a step")
  static let password = String(
    localized: "macOS may ask for your password.",
    comment: "Permission guide: under the switch step"
  )
  static let stepQuitReopen = String(
    localized: "Click Quit & Reopen",
    comment: "Permission guide: a step, the button in macOS's sheet"
  )
  static let quitReopenDetail = String(
    localized: "Echo opens again and picks up here.",
    comment: "Permission guide: under the Quit & Reopen step"
  )
  static let listed = String(
    localized: "Echo is already in the list?",
    comment: "Permission guide: under the steps, shows the steps that remove Echo from the list and add it again"
  )
  static let staleTitle = String(
    localized: "Echo is listed, but still off",
    comment: "Permission guide: Echo's entry in the list doesn't count"
  )
  static let staleLine = String(
    localized: "An older copy of Echo may have left it there.",
    comment: "Permission guide: under the title, when Echo's entry doesn't count"
  )
  static let stepRemove = String(
    localized: "Select Echo in the list and click −",
    comment: "Permission guide: a step, removing the old entry"
  )
  static let stepAddAgain = String(
    localized: "Drag this in again",
    comment: "Permission guide: a step, over Echo's icon, once the old entry is gone"
  )
  static let waiting = String(
    localized: "Waiting for you…",
    comment: "Permission guide: the status while the person acts in System Settings"
  )

  static func isOn(_ name: String) -> String {
    String(
      localized: "\(name) is on.",
      comment: "Permission guide: the status once a permission is on, with its name in System Settings"
    )
  }

  static let allSet = String(localized: "All set.", comment: "Permission guide: every permission is on")
  static let close = String(localized: "Close", comment: "Permission guide: closes it")
  static let moveFirst = String(
    localized: "Quit Echo and move it to Applications",
    comment: "Permission guide: the title while Echo runs from where macOS moves a downloaded app"
  )
  static let thenOpen = String(
    localized: "Then open it from there.",
    comment: "Permission guide: under Quit Echo and move it to Applications"
  )

  static func step(_ number: Int, _ state: String, _ text: String) -> String {
    String(
      localized: "Step \(number), \(state), \(text)",
      comment: "Permission guide: a step as VoiceOver reads it, such as Step 1, done, Click Quit & Reopen"
    )
  }

  static let stepDone = String(localized: "done", comment: "Permission guide: a step, as VoiceOver reads it")
  static let stepNow = String(localized: "now", comment: "Permission guide: the step to do now, as VoiceOver reads it")
  static let stepLater = String(localized: "later", comment: "Permission guide: a step after, as VoiceOver reads it")
}
