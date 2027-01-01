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
      "iPad: in a paired Mac’s menu on the home; opens the editor of its name and icon"
  )
  static let getEcho = String(
    localized: "Get Echo for a device",
    comment: "Add a Device: the row that shares where Echo for the Mac is downloaded"
  )
  static let noneFound = String(
    localized: "No other devices found",
    comment: "Add a Device: where the Macs found would be, once a look found none"
  )
  static let turnOnThere = String(
    localized: "On the device you want to see, open Echo and turn on sharing.",
    comment: "Add a Device: under Looking for your devices, or under No other devices found: what to do on the Mac"
  )
  static let beforeYouPair = String(
    localized: "Before you pair",
    comment: "Add a Device: the heading over this device's name and where to get Echo for the Mac"
  )
  static let scanItsCode = String(
    localized: "Scan its code",
    comment: "Add a Device: the row under the field for a Mac's name, which opens the camera to scan a Mac's code"
  )
  static let share = String(
    localized: "Share",
    comment: "Add a Device: what VoiceOver reads for the symbol on the row that shares where Echo is downloaded"
  )
  static let pair = String(
    localized: "Pair",
    comment: "iPad and iPhone: pairs with a Mac found on this network, on its row and its page"
  )
  static let localNetworkOff = String(
    localized: "Local Network is off for Echo, so it can’t find devices on this network.",
    comment: """
      Over Open Settings while Local Network is off for Echo: on the home, on the page of a Mac out of reach, under \
      Can’t reach Studio and when adding a Mac
      """
  )
  nonisolated static let openSettings = String(
    localized: "Open Settings",
    comment: """
      On iOS: opens Echo’s page in the device’s Settings, where Local Network, the camera and pasting from other apps \
      are allowed; under a note that one is off, and on the keys row’s tip about pasting
      """
  )
  static let onTailscale = String(
    localized: "On Tailscale",
    comment: "Add a Device: the heading over the Macs found on the person's tailnet"
  )
  static let tailscaleName = String(
    localized: "Its Tailscale name",
    comment: "Add a Device: the heading over the field for a Mac's Tailscale name"
  )
  static let tailscaleExample = String(
    localized: "my-macbook-pro",
    comment: "Add a Device: in the field for a Mac's Tailscale name while nothing is typed; a name Tailscale gives"
  )
  static let typeHelp = String(
    localized: "Type a name like my-macbook-pro or an address like 100.64.0.7.",
    comment: "Add a Device: under the field for a Mac's Tailscale name, while what's typed can't be a name or address"
  )
  static let typeName = String(
    localized: "Type Its Name Instead",
    comment: "The scan sheet: the button under the camera; opens the field for a Mac's Tailscale name instead"
  )
  static let scanCode = String(
    localized: "Scan Code",
    comment: "Home: the button that opens the camera to scan a Mac's code"
  )
  static let cameraDenied = String(
    localized: "Echo can’t use the camera. Turn on Camera for Echo in Settings.",
    comment: "Add a Device: in the scanning row's place once the person said no to the camera, above Open Settings"
  )

  static let cameraUnavailable = String(
    localized: "The camera can’t scan right now.",
    comment: "Add a Device: in the scanning row's place when the camera is allowed but the scanner can't run"
  )

  static func cameraRestricted(_ here: Here) -> String {
    String(
      localized: "The camera is off on \(here.inHand.named).",
      comment: """
        Add a Device: in the scanning row’s place where the device doesn’t let its camera be used; named as "this iPad"
        """
    )
  }

  /// Why Echo can't use the camera, said in the place of the row that scans.
  ///
  /// - Parameters:
  ///   - camera: Whether Echo may use the camera, as the system last said.
  ///   - here: The device Echo runs on.
  /// - Returns: The sentence; nil while the camera can scan, or hasn't been asked for.
  static func cameraNote(_ camera: CameraAccess, here: Here) -> String? {
    switch camera {
    case .notAsked, .allowed: nil
    case .denied: cameraDenied
    case .restricted: cameraRestricted(here)
    case .unavailable: cameraUnavailable
    }
  }

  static let cancel = String(localized: "Cancel", comment: "The scan sheet, after a read: withdraws the request")
  static let closeScan = String(
    localized: "Close",
    comment: "The scan sheet: what VoiceOver reads for the ✕ that closes it"
  )
  static let scanTitle = String(
    localized: "Scan the Code",
    comment: "The scan sheet: its title while scanning is all it is for"
  )
  static let scanAim = AttributedString(
    localized: """
      On the device you want to see, open **Echo’s menu**, turn on **sharing** and choose \
      **\(SettingLabelWords.pairIPhoneOrIPad.inSentence)**.
      """,
    comment: """
      The scan sheet: over the camera, where the Mac shows its code, which it does only while it is shared; the words \
      in ** are bold
      """
  )

  static let notEchoCode = String(
    localized: "That isn’t an Echo code. Scan the code Echo shows on the other device.",
    comment: "The scan sheet: over the camera for a moment, after it read something that isn't a Mac's code"
  )
  static let newerCode = String(
    localized: "This code is from a newer Echo. Update Echo, then scan again.",
    comment: "The scan sheet: over the camera, after it read the code of a Mac whose Echo is newer"
  )
  static let cameraInterrupted = String(
    localized: "The camera works only when Echo fills the screen. Make Echo full screen to scan the code.",
    comment: "The scan sheet: over the camera, on an iPad, while another app is on the screen beside Echo"
  )
  static let yourMac = String(
    localized: "your other device",
    comment: "What a Mac just scanned is called, in a sentence, when its code gave no name"
  )

  static func scanned(_ name: String) -> String {
    String(localized: "Scanned \(name).", comment: "VoiceOver: a Mac’s code was read; the name is the Mac’s")
  }

  static func scannedMac(_ name: String) -> String {
    String(localized: "Scanned \(name)", comment: "The scan sheet after a read: the chip under the tick")
  }

  static func connectingTo(_ name: String) -> String {
    String(
      localized: "Connecting to \(name)…",
      comment: "The scan sheet after a read: the card's title until the Mac has the code's proof"
    )
  }

  static func sheetAsks(_ here: Here) -> String {
    String(
      localized: "The sheet that showed the code now asks to allow \(here.inHand.named). No numbers to compare.",
      comment: "The scan sheet after a read: under Click Allow; the device is named as \"this iPad\""
    )
  }

  static let renameMac = String(
    localized: "Rename",
    comment: "A paired Mac's page on iOS: the row that opens the editor of its name and icon"
  )
  static let forgetMac = String(
    localized: "Forget This Device",
    comment: "A paired Mac's page on iOS: forgets the Mac, after asking"
  )

  static func forgetDetail(_ name: String, here: Here) -> String {
    String(
      localized: "To open it again, pair again while you’re near it. On \(name), remove \(here.inHand.named) too.",
      comment: """
        A paired Mac’s page and its row’s menu on iOS: under the question before forgetting it; the name is the \
        Mac’s, and the device is named as "this iPad"
        """
    )
  }
  static let offlineButton = String(
    localized: "Offline",
    comment: "A paired Mac's page on iOS: in Open's place, while the Mac is offline with no address to try"
  )

  static func pairWith(_ name: String) -> String {
    String(
      localized: "Pair with \(name)",
      comment: "The page on iOS of a Mac never paired: VoiceOver's name for the button that says Pair"
    )
  }

  static let cantReachHere = String(
    localized: "Can’t reach it from here",
    comment: "A Mac's page on iOS: under its name, while the Mac is out of reach; Try Again is under it"
  )
  static let awayFromHome = String(
    localized: "Away from home?",
    comment: "A paired Mac's page on iOS: the title over what it takes to reach the Mac there"
  )
  static let needsTailscale = String(
    localized: "Needs Tailscale on both",
    comment: "A paired Mac's page on iOS: under Away from home?; Tailscale on the Mac and on this device"
  )
  static let mayNotBePaired = String(
    localized: "May not be the device you paired",
    comment: "A paired Mac's page on iOS: under its name, once something answered at its address with another key"
  )
  static let otherKeyDetail = String(
    localized: """
      That happens when another account is in front there, when Echo is installed again, or when another device has \
      its address. Pair again only if you know Echo was installed again.
      """,
    comment: "A paired Mac's page on iOS: in Open's place, over Pair Again…, once the Mac answered with another key"
  )
  static let pairAgain = String(
    localized: "Pair Again…",
    comment: "A paired Mac's page on iOS: asks the Mac once more, then asks before it pairs with the new key"
  )
  static let addByName = String(
    localized: "Add by Name",
    comment:
      "iPad: beside Away from home?, for a paired Mac with no Tailscale route kept; opens the field for its name"
  )
  static let cantStart = String(localized: "Echo can’t start", comment: "iPad: the title when its key can’t be read")

  static func keyUnreadable(_ here: Here) -> String {
    let device = here.inHand.named
    return String(
      localized: "Echo couldn’t read or make \(device)’s key. Restart \(device), then open Echo again.",
      comment: "What to do when this device's key can't be read; it is named as \"this iPad\""
    )
  }

  static let settings = String(localized: "Settings", comment: "iPad: the home’s gear, which opens Settings")
  static let lessonMove = String(
    localized: "Slide one finger to move the pointer",
    comment: "The trackpad's lesson, its first step: the line under the moving picture of the gesture"
  )
  static let lessonClick = String(
    localized: "Tap to click",
    comment: "The trackpad's lesson, the step that teaches a click"
  )
  static let lessonScroll = String(
    localized: "Slide two fingers to scroll",
    comment: "The trackpad's lesson, the step that teaches scrolling"
  )
  static let lessonRightClick = String(
    localized: "Tap with two fingers to right-click",
    comment: "The trackpad's lesson, the step that teaches a right click"
  )
  static let lessonDrag = String(
    localized: "Tap, then touch again, pause and move to drag",
    comment: "The trackpad's lesson, the step that starts a drag: a tap, then a second touch that rests, then moves"
  )
  static let lessonRegrip = String(
    localized: "Lift and touch again quickly to keep dragging",
    comment: "The trackpad's lesson, the step after a drag starts: lifting and touching again carries the drag on"
  )
  static let lessonDrop = String(
    localized: "Tap to drop",
    comment: "The trackpad's lesson, its last step: a tap ends the drag, letting go of what it carries"
  )
  static let lessonMoveShort = String(
    localized: "Slide to move",
    comment: "The trackpad's lesson, its first step, short, where the whole line has no room"
  )
  static let lessonScrollShort = String(
    localized: "Two fingers to scroll",
    comment: "The trackpad's lesson, the scrolling step, short, where the whole line has no room"
  )
  static let lessonRightClickShort = String(
    localized: "Two-finger tap",
    comment: "The trackpad's lesson, the right click's step, short, where the whole line has no room"
  )
  static let lessonDragShort = String(
    localized: "Tap, pause, move",
    comment: "The trackpad's lesson, the step that starts a drag, short, where the whole line has no room"
  )
  static let lessonRegripShort = String(
    localized: "Lift, touch again",
    comment: "The trackpad's lesson, the step that carries a drag on, short, where the whole line has no room"
  )
  static let dragLocked = String(
    localized: "Dragging · Tap to drop",
    comment: "Over the trackpad while the drag lock holds the Mac's button down after the finger lifted"
  )
  static let lessonSkip = String(
    localized: "Skip",
    comment: "The trackpad's lesson: the button that skips the rest of it"
  )

  /// That the lesson is only practice, so a finger's move, click, scroll, drag or swipe doesn't reach the Mac, and what
  /// is typed does: "Just practice: typing still reaches Studio."
  static func lessonNote(_ mac: String) -> String {
    String(
      localized: "Just practice: typing still reaches \(mac.inSentence).",
      comment:
        "The trackpad’s lesson, under each step: what fingers do there doesn’t reach the Mac, and what is typed does"
    )
  }

  /// Where the lesson is, as VoiceOver says it: "Step 2 of 5".
  static func lessonProgress(_ step: Int, of steps: Int) -> String {
    String(
      localized: "Step \(step) of \(steps)",
      comment: "The trackpad's lesson: which of its steps is under way, read by VoiceOver for its dots"
    )
  }

  static func ownName(_ here: Here) -> String {
    String(
      localized: "\(here.inHand.namedFirst)’s name",
      comment: """
        Add a Device, until this device first pairs: the row that says what Macs will see it as; it is named as "This \
        iPad"
        """
    )
  }

  static let showMap = String(
    localized: "Show Map",
    comment: "VoiceOver: an action on the zoomed Mac's picture that brings back the map of its display while typing"
  )
  nonisolated static let back = String(
    localized: "Back",
    comment: "The button at the top of the rail beside a sideways picture that goes back to the list of Macs"
  )
  static let backToClick = String(
    localized: "Back to Last Click",
    comment: "VoiceOver: an action on the zoomed Mac's picture that moves the view to the last click, clicking nothing"
  )
  static let actualSize = ViewerWords.actualSizeHint
  static let zoomIn = MenuBarWords.zoomIn
  static let zoomOut = MenuBarWords.zoomOut

  static let rightClickAction = String(
    localized: "Right Click",
    comment: "VoiceOver: an action on the Mac's picture while the person controls it that right-clicks at the pointer"
  )
  static let startDragAction = String(
    localized: "Start Drag",
    comment: "VoiceOver: an action on the Mac's picture in Trackpad mode that presses at the pointer and holds, to drag"
  )
  static let dropAction = String(
    localized: "Drop",
    comment: "VoiceOver: an action on the Mac's picture while a drag holds the button, which lets it go at the pointer"
  )
  static let holdRightClick = String(
    localized: "Right-click",
    comment: "Under a finger held still on the Mac's picture in Touch mode: what lifting it will do"
  )
  static let moveViewUp = String(
    localized: "Move View Up",
    comment: "VoiceOver: an action on the zoomed Mac's picture that shows the part above what shows"
  )
  static let moveViewDown = String(
    localized: "Move View Down",
    comment: "VoiceOver: an action on the zoomed Mac's picture that shows the part below what shows"
  )
  static let moveViewLeft = String(
    localized: "Move View Left",
    comment: "VoiceOver: an action on the zoomed Mac's picture that shows the part left of what shows"
  )
  static let moveViewRight = String(
    localized: "Move View Right",
    comment: "VoiceOver: an action on the zoomed Mac's picture that shows the part right of what shows"
  )

  static func typingTo(_ name: String) -> String {
    String(
      localized: "Typing to \(name)",
      comment: "VoiceOver: what the on-screen keyboard types into while it is up; the name is the Mac's"
    )
  }

  static func controlHint(_ name: String, pointing: TouchMode) -> String {
    switch pointing {
    case .touch:
      String(
        localized: "Double-tap to start. Then tap to click on \(name), or slide a finger to scroll.",
        comment: "VoiceOver: the hint on the Mac's picture while controlling it in Touch mode; the Mac's name"
      )
    case .trackpad:
      String(
        localized: "Double-tap to start. Then move a finger to move \(name)’s pointer, and tap to click.",
        comment: "VoiceOver: the hint on the Mac's picture while controlling it in Trackpad mode; the Mac's name"
      )
    }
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

  static func lookingFor(_ name: String) -> String {
    String(
      localized: "Looking for \(name)",
      comment: "Picture: the words in the trackpad's middle while the link to the Mac is tried again; the name is its"
    )
  }

  static let keepsTrying = String(
    localized: "Make sure it’s awake and online. Echo keeps trying for \(ViewerWords.tries).",
    comment: "Picture: under Looking for a Mac, once it has lasted: what to check there"
  )

  static func reconnectingTo(_ name: String) -> String {
    String(
      localized: "Reconnecting to \(name)",
      comment: "Picture: the words in the trackpad's middle as the person comes back to Echo after some minutes away"
    )
  }

  /// Under those words: how long the person was away, and, where they controlled the Mac before, that they watch now.
  ///
  /// - Parameter away: The return.
  /// - Returns: The line.
  static func wereAway(_ away: AwayReturn) -> String {
    guard away.gaveBack else {
      return String(
        localized: "You were away for \(away.minutes) minutes.",
        comment: "Picture: under Reconnecting to a Mac; the number is never under two"
      )
    }
    return String(
      localized: "You were away for \(away.minutes) minutes. It opens to watch. Take control when you’re ready.",
      comment: "Picture: under Reconnecting to a Mac the person controlled before; the number is never under two"
    )
  }

  static func watchesAgain(_ minutes: Int) -> String {
    String(
      localized: "You were away for \(minutes) minutes, so you’re watching now.",
      comment: "Picture: the note as the picture is back and control was given back; the number is never under two"
    )
  }

  static let touchesStay = String(
    localized: "Your touches stay here",
    comment: "Picture: what VoiceOver adds to Take Control while watching a Mac that can be controlled"
  )

  static let yourTrackpad = String(
    localized: "This is your trackpad",
    comment: "Picture: the words in the trackpad’s middle while watching a Mac that can be controlled"
  )

  static let takeToUse = String(
    localized: "Take control to use it.",
    comment: "Picture: under This is your trackpad"
  )

  static func takeToPaste(_ name: String) -> String {
    String(
      localized: "Take control to paste on \(name)",
      comment: "Picture: the passing note when ⌘V or Paste is used while watching, as Take Control bounces"
    )
  }

  static let gestureTip = String(
    localized: "Swipe three fingers on the screen to switch desktops, or up for Mission Control.",
    comment: "Picture: the tip shown once ever, the first time control begins by touch, just after the control note"
  )

  static func seesAs(_ name: String, here: Here) -> String {
    String(
      localized: "\(name.inSentence) will see \(here.inHand.named) as",
      comment: """
        Over the field for this device’s name on a Mac’s page, until it first pairs; the name is the Mac’s, and the \
        device is named as "this iPad"
        """
    )
  }

  /// What the files card names files the Files picker failed to hand over, as This Mac couldn't read the files you
  /// picked.
  static let pickedFiles = String(
    localized: "the files you picked",
    comment: "Files card: files the Files picker failed to hand over, in a sentence saying they couldn't be read"
  )

  static func photos(_ count: Int) -> String {
    count == 1
      ? String(
        localized: "1 photo",
        comment: "Files card: what is being got from the Photos picker before it goes to the Mac, as Getting 1 photo…"
      )
      : String(
        localized: "\(count) photos",
        comment: "Files card: what is being got from the Photos picker before it goes to the Mac, as Getting 3 photos…"
      )
  }
}
