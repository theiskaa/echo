import EchoFront
import Foundation

/// The introduction's words that only the Mac says.
enum MacIntroductionWords {
  static let welcomeLine = String(
    localized: "See and use your Macs from wherever you are.",
    comment: "The introduction on the Mac: under Welcome to Echo"
  )

  static func step(_ present: Int, of count: Int) -> String {
    String(
      localized: "Step \(present) of \(count)",
      comment: "The introduction on the Mac: the marks at the window's foot, as VoiceOver reads them"
    )
  }

  static let useTitle = String(
    localized: "How will you use this Mac?",
    comment: "The introduction on the Mac: the title over two choices, Share this Mac and Only see other Macs"
  )
  static let useLine = String(
    localized: "You can change this any time in Settings.",
    comment: "The introduction on the Mac: under How will you use this Mac?"
  )
  static let shareDetail = String(
    localized: "See and use it from your other devices, and open your other Macs from here.",
    comment: "The introduction on the Mac: under the choice Share this Mac"
  )
  static let see = String(
    localized: "Only see other Macs",
    comment: "The introduction on the Mac: the other choice, under Share this Mac"
  )
  static let seeDetail = String(
    localized: "Open them from here. Nothing on this Mac is shared.",
    comment: "The introduction on the Mac: under the choice Only see other Macs"
  )

  static let allowTitle = String(
    localized: "Let your devices in",
    comment: "The introduction on a shared Mac: the title over Accessibility and Screen Recording"
  )
  static let allowLine = String(
    localized: "macOS asks you to turn two things on yourself. Echo waits here.",
    comment: "The introduction on a shared Mac: under Let your devices in, with neither permission on yet"
  )
  static let oneToGo = String(
    localized: "One to go.",
    comment: "The introduction on a shared Mac: under Let your devices in, with one permission on and one still off"
  )
  static let bothOn = String(
    localized: "Both are on. Your devices can see and use this Mac.",
    comment: "The introduction on a shared Mac: under Let your devices in, with both permissions on"
  )
  static let bothOnAlone = String(
    localized: "Both are on.",
    comment: "The introduction on a shared Mac: the same line while sharing hasn't started yet, or couldn't"
  )
  static let allowAccessibility = String(
    localized: "Allow Accessibility…",
    comment: "The introduction on the Mac: the main button while Accessibility is the permission to turn on"
  )
  static let allowDeviceControl = String(
    localized: "Allow Device Control…",
    comment: "The introduction on the Mac: the same button from macOS 27, which names it Device Control and Data Access"
  )
  static let allowScreenRecording = String(
    localized: "Allow Screen Recording…",
    comment:
      "The introduction on a shared Mac: the main button while Screen & System Audio Recording is to be turned on"
  )
  static let allowed = String(
    localized: "Allowed",
    comment: "The introduction on the Mac: at the end of the row of a permission that is on, after a tick"
  )
  static let nextUp = String(
    localized: "Next",
    comment: "The introduction on a shared Mac: at the end of the row of a permission whose turn hasn't come"
  )
  static let waiting = String(
    localized: "Waiting for you in System Settings…",
    comment: "The introduction on the Mac: under a permission asked for, while it is still off"
  )
  static let othersSee = String(
    localized: "So they can see this screen. Echo closes and opens again, back on this page.",
    comment: "The introduction on a shared Mac: under Screen Recording; they are the devices the row over it speaks of"
  )
  static let othersSeeNow = String(
    localized: "So they can see this screen.",
    comment: "The introduction on a shared Mac: the same line once Screen Recording is on"
  )
  static let whileLocked = String(
    localized: "While this Mac is locked, only devices you let unlock it can use it.",
    comment: "The introduction on a shared Mac: a small line under the permissions"
  )
  static let isBack = String(
    localized: "Echo is back, right where you left it.",
    comment: "The introduction on a shared Mac: a small line under the permissions, once Echo reopened for one"
  )
  static let shortcutsTitle = String(
    localized: "Send your shortcuts along",
    comment: "The introduction on a Mac that isn't shared: the title over Accessibility"
  )
  static let shortcutsLine = String(
    localized: "macOS asks you to turn this on yourself. Echo waits here.",
    comment: "The introduction on a Mac that isn't shared: under Send your shortcuts along; this is one permission"
  )
  static let shortcutsOn = String(
    localized: "It's on. Your shortcuts go to your other Macs.",
    comment: "The introduction on a Mac that isn't shared: under Send your shortcuts along, once Accessibility is on"
  )
  static let laterInSettings = String(
    localized: "You can turn this on later in Settings.",
    comment: "The introduction on a Mac that isn't shared: a small line under Accessibility while it is off"
  )

