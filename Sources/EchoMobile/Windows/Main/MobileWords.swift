import EchoFront
import EchoUI
import Foundation

/// The words of the window on iOS. A Mac's row and page say what the Mac's window says (``MacWords``).
enum MobileWords {
  static let iPad = String(localized: "iPad", comment: "iPad: what the Macs call this iPad until it is named")
  static let iPhone = String(localized: "iPhone", comment: "iPhone: what the Macs call this iPhone until it is named")
  static let rename = String(
    localized: "Rename…",
    comment:
      "iPad: in a paired Mac's menu on the home and at the foot of its page; opens the editor of its name and icon"
  )
  static let lastOpened = String(
    localized: "Last opened",
    comment: "A paired Mac's page on iOS: before when it was last opened from this device"
  )
  static let getEcho = String(
    localized: "Echo needs to be open on your Mac too. Get it at echotail.net.",
    comment: "iPad: on the page for adding a Mac, above Share"
  )
  static let share = String(
    localized: "Share",
    comment: "iPad: shares where Echo for the Mac is downloaded, to send it to the Mac"
  )
  static let pairNearby = String(
    localized: "Pair while you're near your Mac: someone at it needs to click Allow.",
    comment: "Add a Mac: under the Macs found on this network"
  )
  static let pair = String(localized: "Pair", comment: "iPad: pairs with a Mac found on this network")
  static let noneNearby = String(
    localized: "Echo found no Macs on this network. If Local Network is off for Echo, turn it on in Settings.",
    comment: "iPad: on the page for adding a Mac, above Open Settings, once a look found no Mac on this network"
  )
  static let openSettings = String(
    localized: "Open Settings",
    comment: "iPad: opens Echo's page in the iPad's Settings, where Local Network is turned on"
  )
  static let noNewMacs = String(
    localized: "No new Macs on this network. Your Macs are in the sidebar.",
    comment: "Add a Mac: a look ended and found only Macs that are already paired"
  )
  static let overTailscale = String(
    localized: "Over Tailscale",
    comment: "Add a Mac: the heading over the field for a Mac's Tailscale name"
  )

  /// Under the field for a Mac's Tailscale name or address: the system doesn't let Echo list the tailnet's Macs, as the
  /// Mac's own window does, so the person types one, or, where the device can scan, scans the code the Mac shows.
  static func typedHint(_ here: Here, scans: Bool) -> String {
    switch (here, scans) {
    case (.mac, false), (.iPad, false):
      String(
        localized: """
          iPadOS doesn't let Echo see the Macs on your tailnet. Type a Mac's Tailscale name, such as \
          studio.example.ts.net, or its address.
          """,
        comment: "Add a Mac on iPad: under the field for a Mac's Tailscale name or address and its Pair"
      )
    case (.iPhone, false):
      String(
        localized: """
          iOS doesn't let Echo see the Macs on your tailnet. Type a Mac's Tailscale name, such as \
          studio.example.ts.net, or its address.
          """,
        comment: "Add a Mac on iPhone: under the field for a Mac's Tailscale name or address and its Pair"
      )
    case (.mac, true), (.iPad, true):
      String(
        localized: """
          iPadOS doesn't let Echo see the Macs on your tailnet. Type a Mac's Tailscale name, such as \
          studio.example.ts.net, or its address, or scan the code Echo shows on it.
          """,
        comment: "Add a Mac on an iPad that can scan: under the field for a Mac's Tailscale name or address"
      )
    case (.iPhone, true):
      String(
        localized: """
          iOS doesn't let Echo see the Macs on your tailnet. Type a Mac's Tailscale name, such as \
          studio.example.ts.net, or its address, or scan the code Echo shows on it.
          """,
        comment: "Add a Mac on an iPhone that can scan: under the field for a Mac's Tailscale name or address"
      )
    }
  }

  static let scan = String(
    localized: "Scan",
    comment: "Add a Mac: the first section's title and its button, which opens the camera to scan a Mac's code"
  )
  static let scanCode = String(
    localized: "The code Echo shows on your Mac",
    comment: "Add a Mac: the row beside Scan, what the camera is pointed at"
  )
  static let scanFootnote = String(
    localized: "On your Mac, choose Pair iPhone or iPad in Echo's menu. Only a Mac you are at can be scanned.",
    comment: "Add a Mac: under Scan, where the Mac shows its code, and that a Mac somewhere else can't be scanned"
  )
  static let cameraDenied = String(
    localized: "Echo can't use the camera. Turn on Camera for Echo in Settings.",
    comment: "Add a Mac: in Scan's place once the person said no to the camera, above Open Settings"
  )

