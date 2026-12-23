import Foundation

/// The introduction's words that the Mac and iOS say alike.
package enum IntroductionWords {
  package static let welcome = String(
    localized: "Get Started with Echo",
    comment: "The introduction: the first page's title"
  )
  package static let getStarted = String(
    localized: "Get Started",
    comment: "The introduction: the first page's button"
  )
  package static let skip = String(
    localized: "Skip for now",
    comment: "The introduction: under Get Started, leaves it for Echo itself"
  )
  package static let next = String(
    localized: "Continue",
    comment: "The introduction: a page's button, to the next page"
  )
  package static let notNow = String(
    localized: "Not Now",
    comment: "The introduction: a page's button, goes on without doing what the page asks"
  )
  package static let done = String(localized: "Done", comment: "The introduction: the last page's button")
  package static let back = String(
    localized: "Back",
    comment: "The introduction: the round button at a page's corner, as VoiceOver calls it"
  )
  package static let pair = String(localized: "Pair", comment: "The introduction: the button of a Mac found")
  package static let cantLook = String(
    localized: "Echo can't look around",
    comment: "The introduction: Local Network is off for Echo, and no Mac is found"
  )
  package static let getEcho = String(
    localized: "No Echo there yet? It's at echotail.net.",
    comment: "The introduction: a small line, where to get Echo for the other device"
  )
}
