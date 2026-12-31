import Foundation

/// The words of the card of the Mac's windows and of the button that opens it.
package enum WindowCardWords {
  package static let title = String(
    localized: "Windows",
    comment: "Mac's windows on a card: its title, and the bar's button that opens it"
  )
  package static let menu = String(
    localized: "How Windows Show",
    comment: "Mac's windows on a card: the name of the menu on it, for VoiceOver"
  )
  package static let pictures = String(
    localized: "Pictures",
    comment: "Mac's windows on a card, its menu: shows each window's picture, two to a line"
  )
  package static let largePictures = String(
    localized: "Large Pictures",
    comment: "Mac's windows on a card, its menu: shows each window's picture, one to a line"
  )
  package static let names = String(
    localized: "Names",
    comment: "Mac's windows on a card, its menu: shows each window's app icon and name, without a picture"
  )
  package static let zoom = String(
    localized: "Zoom to Window",
    comment: "Mac's windows on a card, its menu: whether the picture zooms to a window as it is tapped"
  )
  package static let close = String(
    localized: "Close",
    comment: "Mac's windows on a card: closes the card"
  )

  package static func empty(_ mac: String) -> String {
    String(
      localized: "\(mac) has no windows open.",
      comment: "Mac's windows on a card: in the windows' place, by the Mac's name"
    )
  }

  package static func noOther(_ mac: String) -> String {
    String(
      localized: "\(mac) has no other window open.",
      comment: "Viewer: Last Window found no window behind the front one, by the Mac's name"
    )
  }

  package static func silent(_ mac: String) -> String {
    String(
      localized: "No windows came from \(mac). It may need a newer Echo.",
      comment: "Mac's windows on a card: in the windows' place, once the Mac named said nothing for a moment"
    )
  }
}
