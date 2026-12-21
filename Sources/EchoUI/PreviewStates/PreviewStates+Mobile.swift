#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The person's iPad Air in landscape, in points with More Space on.
    static let iPadSize = CGSize(width: 1373, height: 954)

    /// The sample whose connecting fails a moment after it shows, as a Mac that doesn't answer, and connects again on
    /// Try Again (``connectingLasts``).
    static let connectFails = "connect-fails"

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
        PreviewSample(name: "mac-unpaired", state: mobileUnpaired),
        PreviewSample(name: "mac-unpaired-tailscale", state: mobileUnpairedOnTailscale),
        PreviewSample(name: "mac-looking", state: mobileLooking),
        PreviewSample(name: "mac-cant-reach", state: mobileCantReach),
        PreviewSample(name: "mac-away", state: mobileNoRouteAway),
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
        PreviewSample(name: "add-local-network-off", state: mobileAdd(addMacLocalNetworkOff)),
        PreviewSample(name: "add-typed", state: mobileAdd(addMacTyped)),
        PreviewSample(name: "add-paired", state: mobileAddOnlyPaired),
        PreviewSample(name: "add-scan", state: mobileAdd(addMacScan)),
        PreviewSample(name: "add-scan-denied", state: mobileAdd(addMacScanDenied)),
        PreviewSample(name: "add-scan-restricted", state: mobileAdd(addMacScanRestricted)),
        PreviewSample(name: "add-scan-unavailable", state: mobileAdd(addMacScanUnavailable)),
        PreviewSample(name: "scan", state: mobileScanning(scanSheets[0].state)),
        PreviewSample(name: "scan-not-echo", state: mobileScanning(scanSheets[1].state)),
        PreviewSample(name: "scan-newer", state: mobileScanning(scanSheets[2].state)),
        PreviewSample(name: "scan-denied", state: mobileScanning(scanSheetDenied)),
        PreviewSample(name: "scanned-connecting", state: mobileScanning(scanWaits[0].state)),
        PreviewSample(name: "scanned-allow", state: mobileScanning(scanWaits[1].state)),
        PreviewSample(name: "scan-connecting", state: mobileScannedConnecting),
        PreviewSample(name: "scan-waiting", state: mobileScannedWaiting),
        PreviewSample(name: "connecting", state: mobileConnecting(connecting)),
        PreviewSample(name: "still-connecting", state: mobileConnecting(stillConnecting)),
        PreviewSample(name: connectFails, state: mobileConnecting(connecting)),
        PreviewSample(name: "code", state: mobilePairing(mobileCompare)),
        PreviewSample(name: "waiting-for-allow", state: mobilePairing(matched)),
        PreviewSample(name: "watching", state: mobileWatching),
        PreviewSample(name: "watching-row-tip", state: mobileWatchingRowTip),
        PreviewSample(name: "watching-reconnecting", state: mobileWatchingReconnecting),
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
        PreviewSample(name: "keys-long-shortcut", state: mobileKeys(keyRowLongShortcut)),
        PreviewSample(name: "keys-hardware", state: mobileKeys(keyRowHardware)),
        PreviewSample(name: litKeys, state: mobileKeys(keyRow)),
        PreviewSample(name: heldKeys, state: mobileKeys(keyRow)),
        PreviewSample(name: "keys-paste-tip", state: mobileKeys(keyRowPasteTip)),
        PreviewSample(name: "keys-paste-missed", state: mobileKeys(keyRowPasteMissed)),
        PreviewSample(name: "keys-strip", state: mobileKeysStrip(stripWaiting)),
        PreviewSample(name: "keys-strip-composing", state: mobileKeysStrip(stripComposing)),
        PreviewSample(name: "keys-strip-line-break", state: mobileKeysStrip(stripLineBreak)),
        PreviewSample(name: "keys-strip-moved", state: mobileKeysStrip(stripMoved)),
        PreviewSample(name: "keys-strip-hidden", state: mobileKeysStrip(stripHidden)),
        PreviewSample(name: "keys-strip-attempts", state: mobileKeysStrip(stripAttempts)),
        PreviewSample(name: "keys-strip-attempts-swapped", state: mobileKeysStrip(stripAttempts, row: keyRowSwapped)),
        PreviewSample(name: "keys-strip-live", state: mobileKeysStrip(stripLive)),
        PreviewSample(name: "keys-strip-line", state: mobileKeysStrip(stripLine)),
        PreviewSample(name: "keys-strip-line-long", state: mobileKeysStrip(stripLineLong)),
        PreviewSample(name: "keys-strip-line-longer", state: mobileKeysStrip(stripLineLonger)),
        PreviewSample(name: "keys-strip-line-empty", state: mobileKeysStrip(stripLineEmpty)),
        PreviewSample(name: "strip-line-alone", state: mobileStripAlone(stripLine)),
        PreviewSample(name: "strip-line-longer-alone", state: mobileStripAlone(stripLineLonger)),
        PreviewSample(name: "keys-latches-a", state: mobileKeys(keyRowLatchesA)),
        PreviewSample(name: "keys-latches-b", state: mobileKeys(keyRowLatchesB)),
        PreviewSample(name: "keys-paused", state: mobileKeysPaused),
        PreviewSample(name: "keys-lifted", state: mobileKeys(keyRow, lift: 40)),
        PreviewSample(name: "keys-actual", state: mobileKeysActualSize),
        PreviewSample(name: "keys-never-keyboard", state: mobileNeverKeyboard),
        PreviewSample(name: "paste-missed-note", state: mobilePasteMissedNote),
        PreviewSample(name: "touch-hint", state: mobileTouchHint),
        PreviewSample(name: "touch-note", state: mobileTouchNote),
        PreviewSample(name: "gesture-tip", state: mobileGestureTip),
        PreviewSample(name: "action-off", state: mobileActionOff),
        PreviewSample(name: "gestures", state: mobileWithGestures),
        PreviewSample(name: "watching-wide", state: mobileShowing(mobilePictures[0].state)),
        PreviewSample(name: "watching-tall", state: mobileShowing(mobilePictures[1].state)),
        PreviewSample(name: "watching-actual", state: mobileActualSize),
        PreviewSample(name: "watching-stats", state: mobileStats),
        PreviewSample(name: "watching-one-display", state: mobileOneDisplay),
        PreviewSample(name: "reconnecting", state: mobileShowing(mobilePaused)),
        PreviewSample(name: "locked", state: mobileMidVisit(locked, "Locked", dot: .waiting)),
        PreviewSample(name: "unlock", state: mobileMidVisit(lockedUnlock, "Locked", dot: .waiting)),
        PreviewSample(name: "unlock-sending", state: mobileMidVisit(lockedUnlockSending, "Locked", dot: .waiting)),
        PreviewSample(name: "unlock-still", state: mobileMidVisit(lockedUnlockStill, "Locked", dot: .waiting)),
        PreviewSample(
          name: "recording-off",
          state: mobileMidVisit(screenRecordingOff, "Waiting for Studio", dot: .waiting)
        ),
        PreviewSample(name: "reopening", state: mobileMidVisit(reopening, "Reconnecting", dot: .waiting)),
        PreviewSample(name: "picture-stopped", state: mobileMidVisit(pictureStopped, "No picture")),
        PreviewSample(name: "cant-decode", state: mobileMidVisit(mobileCantDecode, "No picture")),
        PreviewSample(name: "ended", state: mobileEnded(ended, "Ended")),
        PreviewSample(name: "cant-reach", state: mobileEnded(cantReach, "Can't reach")),
        PreviewSample(name: "lost", state: mobileEnded(lost, "Connection lost")),
        PreviewSample(name: "not-allowed", state: mobileEnded(mobileNotAllowed, "Not allowed")),
        PreviewSample(name: "lost-pairing", state: mobileEnded(mobileLostPairing, "Not paired")),
        PreviewSample(name: "other-key", state: mobileEnded(otherKey, "Not the paired Mac", dot: .waiting)),
        PreviewSample(name: "codes-differ", state: mobileEnded(mobileCodesDiffer, "Codes didn't match")),
        PreviewSample(name: "newer", state: mobileNewer),
        PreviewSample(name: "older", state: mobileEnded(mobileOlder, "Other version")),
        PreviewSample(name: "cant-draw", state: mobileEnded(mobileCantDraw, "No picture")),
        PreviewSample(name: "cant-start", state: mobileCantStart),
        PreviewSample(name: "settings", state: mobileWithSettings(mobileSettings)),
        PreviewSample(name: "settings-device", state: mobileWithSettings(mobileSettingsDeviceEditing)),
        PreviewSample(name: "settings-macs", state: mobileWithSettings(mobileSettings(at: [.section(.macs)]))),
        PreviewSample(name: "settings-empty", state: mobileWithSettings(mobileSettingsNoMacs)),
        PreviewSample(
          name: "settings-mac",
          state: mobileWithSettings(mobileSettings(at: [.section(.macs), .mac("Office")]))
        ),
        PreviewSample(name: "settings-mac-editing", state: mobileSettingsMacEditing),
        PreviewSample(name: "settings-keyboard", state: mobileWithSettings(mobileSettings(at: [.section(.keyboard)]))),
        PreviewSample(
          name: "settings-customize-keys",
          state: mobileWithSettings(mobileSettings(at: [.section(.keyboard), .customizeKeys]))
        ),
        PreviewSample(
          name: "settings-shortcut",
          state: mobileWithSettings(mobileSettings(at: [.section(.keyboard), .customizeKeys, .shortcut]))
        ),
        PreviewSample(name: "settings-recording", state: mobileWithSettings(mobileSettingsRecording)),
        PreviewSample(name: "settings-touch", state: mobileWithSettings(mobileSettings(at: [.section(.touch)]))),
        PreviewSample(
          name: "settings-gestures",
          state: mobileWithSettings(mobileSettings(at: [.section(.touch), .gestures]))
        ),
        PreviewSample(name: "settings-about", state: mobileWithSettings(mobileSettings(at: [.section(.about)]))),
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
          state: mobileSaving(savingMarks[2].state, note: savingHotNote, card: savingHot)
        ),
        PreviewSample(
          name: "saving-card-warm-off",
          state: mobileSaving(savingMarks[1].state, note: savingWarmNote, card: savingWarmOff)
        ),
        PreviewSample(name: "saving-stats", state: mobileSavingStats),
        PreviewSample(name: "settings-picture", state: mobileWithSettings(mobileSettings(at: [.section(.picture)]))),
        PreviewSample(name: "settings-picture-off", state: mobileWithSettings(mobileSettingsSaveEnergyOff)),
      ] + mobileScanEndings + [PreviewSample(name: "scan-other-mac", state: mobileScanOtherMac)] + mobileFilesWindows
        + mobileDropWindows
        + mobilePalettes
    }
  }
#endif
