import EchoFront
import Foundation

/// The introduction's words that only the Mac says.
enum MacIntroductionWords {
  static let welcomeLine = String(
    localized: "See and use your other Macs from this one, and this one from your iPhone, iPad and other Macs.",
    comment: "The introduction on the Mac: under Get Started with Echo"
  )

  static let useTitle = String(
    localized: "How will you use this Mac?",
    comment: "The introduction on the Mac: the title over two choices, Share this Mac and Only see other Macs"
  )
  static let useLine = String(
    localized: "You can change this later in Settings.",
    comment: "The introduction on the Mac: under How will you use this Mac?"
  )
  static let shareDetail = String(
    localized: "Your other devices can see and use it, and it can open your other Macs.",
    comment: "The introduction on the Mac: under the choice Share this Mac"
  )
  static let see = String(
    localized: "Only see other Macs",
    comment: "The introduction on the Mac: the other choice beside Share this Mac"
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
    localized: "macOS asks you to turn these on yourself. Echo waits here.",
    comment: "The introduction on a shared Mac: under Let your devices in; these are two permissions"
  )
  static let closesAndOpens = String(
    localized: "Echo closes and opens again.",
    comment: "The introduction on a shared Mac: under Screen Recording while it is off, what turning it on does"
  )
  static let whileLocked = String(
    localized: "While this Mac is locked, only devices you let unlock it can use it. While it's asleep, none can.",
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
  static let pairOnce = String(
    localized: "You pair each one once. After that it's remembered.",
    comment: "The introduction on the Mac: under the last page's title; each one is a device"
  )
  static let addAnother = String(
    localized: "Add another now, or any time from the sidebar.",
    comment: "The introduction on the Mac: under the last page's title, once a device is paired"
  )
  static let phone = String(
    localized: "iPhone or iPad",
    comment: "The introduction on a shared Mac: the title of the card that shows a code to pair one"
  )
  static let phoneDetail = String(
    localized: "Scan a code with Echo on it.",
    comment: "The introduction on a shared Mac: under iPhone or iPad; Show Code is under it"
  )
  static let canOpenThisMac = String(
    localized: "Can open this Mac",
    comment:
      "The introduction on a shared Mac: under the name of a Mac allowed to open this one, not yet paired from here"
  )
  static let paired = String(
    localized: "Paired",
    comment: "The introduction on the Mac: under the name of a Mac this one opens, beside a tick"
  )
  static let notHere = String(
    localized: "Not here? In Echo on the other Mac, turn on \(SettingLabelWords.shareThisMac).",
    comment:
      "The introduction on the Mac: under the Macs found, when the one wanted isn't among them; beside Look Again"
  )
  static let looking = String(
    localized: "Looking for your Macs",
    comment: "The introduction on the Mac: while no Mac is found yet, beside a spinner"
  )
  static let lookingDetail = String(
    localized: "On the other Mac, open Echo and turn on \(SettingLabelWords.shareThisMac).",
    comment: "The introduction on the Mac: under Looking for your Macs"
  )
  static let cantLook = String(
    localized: "Echo can't look around",
    comment: "The introduction on the Mac: Local Network is off for Echo, and no Mac is found"
  )
  static let cantLookDetail = String(
    localized: "Turn on Echo in System Settings, Privacy & Security, Local Network.",
    comment: "The introduction on the Mac: under Echo can't look around"
  )
  static let cantLookInALine = String(
    localized: "Echo can't look around. Turn it on in System Settings, Privacy & Security, Local Network.",
    comment: "The introduction on the Mac: under the Macs listed, while Local Network is off for Echo"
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
  static let cantLookHereInALine = String(
    localized: "Echo can't look on this network. Turn it on in System Settings, Privacy & Security, Local Network.",
    comment: "The introduction on the Mac: under the Macs listed, while Local Network is off but Tailscale is asked"
  )
  static let elsewhere = String(
    localized: "On another network? Use Tailscale on both, with the same account.",
    comment: "The introduction on the Mac: last under the Macs; Get Tailscale or Open Tailscale is beside it"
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
      "The introduction on a shared Mac: a small line under the last page, where to get Echo for the other device"
  )

  static let finish = String(
    localized: "Finish setting up",
    comment: "The main window's sidebar, after Skip for now: opens the introduction again"
  )
  static let notShared = String(
    localized: "This Mac isn't shared yet",
    comment: "The main window's sidebar: under Finish setting up"
  )
}
