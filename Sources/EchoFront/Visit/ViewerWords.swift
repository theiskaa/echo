import EchoLink
import Foundation

/// A visit's words.
package enum ViewerWords {
  static let watch = String(localized: "Watch", comment: "Viewer: watch only")
  static let control = String(localized: "Control", comment: "Viewer: control the other Mac")
  static let displayMenu = String(
    localized: "Display",
    comment: "Viewer: names the list of the other Mac's displays, as its own menu or as a heading over them"
  )
  static let alwaysOpenItem = String(
    localized: "Always Open on This Display",
    comment: "Viewer: under the list of the other Mac's displays, ticked while the Mac opens on the one shown"
  )
  static let stats = String(localized: "Stats", comment: "Viewer: shows the stats")
  static let fit = String(localized: "Fit", comment: "Viewer: the whole screen in the window")
  static let actual = String(localized: "100%", comment: "Viewer: one pixel there per pixel here")
  package static let actualSizeHint = String(
    localized: "Actual size",
    comment: "The zoom hint on the Mac's picture at 100%, one of the Mac's points to a point of the screen"
  )
  static let fullScreen = String(localized: "Full Screen", comment: "Viewer: fills this screen with the picture")
  static let exitFullScreen = String(localized: "Exit Full Screen", comment: "Viewer: leaves full screen")
  static let modeLabel = String(localized: "Watch or control", comment: "Viewer: VoiceOver's name for Watch · Control")
  static let scaleLabel = String(localized: "Picture size", comment: "Viewer: VoiceOver's name for Fit · 100%")
  package static let disconnect = String(localized: "Disconnect", comment: "Viewer: ends the session")
  static let cancel = String(localized: "Cancel", comment: "Viewer: stops connecting")
  static let close = String(localized: "Close", comment: "Viewer: closes the window after the visit ended")
  static let openAgain = String(
    localized: "Open Again",
    comment: "Viewer: opens the Mac again after it ended the visit"
  )
  static let tryAgain = String(
    localized: "Try Again",
    comment: "Viewer: connects again, or asks for the picture again, after something failed"
  )
  static let askAgain = String(localized: "Ask Again", comment: "Viewer: asks again after the other Mac said no")
  static let pairAgain = String(
    localized: "Pair Again…",
    comment: "Viewer: forgets the Mac paired at that address and pairs again, comparing a code"
  )
  static let pairAgainNow = String(
    localized: "Pair Again",
    comment: "Viewer on an iPad or iPhone: pairs again, once the old pairing is removed on the Mac"
  )
  static let theyDontMatch = String(
    localized: "They Don't Match",
    comment: "Viewer: the code here isn't the one the other Mac shows"
  )
  static let codesMatch = String(localized: "They Match", comment: "Viewer: the codes on both Macs are the same")
  static let watching = String(localized: "Watching", comment: "Viewer state")
  static let controlling = String(localized: "Controlling", comment: "Viewer state")
  static let connectingState = String(localized: "Connecting…", comment: "Viewer state")
  static let waitingState = String(localized: "Waiting for approval", comment: "Viewer state")
  static let waitingShort = String(
    localized: "Waiting",
    comment: """
      Viewer state on an iPad or iPhone, under the Mac's name, while pairing waits on Allow, or on the other Mac's \
      picture: one word, so it fits the narrowest bar
      """
  )
  static let comparingState = String(
    localized: "Check the code",
    comment: "Viewer state on an iPad or iPhone, under the Mac's name, while pairing waits on a code to compare"
  )
  static let reconnectingState = String(localized: "Reconnecting", comment: "Viewer state")
  static let lockedState = String(localized: "Locked", comment: "Viewer state")
  static let lidClosedState = String(localized: "Lid closed", comment: "Viewer state: the other Mac's lid is closed")
  static let watchingOnlyState = String(localized: "Watching only", comment: "Viewer state")
  static let noPictureState = String(localized: "No picture", comment: "Viewer state")
  static let stoppedState = String(localized: "Ended", comment: "Viewer state: the other Mac ended the visit")
  static let cantReachState = String(localized: "Can't reach", comment: "Viewer state: the other Mac never answered")
  static let unsavedState = String(localized: "Not saved", comment: "Viewer state: this device couldn't save the Mac")
  static let lostState = String(localized: "Connection lost", comment: "Viewer state: two minutes of tries ran out")
  static let notAllowedState = String(localized: "Not allowed", comment: "Viewer state: the other Mac said no")
  static let lostPairingState = String(localized: "Not paired", comment: "Viewer state: this Mac lost its pairing")
  static let otherKeyState = String(
    localized: "Not the paired device",
    comment: "Viewer state: the Mac at that address answered with another key"
  )
  static let needsUpdateState = String(
    localized: "Needs an update",
    comment: "Viewer state: the other Mac has a newer Echo than this one"
  )
  static let otherVersionState = String(
    localized: "Other version",
    comment: "Viewer state: the other Mac has an older Echo than this one"
  )
  static let codesDifferState = String(
    localized: "Codes didn't match",
    comment: "Viewer state: the person here said the codes differ"
  )
  static let connectingBody = String(localized: "This takes a moment the first time.", comment: "Viewer: connecting")
  static let reconnecting = String(
    localized: "Reconnecting…",
    comment: "Viewer: chip over a paused picture, and the wait while Echo reopens on the other Mac"
  )
  static let reconnectingDetail = String(
    localized: "The picture is paused. Nothing you type is sent.",
    comment: "Viewer: under Reconnecting"
  )
  static let otherKeyBody = String(
    localized:
      "It answered with a different key. If another account is in front there, switch back to yours. Pair again only if you know Echo was installed again.",
    comment: "Viewer: under the other-key title"
  )
  static let cantDecodeBody = String(
    localized: "What arrived couldn't be shown here.",
    comment: "Viewer: the picture doesn't decode on this Mac"
  )
  static let nothingShared = String(
    localized: "Nothing was shared",
    comment: "Viewer: the person here said the codes differ"
  )
  static let givesBack = String(localized: "gives back", comment: "Viewer: control note, after the key")
  static let delay = String(localized: "Delay", comment: "Stats: screen there to screen here")
  static let frames = String(localized: "Frames", comment: "Stats: frames shown a second")
  static let milliseconds = String(localized: "ms", comment: "Stats: milliseconds, small after a large number")
  static let framesUnit = String(
    localized: "a second",
    comment: "Stats: frames each second, small after a large number: 60 a second"
  )
  static let slowest = String(
    localized: "Slowest",
    comment: "Stats: the delay of the slowest twentieth of the pictures, under the typical one"
  )
  static let picture = String(localized: "Picture", comment: "Stats: the picture's size in pixels")
  static let data = String(localized: "Data", comment: "Stats: picture data a second")
  static let thisVisit = String(
    localized: "This visit",
    comment: "Stats: the data this visit has used both ways, in bytes, estimated"
  )
  static let roundTrip = String(localized: "Round trip", comment: "Stats: network round trip")
  static let encode = String(localized: "Encode", comment: "Stats: capture to encoded, on the other Mac")
  static let network = String(localized: "Network", comment: "Stats: encoded there to received here")
  static let decode = String(localized: "Decode", comment: "Stats: received to decoded")
  static let draw = String(localized: "Draw", comment: "Stats: decoded to on screen")
  static let quality = String(localized: "Quality", comment: "Stats: the encoder's quantizer")
  static let late = String(localized: "Late", comment: "Stats: pictures slower than 150 ms, last 5 seconds")
  static let none = String(localized: "–", comment: "Stats: nothing measured yet")

  /// What the pointer resting on Watch or Control shows: its name and the shortcut that switches between them.
  static func modeHelp(_ title: String, keys: String) -> String {
    String(
      localized: "\(title)  \(keys)",
      comment: "Viewer: help on Watch or Control, with the shortcut that switches between them"
    )
  }

  /// What the one button for Watch and Control tells of itself, to VoiceOver and under the pointer: the mode it
  /// switches to, and the shortcut that switches too.
  static func modeHint(to other: String, keys: String) -> String {
    String(
      localized: "Switches to \(other)  \(keys)",
      comment: "Viewer: the hint of the one button for Watch and Control, with the mode it switches to and the shortcut"
    )
  }

  /// What VoiceOver calls a Mac's picture: "Studio's screen".
  ///
  /// - Parameter name: The Mac's name.
  /// - Returns: The picture's name.
  static func screen(of name: String) -> String {
    String(localized: "\(name)'s screen", comment: "Viewer: what VoiceOver calls the Mac's picture, by the Mac's name")
  }

  static func stopped(_ name: String) -> String {
    String(localized: "\(name) ended the session", comment: "Viewer: the other Mac ended the session")
  }

  static func stoppedBody(_ name: String) -> String {
    String(
      localized:
        "It was stopped on \(name), or another device opened it. After a stop, you can open it again in about 3 minutes.",
      comment: "Viewer: under the other Mac ended the session, which turns this device away for a while after a stop"
    )
  }

  static func otherAccount(_ name: String) -> String {
    String(
      localized: "\(name) switched away from your account",
      comment: "Viewer: another account, or the login window, came in front on the other Mac, which ended the session"
    )
  }

  static func otherAccountBody(_ name: String) -> String {
    String(
      localized: "Echo shares only the account in front. Switch back to yours on \(name), then open it again.",
      comment: "Viewer: under the other Mac switched away from your account"
    )
  }

  static func cantReach(_ name: String) -> String {
    String(localized: "Can't reach \(name)", comment: "Viewer: the other Mac never answered")
  }

  static func cantReachBody(_ name: String) -> String {
    String(
      localized: "Make sure \(name) is awake, with Echo open and \(SettingLabelWords.shareThisMac.unbroken) on.",
      comment: "Viewer: under Can't reach"
    )
  }

  static func cantReachRoutedBody(_ name: String) -> String {
    String(
      localized:
        "Make sure \(name) is awake, with Echo open and \(SettingLabelWords.shareThisMac.unbroken) on. Away from its network, it needs Tailscale on too.",
      comment: "Viewer: under Can't reach, for a Mac also tried over Tailscale"
    )
  }

  static let typedCantReach = String(
    localized:
      "Check the name, and that Echo is open there with \(SettingLabelWords.shareThisMac.unbroken) on. Away from its network, turn on Tailscale on both.",
    comment: "Viewer: under Can't reach, for a name or address typed where nothing answered"
  )

  static func tailscaleOffBody(_ name: String) -> String {
    String(
      localized: "Tailscale is off here. If \(name) isn't on this network, turn on Tailscale to reach it.",
      comment: "Viewer: under Can't reach, when Tailscale is off on this device and the other Mac didn't answer"
    )
  }

  static func unsaved(_ name: String) -> String {
    String(
      localized: "Couldn't save \(name)",
      comment: "Viewer: the other Mac let this device in, which couldn't save it in its list of paired Macs"
    )
  }

  static func unsavedBody(_ name: String, here: Here) -> String {
    String(
      localized:
        "\(name) answered, but \(here.named) couldn't save it with its paired devices. Check there's free space, then try again.",
      comment: "Viewer: under Couldn't save; the second name is this device's, as \"this Mac\""
    )
  }

  /// How long Echo tries again after a drop, as a sentence says it: "2 minutes".
  package static let tries = ComeBack.tries.formatted(.units(allowed: [.minutes], width: .wide))

  static func lost(_ name: String) -> String {
    String(localized: "Lost the connection to \(name)", comment: "Viewer: two minutes of tries after a drop ran out")
  }

  static func lostBody(_ name: String) -> String {
    String(
      localized: "Echo tried for \(tries). Make sure \(name) is awake and online.",
      comment: "Viewer: under Lost the connection"
    )
  }

  static func notAllowed(_ name: String, here: Here) -> String {
    String(
      localized: "\(name) didn't allow \(here.named)",
      comment: "Viewer: the other Mac said no; the second name is this device's, as \"this Mac\""
    )
  }

  static func notAllowedBody(_ name: String) -> String {
    String(
      localized: """
        It was turned down, nobody answered in time, or \(name) was busy with another request. Wait a minute, then ask \
        again when someone is there.
        """,
      comment: "Viewer: under the other Mac didn't allow this Mac"
    )
  }

  static let codeRanOut = String(
    localized: "That code ran out",
    comment: "Viewer: the code scanned off the other Mac is no longer good"
  )

  static func codeRanOutBody(_ name: String) -> String {
    String(
      localized: "A code works once, for a minute. Show a new code on \(name), then scan again.",
      comment: "Viewer: under That code ran out"
    )
  }

  static let codeUsed = String(
    localized: "Another device used this code",
    comment: "Viewer: another device scanned the other Mac's code first"
  )

  static func codeUsedBody(_ name: String) -> String {
    String(
      localized: "Click Don't Allow on \(name), then scan a new code.",
      comment: "Viewer: under Another device used this code"
    )
  }

  static let scanAgain = String(
    localized: "Scan Again",
    comment: "Viewer on an iPad or iPhone: opens the scanner again after a visit begun by scanning a Mac's code ended"
  )

  static func scannedCantReach(_ name: String, here: Here) -> String {
    String(
      localized:
        "Make sure \(here.inHand.named) is on \(name)'s network, or that Tailscale is on here and on \(name).",
      comment: """
        Viewer on an iPad or iPhone: under Can't reach, for a Mac whose code was scanned; the first name is this \
        device's, as "this iPad"
        """
    )
  }

  static let anotherMacAnswered = String(
    localized: "Another device answered",
    comment: "Viewer: a Mac other than the one whose code was scanned answered where the code said"
  )

  static func anotherMacBody(_ name: String) -> String {
    String(
      localized: "A device other than the one you scanned answered at \(name)'s address. Scan its code again.",
      comment: "Viewer: under Another device answered"
    )
  }

  static func scannedNotAllowedBody(_ name: String) -> String {
    String(
      localized: """
        It was turned down, nobody answered in time, or \(name) was busy with another request. Wait a minute, then \
        scan a new code there.
        """,
      comment: "Viewer: under the other Mac didn't allow this device, when it was asked with a scanned code"
    )
  }

  static let codeForAnotherMac = String(
    localized: "This code is for a different device",
    comment: "Viewer: the code scanned has another key than the Mac paired where the code says its Mac is"
  )

  static func codeForAnotherMacBody(_ name: String) -> String {
    String(
      localized: """
        It isn't the \(name) paired at that address, so nothing was opened. If \(name) was replaced or Echo was \
        installed on it again, forget it first, then scan again.
        """,
      comment: "Viewer: under This code is for a different device; the name is the paired Mac's"
    )
  }

  static func lostPairing(_ name: String) -> String {
    String(localized: "\(name) needs to pair again", comment: "Viewer: this Mac lost its pairing")
  }

  static func lostPairingBody(_ name: String) -> String {
    String(
      localized: "This Mac lost its pairing, and \(name) still has the old one. Remove it there, then try again.",
      comment: "Viewer: under the lost-pairing title, over the path to where it is removed on the other Mac"
    )
  }

  static func pairWithAgain(_ name: String) -> String {
    String(localized: "Pair with \(name) again", comment: "Viewer on an iPad or iPhone: this device lost its pairing")
  }

  static func oldPairingBody(_ name: String) -> String {
    String(
      localized: "\(name) still has the old pairing. Remove it there, then come back.",
      comment: "Viewer on an iPad or iPhone: under Pair with the Mac again, over the steps"
    )
  }

  static func forgetSteps(_ name: String, _ thisDevice: String) -> [AttributedString] {
    [
      AttributedString(
        localized: "On \(AttributedString.namePlace), open **Echo Settings**, then **Devices**.",
        comment: "Viewer on an iPad or iPhone, pairing again: the first step on the Mac; the words in ** are bold"
      )
      .naming(name),
      AttributedString(
        localized: "Click **···** beside **\(AttributedString.namePlace)**, then **\(MacWords.dontLetOpen)**.",
        comment: """
          Viewer on an iPad or iPhone, pairing again: the second step on the Mac; ··· is the menu on this device's \
          row there, the names this device's own and that of the item Don't Let It Open This Mac, and the words in \
          ** are bold
          """
      )
      .naming(thisDevice),
      AttributedString(
        localized: "Come back here and pair.",
        comment: "Viewer on an iPad or iPhone, pairing again: the last step, over Pair Again"
      ),
    ]
  }

  static func onMac(_ name: String) -> String {
    String(localized: "On \(name):", comment: "Viewer: help line's lead, before a path in Echo's Settings there")
  }

  static func forgetPath(_ thisMac: String) -> String {
    String(
      localized: "Echo Settings › Devices › \(thisMac.unbroken) › \(MacWords.dontLetOpen.unbroken)",
      comment: """
        Viewer: help line's path to remove this Mac's pairing on the other Mac; its last step is the item Don't Let \
        It Open This Mac
        """
    )
  }

  static func otherKey(_ name: String) -> String {
    String(localized: "This may not be your \(name)", comment: "Viewer: the Mac answered with another key")
  }

  static func newerThere(_ name: String, here: Here) -> String {
    here.isTapped
      ? String(
        localized: "Update Echo on \(here.named)",
        comment: "Viewer on an iPad or iPhone, named as \"this iPhone\": the other Mac's Echo is newer"
      )
      : String(localized: "Update Echo to open \(name)", comment: "Viewer: the other Mac's Echo is newer")
  }

  static func newerThereBody(_ name: String, here: Here) -> String {
    here.isTapped
      ? String(
        localized: "\(name) has a newer Echo. Once Echo here is updated, open \(name) again.",
        comment: "Viewer on an iPad or iPhone: under Update Echo on this iPhone"
      )
      : String(
        localized: "\(name) has a newer Echo than this Mac. Download the update, then try again.",
        comment: "Viewer: under the newer-version title"
      )
  }

  static func getUpdate(_ here: Here) -> String {
    // An iPad's or an iPhone's Echo comes from TestFlight until it is on the App Store.
    here.isTapped
      ? String(
        localized: "Open TestFlight",
        comment: "Viewer on an iPad or iPhone: opens the app Echo is updated in"
      )
      : String(localized: "Download Update", comment: "Viewer: opens the page Echo is downloaded from")
  }

  static func olderThere(_ name: String) -> String {
    String(localized: "\(name) needs a newer Echo", comment: "Viewer: the other Mac's Echo is older")
  }

  static func olderThereBody(_ name: String, here: Here) -> String {
    String(
      localized: "\(name) has an older Echo than \(here.named). Update it there, then try again.",
      comment: "Viewer: under the older-version title; the second name is this device, as \"this Mac\""
    )
  }

  static func noPicture(_ name: String) -> String {
    String(localized: "\(name) can't share its screen yet", comment: "Viewer: no Screen Recording there")
  }

  static func reopeningBody(_ here: Here) -> String {
    here.isTapped
      ? String(
        localized: "Screen Recording is on. The picture comes as soon as Echo is back.",
        comment: "Viewer on an iPad or iPhone, which has no windows: under Echo is reopening on the other Mac"
      )
      : String(
        localized: "Screen Recording is on. This window reconnects as soon as Echo is back.",
        comment: "Viewer: under Echo is reopening on the other Mac"
      )
  }

  static func noPictureBody(_ name: String, here: Here) -> String {
    guard !here.isTapped else {
      return String(
        localized: "Someone on \(name) needs to turn on Screen Recording for Echo. Echo picks up by itself.",
        comment: "Viewer on an iPad or iPhone, which has no windows: under the other Mac can't share its screen"
      )
    }
    return String(
      localized: "Someone on \(name) needs to turn on Screen Recording for Echo. This window picks up by itself.",
      comment: "Viewer: under the other Mac can't share its screen"
    )
  }

  static func waitingFor(_ name: String) -> String {
    String(
      localized: "Waiting for \(name)…",
      comment: """
        Viewer: the wait while Screen Recording is off there or its lid is closed, and the chip while the other Mac \
        doesn't answer
        """
    )
  }

  static func reopening(_ name: String) -> String {
    String(localized: "Echo is reopening on \(name)", comment: "Viewer: Echo quits and opens again on the other Mac")
  }

  static func pictureStopped(_ name: String, here: Here) -> String {
    here.isTapped
      ? String(localized: "The picture stopped", comment: "Viewer on an iPad or iPhone: the picture stopped")
      : String(localized: "The picture stopped on \(name)", comment: "Viewer: the picture stopped")
  }

  static func pictureStoppedBody(_ name: String, here: Here) -> String {
    here.isTapped
      ? String(
        localized: "Something went wrong on \(name).",
        comment: "Viewer on an iPad or iPhone: under The picture stopped"
      )
      : String(
        localized: "Something went wrong on \(name)'s side.",
        comment: "Viewer: under the picture stopped, for a reason other than Screen Recording"
      )
  }

  static func pictureStoppedHelp(_ name: String, here: Here) -> String {
    here.isTapped
      ? String(
        localized: "If it keeps stopping, quit and reopen Echo there.",
        comment: "Viewer on an iPad or iPhone: after Something went wrong on the other Mac, which \"there\" means"
      )
      : String(
        localized: "If it keeps stopping, quit and reopen Echo on \(name).",
        comment: "Viewer: help line when the picture stopped on the other Mac"
      )
  }

  static func cantDecode(_ name: String, here: Here) -> String {
    String(
      localized: "\(here.namedFirst) can't show \(name)'s picture",
      comment: "Viewer: the picture doesn't decode here; the first name is this device, as \"This Mac\""
    )
  }

  static func cantDecodeHelp(_ here: Here) -> String {
    String(
      localized: "If it keeps failing, restart \(here.named).",
      comment: "Viewer: help line when the picture doesn't decode on this device, named as \"this Mac\""
    )
  }

  static func cantDrawTitle(_ here: Here) -> String {
    String(
      localized: "\(here.namedFirst) can't draw other screens",
      comment: "Viewer: this device's graphics can't draw the picture; it is named as \"This Mac\""
    )
  }

  static func cantDraw(_ name: String) -> String {
    String(
      localized: "Its graphics can't draw the picture Echo receives, so it can't open \(name).",
      comment: "Viewer: under this Mac can't draw other screens"
    )
  }

  static func connecting(_ name: String) -> String {
    String(localized: "Connecting to \(name)", comment: "Viewer: connecting")
  }

  static func stillConnecting(_ name: String) -> String {
    String(localized: "Still connecting to \(name)", comment: "Viewer: connecting has taken 10 seconds")
  }

  static func awakeAndOnline(_ name: String) -> String {
    String(
      localized: "Make sure \(name) is awake and online.",
      comment: "Viewer: under Still connecting"
    )
  }

  static func checkCode(_ name: String) -> String {
    String(
      localized: "Does \(name) show this code?",
      comment: "Viewer: pairing, over the code to compare with the one on the other Mac"
    )
  }

  static func checkCodeBody(_ name: String, here: Here) -> String {
    here.isTapped
      ? String(
        localized: "Tap They Match, then click Allow on \(name).",
        comment: "Viewer on an iPad or iPhone: with the question Does Studio show this code?"
      )
      : String(
        localized: "Click They Match, then Allow on \(name).",
        comment: "Viewer: with the question Does Studio show this code?"
      )
  }

  package static func waitingTitle(_ name: String) -> String {
    String(
      localized: "Waiting for \(name)",
      comment: "Viewer: waiting for Allow on the other Mac; also the state while Screen Recording is off there"
    )
  }

  static func clickAllowThere(_ name: String) -> String {
    String(
      localized: "Someone at \(name) needs to click Allow.",
      comment: "Viewer: under Waiting for, after the codes matched"
    )
  }

  /// The state while pairing waits, on the code being compared and then on Allow there: a few words on a device that is
  /// tapped, whose bar is narrow, which say while the person is asked to compare the code.
  static func waitingState(comparing: Bool, here: Here) -> String {
    guard here.isTapped else {
      return waitingState
    }
    return comparing ? comparingState : waitingShort
  }

  /// The state while the other Mac has no picture to send yet: one word on a device that is tapped, as its name is
  /// over it in the bar; on a Mac, whom it waits for.
  static func waitingState(for name: String, here: Here) -> String {
    here.isTapped ? waitingShort : waitingTitle(name)
  }

  /// What the wait for Allow is called: what to do on a device that is tapped, where the title is the first thing
  /// read; on a Mac, that it waits.
  package static func allowTitle(_ name: String, here: Here) -> String {
    guard here.isTapped else {
      return waitingTitle(name)
    }
    return String(
      localized: "Click Allow on \(name)",
      comment: """
        Viewer on an iPad or iPhone, and the scan sheet's card after a read: the title while the other Mac asks its \
        person to let this device in
        """
    )
  }

  static func allowBody(_ name: String, here: Here) -> String {
    guard here.isTapped else {
      return clickAllowThere(name)
    }
    return String(
      localized: "\(name) is asking the person there to let \(here.named) in.",
      comment: "Viewer on an iPad or iPhone: under Click Allow on; the second name is this device, as \"this iPhone\""
    )
  }

  static func codeMatched(_ code: String) -> String {
    String(localized: "Code \(code) matched", comment: "Viewer: the wait for Allow, with the code compared")
  }

  static func codesDifferBody(_ name: String, here: Here) -> String {
    guard !here.isTapped else {
      return String(
        localized: "The codes didn't match, so \(here.named) didn't connect. That device may not be \(name).",
        comment: "Viewer on an iPad or iPhone: under Nothing was shared; the first name is this device"
      )
    }
    return String(
      localized: """
        The codes didn't match, so \(here.named) didn't connect. If they differ again, the device at that address may \
        not be \(name).
        """,
      comment: "Viewer: under Nothing was shared; the first name is this device, as \"this Mac\""
    )
  }

  static func stillTrying(_ name: String) -> String {
    String(
      localized: "Still trying for up to \(tries). Make sure \(name) is awake and online.",
      comment: "Viewer: under Reconnecting, after 15 seconds"
    )
  }

  static func locked(_ name: String) -> String {
    String(localized: "\(name) is locked", comment: "Viewer: the other Mac is locked")
  }

  static func notAllowedToUnlock(_ name: String, here: Here) -> String {
    String(
      localized: """
        \(name) doesn't allow \(here.named) to unlock it. Unlock it at \(name), and the picture comes back by itself.
        """,
      comment: "Viewer: under the other Mac is locked, where it hasn't turned on Unlock for this device"
    )
  }

  static func watchOnlyLocked(_ name: String, here: Here) -> String {
    String(
      localized: """
        \(name) lets \(here.named) only watch, so it can't unlock it. Unlock it at \(name), and the picture comes \
        back by itself.
        """,
      comment: "Viewer: under the other Mac is locked, where this device may only watch it, which can't unlock"
    )
  }

  static func unlockNeedsAccessibility(_ name: String, here: Here) -> String {
    String(
      localized: """
        \(here.namedFirst) can unlock \(name) only once Accessibility is on for Echo there. Unlock it at \
        \(name), and the picture comes back by itself.
        """,
      comment: "Viewer: under the other Mac is locked, where Echo there lacks Accessibility, which typing needs"
    )
  }

  static func unlockItThere(_ name: String) -> String {
    String(
      localized: "Unlock it at \(name), and the picture comes back by itself.",
      comment: "Viewer: under the other Mac is locked, while reconnecting, before it says if this device may unlock"
    )
  }

  static func allowOn(_ name: String, here: Here) -> String {
    String(
      localized: "To allow \(here.named), on \(name):",
      comment: "Viewer: help line's lead, before the path to the other Mac's switch that lets this device unlock it"
    )
  }

  static func lidClosed(_ name: String) -> String {
    String(localized: "\(name)'s lid is closed", comment: "Viewer: the other Mac's lid is closed, so it sleeps")
  }

  static func lidClosedBody(_ name: String) -> String {
    String(
      localized: """
        Open the lid to see \(name) again. With it closed, \(name) goes to sleep unless a display and power are \
        plugged in.
        """,
      comment: "Viewer: under the other Mac's lid is closed"
    )
  }

  static func typePassword(_ name: String) -> String {
    String(
      localized: "Type \(name)'s password to unlock it.",
      comment: "Viewer: under the other Mac is locked, where this device may unlock it"
    )
  }

  static let password = String(
    localized: "Password",
    comment: "Viewer: the empty box where the other Mac's password is typed"
  )

  static func sentOnce(_ name: String) -> String {
    String(
      localized: "Echo types it on \(name) once and never saves it.",
      comment: "Viewer: under the box for the other Mac's password, that the password isn't kept"
    )
  }

  static let unlock = String(localized: "Unlock", comment: "Viewer: sends the password typed to the locked Mac")
  static func unlocking(_ name: String) -> String {
    String(
      localized: "Unlocking \(name)…",
      comment: "Viewer: in the emptied password field, while the password went and the other Mac checks it"
    )
  }

  static func unlockPath(_ thisDevice: String) -> String {
    String(
      localized: "Echo Settings › Devices › \(thisDevice.unbroken) › Unlock",
      comment: "Viewer: help line's path to the tick on the other Mac, in this device's menu, that lets it unlock"
    )
  }
  static let stillLocked = String(
    localized: "Still locked. Check the password and try again.",
    comment: "Viewer: the password typed didn't unlock the other Mac"
  )

  static let cantType = String(
    localized: "Echo can't type that password. It's too long, or has a character Echo can't type.",
    comment: "Viewer: the password typed can't be sent to the other Mac's lock screen"
  )

  static func waitingToUnlock(_ name: String) -> String {
    String(localized: "Waiting for \(name) to unlock…", comment: "Viewer: the wait while the other Mac is locked")
  }

  static func display(_ number: Int) -> String {
    String(localized: "Display \(number)", comment: "Viewer: a display with no name, by its place in the list")
  }

  static func display(_ name: String, _ number: Int) -> String {
    String(localized: "\(name) \(number)", comment: "Viewer: one of a few displays that share a name, numbered")
  }

  package static let takesControl = String(
    localized: "takes control",
    comment: "Main window: the hint as a picture arrives, after the control shortcut: ⌘ Esc on a Mac, ⌘ / on iOS"
  )

  static func controlNote(_ name: String) -> String {
    String(localized: "Your keys and clicks go to \(name)", comment: "Viewer: control note, before the key")
  }

  package static func needsAccessibility(_ name: String) -> String {
    String(
      localized: "To control \(name), turn on Accessibility for Echo there.",
      comment: "Viewer: the other Mac lacks Accessibility"
    )
  }

  package static func watchOnly(_ name: String) -> String {
    String(localized: "\(name) lets you watch, not control.", comment: "Viewer: the other Mac allowed watching only")
  }

  package static func clipboardNotAllowed(_ name: String) -> String {
    String(
      localized: "To copy from \(name), set Echo to Allow in Paste from Other Apps there.",
      comment: "Viewer: macOS there would ask before Echo reads the clipboard"
    )
  }

  static func delay(_ median: String, slowest: String) -> String {
    String(localized: "\(median) · \(slowest)", comment: "Stats: the typical delay, then the slowest twentieth's")
  }

  // The picture's sharpness in a word, then the encoder's number for it, lower being sharper.
  private static let sharpUpTo: UInt8 = 24
  private static let clearUpTo: UInt8 = 34

  static func sharpness(_ value: UInt8) -> String {
    value <= sharpUpTo
      ? String(localized: "Sharp", comment: "Stats: picture quality")
      : value <= clearUpTo
        ? String(localized: "Clear", comment: "Stats: picture quality")
        : String(localized: "Soft", comment: "Stats: picture quality")
  }

  static func qp(_ value: UInt8) -> String {
    let word = sharpness(value)
    return String(localized: "\(word) · \(String(value))", comment: "Stats: quality in a word, then its number")
  }

  static func lateFrames(_ count: Int) -> String {
    String(localized: "\(count) in 5 s", comment: "Stats: how many pictures were late in the last 5 seconds")
  }

  package static func perSecond(_ count: Int) -> String {
    String(localized: "\(count) a second", comment: "Stats: frames each second, beside Frames")
  }

  static func size(_ width: UInt32, _ height: UInt32) -> String {
    String(localized: "\(String(width)) × \(String(height))", comment: "Stats: the picture's size in pixels")
  }

  static func bytes(_ size: String) -> String {
    String(localized: "\(size)/s", comment: "Stats: bytes a second")
  }
}
