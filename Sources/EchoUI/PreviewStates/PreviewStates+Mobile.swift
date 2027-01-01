#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The person's iPad Air in landscape, in points with More Space on.
    static let iPadSize = CGSize(width: 1373, height: 954)

    /// The sample whose connecting fails a moment after it shows, as a Mac that doesn't answer, and connects again on
    /// Try Again (``connectingLasts``).
    static let connectFails = "connect-fails"

    /// The home whose Macs, opened, connect for a moment and then show their picture, watched or controlled as they
    /// were opened (``arrivesAfter``).
    static let connectArrives = "connect-arrives"

    /// How long a Mac opened in the sample by ``connectArrives`` connects before its picture comes.
    static let arrivesAfter = Duration.seconds(1)

    /// How long the sample by ``connectFails`` connects before it fails.
    static let connectingLasts = Duration.seconds(3)

    /// The sample whose keys row has its arrow going (``keyRowLitBeat``).
    static let litKeys = "keys-lit"

    /// The sample whose keys row has its joystick held, its dial up and its right arrow going (``keyRowHeldBeat``).
    static let heldKeys = "keys-held"

    /// Every state of the window on iOS, each under the short name a debug build shows it by.
    static var mobileMains: [PreviewSample<MobileMainState>] {
      mobileHomes + [
        PreviewSample(name: "mac", state: mobileHome),
        PreviewSample(name: "mac-row-editing", state: mobileRowEditing),
        PreviewSample(name: "mac-page-editing", state: mobilePageEditing),
        PreviewSample(name: "mac-forget-failed", state: mobileForgetFailed),
        PreviewSample(name: "mac-unpaired", state: mobileUnpaired),
        PreviewSample(name: "mac-unpaired-tailscale", state: mobileUnpairedOnTailscale),
        PreviewSample(name: "mac-looking", state: mobileLooking),
        PreviewSample(name: "mac-cant-reach", state: mobileCantReach),
        PreviewSample(name: "mac-away", state: mobileNoRouteAway),
        PreviewSample(name: "mac-local-network-off", state: mobileLocalNetworkOff),
        PreviewSample(name: "mac-not-sharing", state: mobileMac(mobileNotSharingPage, in: withWork(homeNotSharing))),
        PreviewSample(name: "mac-other-key", state: mobileMac(mobileOtherKeyPage, in: withWork(homeOtherKey))),
        PreviewSample(
          name: "mac-offline",
          state: mobileMac(mobileOfflinePage, in: [homeWork, homeStudio, homeOffline])
        ),
        PreviewSample(name: "mac-open-here", state: mobileMac(mobileOpenHerePage)),
        PreviewSample(name: "opening", state: mobileOpening),
        PreviewSample(name: "first-launch", state: mobileFirstLaunch),
        PreviewSample(name: "add-found", state: mobileAdd(addMacFound)),
        PreviewSample(name: "add-found-tailscale", state: mobileAdd(addMacFoundBoth)),
        PreviewSample(name: "add-none", state: mobileAdd(addMacNone)),
        PreviewSample(name: "add-looking", state: mobileAdd(addMacLooking)),
        PreviewSample(name: "add-local-network-off", state: mobileAdd(addMacLocalNetworkOff)),
        PreviewSample(name: "add-typed", state: mobileAdd(addMacTyped)),
        PreviewSample(name: "add-typed-wrong", state: mobileAdd(addMacTypedWrong)),
        PreviewSample(name: "add-paired", state: mobileAddOnlyPaired),
        PreviewSample(name: "add-scan", state: mobileAdd(addMacScan)),
        PreviewSample(name: "add-scan-denied", state: mobileAdd(addMacScanDenied)),
        PreviewSample(name: "add-scan-restricted", state: mobileAdd(addMacScanRestricted)),
        PreviewSample(name: "add-scan-unavailable", state: mobileAdd(addMacScanUnavailable)),
        PreviewSample(name: "scan", state: mobileScanning(scanSheets[0].state)),
        PreviewSample(name: "scan-not-echo", state: mobileScanning(scanSheets[1].state)),
        PreviewSample(name: "scan-newer", state: mobileScanning(scanSheets[2].state)),
        PreviewSample(name: "scan-denied", state: mobileScanning(scanSheetDenied)),
        PreviewSample(name: "scan-other-ways", state: mobileScanning(scanSheetOtherWays)),
        PreviewSample(name: "scan-name", state: mobileScanning(scanSheetName)),
        PreviewSample(name: "scanned-connecting", state: mobileScanning(scanWaits[0].state)),
        PreviewSample(name: "scanned-allow", state: mobileScanning(scanWaits[1].state)),
        PreviewSample(name: "scan-connecting", state: mobileScannedConnecting),
        PreviewSample(name: "scan-waiting", state: mobileScannedWaiting),
        PreviewSample(name: "connecting", state: mobileConnecting(connecting)),
        PreviewSample(name: "still-connecting", state: mobileConnecting(stillConnecting)),
        PreviewSample(name: connectFails, state: mobileConnecting(connecting)),
        PreviewSample(name: connectArrives, state: mobileHome),
        PreviewSample(name: "code", state: mobilePairing(mobileCompare)),
        PreviewSample(name: "waiting-for-allow", state: mobilePairing(mobileMatched)),
        PreviewSample(name: "watching", state: mobileWatching),
        PreviewSample(name: "watching-reconnecting", state: mobileWatchingReconnecting),
        PreviewSample(name: "watching-back", state: mobileWatchingBack),
        PreviewSample(name: "controlling", state: mobileControlling),
        PreviewSample(name: "lesson-move", state: mobileTrackpadLesson(0)),
        PreviewSample(name: "lesson-click", state: mobileTrackpadLesson(1)),
        PreviewSample(name: "lesson-scroll", state: mobileTrackpadLesson(2)),
        PreviewSample(name: "lesson-right-click", state: mobileTrackpadLesson(3)),
        PreviewSample(name: "lesson-drag", state: mobileTrackpadLesson(4)),
        PreviewSample(name: "lesson-regrip", state: mobileTrackpadLesson(5)),
        PreviewSample(name: "lesson-drop", state: mobileTrackpadLesson(6)),
        PreviewSample(name: "pad-locked", state: mobileTrackpadLocked),
        PreviewSample(name: "controlling-switch-line", state: mobileSwitchLine),
        PreviewSample(name: "controlling-view-menu", state: mobileViewMenu),
        PreviewSample(name: "keys", state: mobileKeys(keyRow)),
        PreviewSample(name: "keys-latched", state: mobileKeys(keyRowLatched)),
        PreviewSample(name: "keys-swapped", state: mobileKeys(keyRowSwapped)),
        PreviewSample(name: "keys-all", state: mobileKeys(keyRowAllKeys)),
        PreviewSample(name: "keys-commands", state: mobileKeys(keyRowCommands)),
        PreviewSample(name: "keys-commands-tap", state: mobileKeys(keyRowCommandsTap)),
        PreviewSample(name: "keys-commands-all", state: mobileKeys(keyRowCommandsAll)),
        PreviewSample(name: "keys-pinned", state: mobileKeys(keyRowPinned)),
        PreviewSample(name: "keys-arranged", state: mobileKeys(keyRowArranged)),
        PreviewSample(name: "keys-windows", state: mobileWindowKeys(opens: false)),
        PreviewSample(name: "keys-windows-open", state: mobileWindowKeys(opens: true)),
        PreviewSample(name: "keys-long-shortcut", state: mobileKeys(keyRowLongShortcut)),
        PreviewSample(name: "keys-hardware", state: mobileKeys(keyRowHardware)),
        PreviewSample(name: litKeys, state: mobileKeys(keyRow)),
        PreviewSample(name: heldKeys, state: mobileKeys(keyRow)),
        PreviewSample(name: "talk-ready", state: mobileKeys(keyRow(talking: talkReady))),
        PreviewSample(name: "talk-listening", state: mobileKeys(keyRow(talking: talkListening))),
        PreviewSample(name: "talk-words", state: mobileKeys(keyRow(talking: talkWords))),
        PreviewSample(name: "talk-return", state: mobileKeys(keyRow(talking: talkReturn))),
        PreviewSample(name: "talk-long", state: mobileKeys(keyRow(talking: talkLong))),
        PreviewSample(name: "talk-smallest", state: mobileKeys(keyRow(talking: talkSmallest))),
        PreviewSample(name: "talk-largest", state: mobileKeys(keyRow(talking: talkLargest))),
        PreviewSample(name: "talk-right-to-left", state: mobileKeys(keyRow(talking: talkRightToLeft))),
        PreviewSample(name: "talk-hardware", state: mobileKeys(keyRowHardwareTalking)),
        PreviewSample(name: "keys-paste-tip", state: mobileKeys(keyRowPasteTip)),
        PreviewSample(name: "keys-paste-missed", state: mobileKeys(keyRowPasteMissed)),
        PreviewSample(name: "keys-strip", state: mobileKeysStrip(stripWaiting)),
        PreviewSample(name: "keys-strip-composing", state: mobileKeysStrip(stripComposing)),
        PreviewSample(name: "keys-strip-paused", state: mobileKeysStrip(stripPaused)),
        PreviewSample(name: "keys-strip-ahead", state: mobileKeysStrip(stripAhead)),
        PreviewSample(name: "keys-strip-line-break", state: mobileKeysStrip(stripLineBreak)),
        PreviewSample(name: "keys-strip-moved", state: mobileKeysStrip(stripMoved)),
        PreviewSample(name: "keys-strip-hidden", state: mobileKeysStrip(stripHidden)),
        PreviewSample(name: "keys-strip-attempts", state: mobileKeysStrip(stripAttempts)),
        PreviewSample(name: "keys-strip-refused", state: mobileKeysStrip(stripRefused)),
        PreviewSample(name: "keys-strip-attempt-edited", state: mobileKeysStrip(stripAttemptEdited)),
        PreviewSample(name: "keys-strip-attempts-swapped", state: mobileKeysStrip(stripAttempts, row: keyRowSwapped)),
        PreviewSample(name: "keys-strip-live", state: mobileKeysStrip(stripLive)),
        PreviewSample(name: "keys-strip-line", state: mobileKeysStrip(stripLine)),
        PreviewSample(name: "keys-strip-line-long", state: mobileKeysStrip(stripLineLong)),
        PreviewSample(name: "keys-strip-line-longer", state: mobileKeysStrip(stripLineLonger)),
        PreviewSample(name: "keys-strip-line-empty", state: mobileKeysStrip(stripLineEmpty)),
        PreviewSample(name: "keys-strip-fixing", state: mobileKeysStrip(stripFixing)),
        PreviewSample(name: "keys-strip-fixing-long", state: mobileKeysStrip(stripFixingLong)),
        PreviewSample(name: "strip-line-alone", state: mobileStripAlone(stripLine)),
        PreviewSample(name: "strip-line-longer-alone", state: mobileStripAlone(stripLineLonger)),
        PreviewSample(name: "keys-latches-a", state: mobileKeys(keyRowLatchesA)),
        PreviewSample(name: "keys-latches-b", state: mobileKeys(keyRowLatchesB)),
        PreviewSample(name: "keys-lifted", state: mobileKeys(keyRow, lift: 40)),
        PreviewSample(name: "keys-actual", state: mobileKeysActualSize),
        PreviewSample(name: "keys-never-keyboard", state: mobileNeverKeyboard),
        PreviewSample(name: "paste-missed-note", state: mobilePasteMissedNote),
        PreviewSample(name: "touch-hint", state: mobileTouchHint),
        PreviewSample(name: "gesture-tip", state: mobileGestureTip),
        PreviewSample(name: "action-off", state: mobileActionOff),
        PreviewSample(name: "gestures", state: mobileWithGestures),
        PreviewSample(name: "watching-wide", state: mobileShowing(mobilePictures[0].state)),
        PreviewSample(name: "watching-tall", state: mobileShowing(mobilePictures[1].state)),
        PreviewSample(name: "watching-actual", state: mobileActualSize),
        PreviewSample(name: "watching-stats", state: mobileStats),
        PreviewSample(name: "controlling-stats", state: mobileStatsControlled),
        PreviewSample(name: "watching-one-display", state: mobileOneDisplay),
        PreviewSample(name: "reconnecting", state: mobileKeysPaused),
        PreviewSample(name: "locked", state: mobileMidVisit(locked, "Locked", dot: .waiting)),
        PreviewSample(name: "unlock", state: mobileMidVisit(lockedUnlock, "Locked", dot: .waiting)),
        PreviewSample(name: "unlock-sending", state: mobileMidVisit(lockedUnlockSending, "Locked", dot: .waiting)),
        PreviewSample(name: "unlock-still", state: mobileMidVisit(lockedUnlockStill, "Locked", dot: .waiting)),
        PreviewSample(
          name: "recording-off",
          state: mobileMidVisit(mobileRecordingOff, "Waiting", dot: .waiting)
        ),
        PreviewSample(name: "reopening", state: mobileMidVisit(mobileReopening, "Reconnecting…", dot: .waiting)),
        PreviewSample(name: "picture-stopped", state: mobileMidVisit(mobilePictureStopped, "No picture")),
        PreviewSample(name: "cant-decode", state: mobileMidVisit(mobileCantDecode, "No picture")),
        PreviewSample(name: "ended", state: mobileEnded(ended, "Ended")),
        PreviewSample(name: "other-account", state: mobileEnded(otherAccount, "Ended")),
        PreviewSample(name: "cant-reach", state: mobileEnded(cantReach, "Can’t reach")),
        PreviewSample(name: "lost", state: mobileEnded(lost, "Connection lost")),
        PreviewSample(name: "not-allowed", state: mobileEnded(mobileNotAllowed, "Not allowed")),
        PreviewSample(name: "lost-pairing", state: mobileEnded(mobileLostPairing, "Not paired")),
        PreviewSample(name: "other-key", state: mobileEnded(otherKey, "Not the paired device", dot: .waiting)),
        PreviewSample(name: "codes-differ", state: mobileEnded(mobileCodesDiffer, "Codes didn’t match")),
        PreviewSample(name: "newer", state: mobileNewer),
        PreviewSample(name: "older", state: mobileEnded(mobileOlder, "Other version")),
        PreviewSample(name: "cant-draw", state: mobileEnded(mobileCantDraw, "No picture")),
        PreviewSample(name: "cant-start", state: mobileCantStart),
        PreviewSample(name: "settings", state: mobileWithSettings(mobileSettings)),
        PreviewSample(name: "settings-device", state: mobileWithSettings(mobileSettingsDeviceEditing)),
        PreviewSample(name: "settings-keyboard", state: mobileWithSettings(mobileSettings(at: [.section(.keyboard)]))),
        PreviewSample(name: "settings-talk-smallest", state: mobileWithSettings(mobileSettings(talking: .smallest))),
        PreviewSample(name: "settings-talk-largest", state: mobileWithSettings(mobileSettings(talking: .largest))),
        PreviewSample(
          name: "settings-customize-keys",
          state: mobileWithSettings(mobileSettings(at: [.section(.keyboard), .customizeKeys(.row)]))
        ),
        PreviewSample(
          name: "settings-shortcut",
          state: mobileWithSettings(mobileSettings(at: [.section(.keyboard), .customizeKeys(.row), .shortcut]))
        ),
        PreviewSample(name: "settings-recording", state: mobileWithSettings(mobileSettingsRecording)),
        PreviewSample(
          name: "settings-full-screen-keys",
          state: mobileWithSettings(mobileSettings(at: [.section(.fullScreen), .customizeKeys(.sides)]))
        ),
        PreviewSample(
          name: "settings-full-screen",
          state: mobileWithSettings(mobileSettings(at: [.section(.fullScreen)]))
        ),
        PreviewSample(name: "settings-touch", state: mobileWithSettings(mobileSettings(at: [.section(.touch)]))),
        PreviewSample(
          name: "settings-gestures",
          state: mobileWithSettings(mobileSettings(at: [.section(.touch), .gestures]))
        ),
        PreviewSample(name: "saving-leaf", state: mobileSaving(savingMarks[0].state)),
        PreviewSample(name: "saving-warm", state: mobileSaving(savingMarks[1].state)),
        PreviewSample(name: "saving-hot", state: mobileSaving(savingMarks[2].state, note: savingHotNote)),
        PreviewSample(name: "saving-warm-off", state: mobileSaving(savingMarks[1].state, note: savingWarmNote)),
        PreviewSample(name: "saving-card-low-power", state: mobileSaving(savingMarks[0].state, card: savingLowPower)),
        PreviewSample(
          name: "saving-card-low-data",
          state: mobileSaving(savingMark("leaf.fill", .chosen, "Low Data Mode is on"), card: savingLowData)
        ),
        PreviewSample(name: "saving-card-warm", state: mobileSaving(savingMarks[1].state, card: savingWarm)),
        PreviewSample(
          name: "saving-card-hot",
          state: mobileSaving(savingMarks[2].state, card: savingHot)
        ),
        PreviewSample(name: "saving-stats", state: mobileSavingStats),
        PreviewSample(name: "settings-save-energy-off", state: mobileWithSettings(mobileSettingsSaveEnergyOff)),
      ] + mobileScanEndings + [PreviewSample(name: "scan-other-mac", state: mobileScanOtherMac)] + mobileFilesWindows
        + windowCards.map { PreviewSample(name: $0.name, state: mobileWindows($0.state)) }
        + mobileFullScreens
        + mobileDropWindows
        + mobilePalettes
        + mobileIntroductions.map { page in
          PreviewSample(name: page.name, state: mobileIntroducing(page.state))
        }
    }
  }
#endif