  static let cameraUnavailable = String(
    localized: "The camera can't scan right now. Pair your Mac from the list below, or type its Tailscale name.",
    comment: "Add a Mac: in Scan's place when the camera is allowed but the scanner couldn't start, or stopped"
  )

  static func cameraRestricted(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: "The camera is off on this iPad.",
        comment: "Add a Mac on iPad: in Scan's place where the iPad doesn't let its camera be used"
      )
    case .iPhone:
      String(
        localized: "The camera is off on this iPhone.",
        comment: "Add a Mac on iPhone: in Scan's place where the iPhone doesn't let its camera be used"
      )
    }
  }

  static let scanTitle = String(localized: "Scan the Code", comment: "The scan sheet's title")
  static let cancel = String(localized: "Cancel", comment: "The scan sheet: puts it away with nothing scanned")

  static func scanAim(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: "On your Mac, choose Pair iPhone or iPad in Echo's menu, then point this iPad at the code.",
        comment: "The scan sheet on iPad: under the camera, how to scan"
      )
    case .iPhone:
      String(
        localized: "On your Mac, choose Pair iPhone or iPad in Echo's menu, then point this iPhone at the code.",
        comment: "The scan sheet on iPhone: under the camera, how to scan"
      )
    }
  }

  static let notEchoCode = String(
    localized: "That isn't an Echo code.",
    comment: "The scan sheet: under the camera for a moment, after it read something that isn't a Mac's code"
  )
  static let newerCode = String(
    localized: "This code is from a newer Echo. Update Echo, then scan again.",
    comment: "The scan sheet: under the camera, after it read the code of a Mac whose Echo is newer"
  )
  static let yourMac = String(
    localized: "your Mac",
    comment: "What a Mac just scanned is called, in a sentence, when its code gave no name"
  )

  static func scanned(_ name: String) -> String {
    String(localized: "Scanned \(name).", comment: "VoiceOver: a Mac's code was read; the name is the Mac's")
  }
  static let typedPlaceholder = String(
    localized: "Name or address",
    comment: "iPad: in the field for a Mac's Tailscale name or address while nothing is typed"
  )
  static let addByName = String(
    localized: "Add by Name",
    comment: "iPad: under the note of a paired Mac with no Tailscale route kept; shows the page for adding a Mac"
  )
  static let cantStart = String(localized: "Echo can't start", comment: "iPad: the title when its key can't be read")

  static func keyUnreadable(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: "Echo couldn't read or make this iPad's key. Restart this iPad, then open Echo again.",
        comment: "iPad: what to do when its key can't be read"
      )
    case .iPhone:
      String(
        localized: "Echo couldn't read or make this iPhone's key. Restart this iPhone, then open Echo again.",
        comment: "iPhone: what to do when its key can't be read"
      )
    }
  }

  static let settings = String(localized: "Settings", comment: "iPad: the home's gear, which opens Settings")
  static let trackpadTipTitle = String(
    localized: "This is your trackpad",
    comment: "The card under the Mac's picture the first time the person controls it in Trackpad mode: its title"
  )
  static let trackpadTipWords = String(
    localized: """
      Slide a thumb here to move the pointer. Tap to click. Two fingers scroll, and a two-finger tap right-clicks.
      """,
    comment: "The trackpad's first-use card: what a thumb and two fingers do in the room around the Mac's picture"
  )
  static let trackpadTipNote = String(
    localized: "Slide to move the pointer. Tap to click.",
    comment: "The trackpad's first-use tip, short, over the Mac's picture where the room has no space for its card"
  )
  static let gotIt = String(
    localized: "Got It",
    comment: "The trackpad's first-use card: the button that puts it away for good"
  )

  static func yourMacSees(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: "Your Mac will see this iPad as",
        comment: "iPad: over the field for this iPad's name on the page for adding a Mac, until it first pairs"
      )
    case .iPhone:
      String(
        localized: "Your Mac will see this iPhone as",
        comment: "iPhone: over the field for this iPhone's name on the page for adding a Mac, until it first pairs"
      )
    }
  }

  static let zoomIn = String(localized: "Zoom In", comment: "VoiceOver: an action on the Mac's picture, a step closer")
  static let zoomOut = String(localized: "Zoom Out", comment: "VoiceOver: an action on the Mac's picture, a step back")

  static func zoomedTo(_ percent: Int) -> String {
    String(
      localized: "Zoomed to \(percent)%",
      comment: "VoiceOver: how large the Mac's picture shows, between Fit and its largest, in whole percents"
    )
  }

  /// What VoiceOver says of the stage: where the visit stands, then the zoom, "Fit", "100%" or "Zoomed to 62%".
  ///
  /// - Parameters:
  ///   - chrome: The visit as its window draws it.
  ///   - zoom: The zoom.
  ///   - fit: The picture's Fit as a zoom, once known.
  /// - Returns: What it says.
  static func stageValue(_ chrome: ViewerChromeState, zoom: StageZoom, fit: CGFloat?) -> String {
    let percent = Int(round(zoom.value(fit: fit ?? .zero) * whole))
    let said = zoom == .fit ? chrome.fit : percent == Int(whole) ? chrome.actual : zoomedTo(percent)
    return String(
      localized: "\(chrome.status), \(said)",
      comment: "VoiceOver: the Mac's picture's value, where the visit stands, then how large it shows"
    )
  }

  // A hundred percent.
  private static let whole: CGFloat = 100

  static func typingTo(_ name: String) -> String {
    String(
      localized: "Typing to \(name)",
      comment: "VoiceOver: what the on-screen keyboard types into while it is up; the name is the Mac's"
    )
  }

  static func trackpadHint(_ name: String) -> String {
    String(
      localized: "Move a finger to move \(name)'s pointer. Tap to click.",
      comment: "VoiceOver: the hint on the Mac's picture while the person controls it in Trackpad mode; the Mac's name"
    )
  }

  static func noRouteAway(_ name: String, scans: Bool) -> String {
    let name = name.inSentence
    guard scans else {
      return String(
        localized: """
          Away from its network, Echo reaches \(name) only over Tailscale. Turn on Tailscale on \(name), then open \
          it once from its network, or add it by its Tailscale name.
          """,
        comment: "iPad: under Open, on the page of a paired Mac out of reach with no Tailscale route kept"
      )
    }
    return String(
      localized: """
        Away from its network, Echo reaches \(name) only over Tailscale. Turn on Tailscale on \(name), then open it \
        once from its network, or add it by its Tailscale name or by scanning its code.
        """,
      comment: "A device that can scan: under Open, on the page of a paired Mac out of reach with no route kept"
    )
  }

  static func switchesApps(_ name: String) -> String {
    String(
      localized: "switches apps on \(name)",
      comment: "iPad: the line over the picture after ⌘Tab went to the iPad, after ⌥ ⇥; the name is the Mac's"
    )
  }

  static func opensSpotlight(_ name: String) -> String {
    String(
      localized: "opens Spotlight on \(name)",
      comment: "iPad: the line over the picture after ⌘Space went to the iPad, after ⌥ Space; the name is the Mac's"
    )
  }

  static func tapControl(_ name: String) -> String {
    String(
      localized: "Tap Control to use \(name)",
      comment: "Picture: the line at its foot after a touch on it while watching; the name is the Mac's"
    )
  }

  static func tapsGo(_ name: String) -> String {
    String(
      localized: "Your taps and typing go to \(name). Tap Watch to stop.",
      comment: "Picture: the note as control begins by touch, and how to stop; the name is the Mac's"
    )
  }

  static let gestureTip = String(
    localized: "Swipe three fingers to switch desktops, or up for Mission Control.",
    comment: "Picture: the tip shown once ever, the first time control begins by touch, just after the control note"
  )

  static func seesAs(_ name: String, here: Here) -> String {
    let name = name.inSentence
    return switch here {
    case .mac, .iPad:
      String(
        localized: "\(name) will see this iPad as",
        comment:
          "iPad: over the field for this iPad's name on a Mac's page, until it first pairs; the name is the Mac's"
      )
    case .iPhone:
      String(
        localized: "\(name) will see this iPhone as",
        comment:
          "iPhone: over the field for this iPhone's name on a Mac's page, until it first pairs; the name is the Mac's"
      )
    }
  }
}
