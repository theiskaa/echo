import EchoUI
import Foundation

/// The words of the editor of a Mac's name and icon, and of the pencil and the button that open it.
package enum MacEditorWords {
  /// The pencil beside a Mac's name on its page, and on the Mac the item of its row's right-click menu that opens the
  /// editor.
  package static let editLook = String(
    localized: "Edit Name and Icon…",
    comment: "A Mac's row, right-click, and the pencil on its page: open the name and icon editor"
  )
  /// The button that opens the editor: on this Mac's panel in the Mac's Settings, and on a Mac's page in Settings on
  /// iOS.
  package static let edit = String(
    localized: "Edit…",
    comment: "Settings, beside a Mac's name: opens the name and icon editor"
  )
  /// What VoiceOver calls the name's field.
  package static let name = String(
    localized: "Name",
    comment: "Name and icon editor: what VoiceOver calls the name's field"
  )
  /// What VoiceOver calls the icons.
  package static let icon = String(localized: "Icon", comment: "Name and icon editor: what VoiceOver calls the icons")
  /// The button that gives back the Mac's own name and icon.
  package static let reset = String(
    localized: "Reset",
    comment: "Name and icon editor: button that gives back the Mac's own name and icon"
  )
  /// The button that puts back what was there.
  package static let cancel = String(localized: "Cancel", comment: "Name and icon editor: button")
  /// The button that keeps what shows.
  package static let save = String(localized: "Save", comment: "Name and icon editor: button")
  /// Under this Mac's name.
  package static let othersSee = String(
    localized: "Other Macs see this name.",
    comment: "Name and icon editor, for this Mac: under the name"
  )

  /// Under another Mac's name: only the device the person is at uses it.
  ///
  /// - Parameter here: That device.
  /// - Returns: The line.
  static func onlyHere(_ here: Here) -> String {
    switch here {
    case .mac:
      String(
        localized: "Only this Mac uses this name.",
        comment: "Name and icon editor, for another Mac: under the name"
      )
    case .iPad:
      String(
        localized: "Only this iPad uses this name.",
        comment: "Name and icon editor, for a Mac: under the name, which only the device in hand uses"
      )
    case .iPhone:
      String(
        localized: "Only this iPhone uses this name.",
        comment: "Name and icon editor on an iPhone, for a Mac: under the name, which only the iPhone uses"
      )
    }
  }

  /// What VoiceOver and the pointer's help call an icon.
  ///
  /// - Returns: Its name.
  package static func icon(_ icon: MacIcon) -> String {
    switch icon {
    case .laptop: String(localized: "Laptop", comment: "Name and icon editor: an icon")
    case .macBook: String(localized: "MacBook", comment: "Name and icon editor: an icon, the MacBook with a notch")
    case .iMac: String(localized: "iMac", comment: "Name and icon editor: an icon")
    case .macMini: String(localized: "Mac mini", comment: "Name and icon editor: an icon")
    case .macStudio: String(localized: "Mac Studio", comment: "Name and icon editor: an icon")
    case .macPro: String(localized: "Mac Pro", comment: "Name and icon editor: an icon")
    case .display: String(localized: "Display", comment: "Name and icon editor: an icon")
    case .iPad: String(localized: "iPad", comment: "An iPad's icon, which the name and icon editor never offers")
    case .iPhone: String(localized: "iPhone", comment: "An iPhone's icon, which the name and icon editor never offers")
    }
  }
}