  static let addDevices = String(
    localized: "Add your other devices",
    comment: "The introduction on a shared Mac: the last page's title"
  )
  static let addMacs = String(
    localized: "Add your other Macs",
    comment: "The introduction on a Mac that isn't shared: the last page's title"
  )
  static let pairOne = String(
    localized: "Pair one now, or later from Echo's window.",
    comment: "The introduction on the Mac: under the last page's title; one is a device"
  )
  static let addAnother = String(
    localized: "Paired. Add another, or you're done.",
    comment: "The introduction on the Mac: under the last page's title, once a device is paired"
  )
  static let heading = String(
    localized: "Nearby Macs",
    comment: "The introduction on the Mac: over the Macs on its last page; Looking… or Look Again is beside it"
  )
  static let phone = String(
    localized: "iPhone or iPad",
    comment: "The introduction on a shared Mac: over the row that shows a code to pair one"
  )
  static let scan = String(
    localized: "Scan a code with Echo on it",
    comment: "The introduction on a shared Mac: under iPhone or iPad; Show Code is beside it"
  )

  static func joined(_ name: String) -> String {
    String(
      localized: "\(name) is paired",
      comment: "The introduction on a shared Mac: under Scan a code with Echo on it; the name is an iPhone's or iPad's"
    )
  }

  static let canOpenThisMac = String(
    localized: "Can open this Mac",
    comment:
      "The introduction on a shared Mac: under the name of a Mac allowed to open this one, not yet paired from here"
  )
  static let paired = String(
    localized: "Paired",
    comment: "The introduction on the Mac: at the end of the row of a Mac this one opens, after a tick"
  )
  static let opensHere = String(
    localized: "Opens from this Mac.",
    comment: "The introduction on the Mac: under the name of a Mac this one opens, which can't open this one"
  )
  static let opensBoth = String(
    localized: "Opens from this Mac, and this Mac from it.",
    comment: "The introduction on a shared Mac: under the name of a Mac this one opens, which can open this one too"
  )
  static let looking = String(
    localized: "Looking for your Macs",
    comment: "The introduction on the Mac: while no Mac is found yet, beside a spinner"
  )
  static let lookingDetail = String(
    localized: "On the other Mac, open Echo and turn on \(SettingLabelWords.shareThisMac).",
    comment: "The introduction on the Mac: under Looking for your Macs"
  )
  static let cantLookDetail = String(
    localized: "Turn on Echo in System Settings, Privacy & Security, Local Network.",
    comment: "The introduction on the Mac: under Echo can't look around"
  )
  static let cantLookHere = String(
    localized: "Echo can't look on this network",
    comment: "The introduction on the Mac: Local Network is off for Echo, and Tailscale found no Mac either"
  )
  static let cantLookHereDetail = String(
    localized:
      "Turn on Echo in System Settings, Privacy & Security, Local Network. Macs on Tailscale still show here.",
    comment: "The introduction on the Mac: under Echo can't look on this network"
  )
  static let otherWays = String(
    localized: "Other ways to add a device",
    comment: "The introduction on the Mac: quiet words under the devices, which open to Tailscale and where to get Echo"
  )
  static let elsewhere = String(
    localized: "On another network?",
    comment: "The introduction on the Mac: a row for a Mac on another network"
  )
  static let elsewhereDetail = String(
    localized: "Use Tailscale on both, with the same account.",
    comment: "The introduction on the Mac: under On another network?; Get Tailscale or Open Tailscale is beside it"
  )
  static let getTailscale = String(
    localized: "Get Tailscale",
    comment: "The introduction on the Mac: opens Tailscale's download page"
  )
  static let openTailscale = String(
    localized: "Open Tailscale",
    comment: "The introduction on the Mac: opens the Tailscale app, where the person signs in"
  )
  // The iPhone and iPad app is an invited beta: once it can be downloaded there, ``IntroductionWords/getEcho`` says it
  // all.
  static let getEchoOrBeta = String(
    localized: "No Echo there yet? Get it for a Mac, or ask for the iPhone and iPad beta, at echotail.net.",
    comment:
      "The introduction on a shared Mac: under Other ways to add a device, where to get Echo for the other device"
  )

  static let finish = String(
    localized: "Finish setting up",
    comment: "The main window's sidebar, after Not Now on the welcome: opens the introduction again"
  )
  static let notShared = String(
    localized: "This Mac isn't shared yet",
    comment: "The main window's sidebar: under Finish setting up"
  )
}
