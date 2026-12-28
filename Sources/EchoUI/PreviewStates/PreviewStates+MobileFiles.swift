#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The files card while files go to the Mac from a phone or a tablet, two more waiting after them.
    static let mobileSending = transferInProgress(
      "Sending report.pdf",
      percent: 40,
      detail: "2 more after it"
    )

    /// The files card while files copied on the Mac wait for Bring, as they come to a phone or a tablet only when the
    /// person asks.
    static let mobileBring = CornerCardState(
      line: "3 items copied",
      detail: "18 MB on Everly’s MacBook Pro",
      action: "Bring",
      cancel: "Cancel",
      mark: .offered
    )

    /// The files card once a picture copied on the Mac is on the device's clipboard, in the words of the device the
    /// samples are made for.
    static var mobileCopied: CornerCardState {
      CornerCardState(
        line: "Copied from Everly’s MacBook Pro to this \(SampleDevice.current.name)’s clipboard.",
        mark: .done
      )
    }

    /// The files card while three items copied on the Mac come, Bring pressed.
    static let mobileComing = transferInProgress("Getting 3 items from Everly’s MacBook Pro…", percent: 40)

    /// The files card once three items copied on the Mac are saved in its folder in Files, with Share….
    static let mobileSaved = CornerCardState(
      line: "3 items are in Files › Echo › Everly’s MacBook Pro.",
      action: "Share…",
      mark: .done
    )

    /// The files card when the files copied on the Mac don't fit on the device, in the words of the device the samples
    /// are made for.
    static var mobileNoRoom: CornerCardState {
      CornerCardState(
        line: "This \(SampleDevice.current.name) has no room for 18 MB. Nothing was brought.",
        lineLimit: nil,
        mark: .problem
      )
    }

    /// The Mac's picture, controlled, with the files card in each state it takes on iOS: going, waiting for Bring,
    /// coming, saved with Share…, ended, failed, and failed for no room.
    static var mobileFilesCards: [PreviewSample<MobilePictureState>] {
      [
        PreviewSample(name: "files-sending", state: mobileFiles(mobileSending)),
        PreviewSample(name: "files-bring", state: mobileFiles(mobileBring)),
        PreviewSample(name: "files-copied", state: mobileFiles(mobileCopied)),
        PreviewSample(name: "files-failed", state: mobileFiles(transferNotSent)),
        PreviewSample(name: "files-coming", state: mobileFiles(mobileComing)),
        PreviewSample(name: "files-saved", state: mobileFiles(mobileSaved)),
        PreviewSample(name: "files-no-room", state: mobileFiles(mobileNoRoom)),
      ]
    }

    /// The window over the Mac's picture, controlled, with the keys row at its foot, and the files card in each state
    /// it takes on iOS; then with what else shows with the picture: the stats, a keyboard's lift, and the trackpad with
    /// its corner on either hand, over a display turned upright.
    static var mobileFilesWindows: [PreviewSample<MobileMainState>] {
      let alone = mobileFilesCards.map { sample in
        PreviewSample(name: sample.name, state: mobileFilesWindow(sample.state))
      }
      let stats = variant(mobileFiles(mobileBring)) {
        $0.chrome.showsStats = true
        $0.chrome.statsLines = controlling.statsLines
        $0.chrome.padStats = padStats
      }
      let lifted = mobileFiles(transferNotSent, lift: 160)
      return alone + [
        PreviewSample(name: "files-bring-stats", state: mobileFilesWindow(stats)),
        PreviewSample(name: "files-watching-stats", state: mobileFilesWatchingStats),
        PreviewSample(name: "files-failed-lifted", state: mobileFilesWindow(lifted)),
        PreviewSample(name: "files-bring-pad", state: mobileFilesPad(mobileBring, leftHanded: false)),
        PreviewSample(name: "files-bring-pad-left", state: mobileFilesPad(mobileBring, leftHanded: true)),
        PreviewSample(name: "files-failed-pad", state: mobileFilesPad(transferNotSent, leftHanded: false)),
      ]
    }

    // The files card under the stats while the person only watches.
    private static var mobileFilesWatchingStats: MobileMainState {
      variant(mobileStats) { $0.picture?.chrome.transfer = transferNotSent }
    }

    // The window over `picture`, with the keys row at its foot.
    private static func mobileFilesWindow(_ picture: MobilePictureState) -> MobileMainState {
      var state = mobileShowing(picture)
      state.keys = keyRow
      state.windowItems = windowItems(keys: hideKeys, sends: true)
      return state
    }

    // The window over a display turned upright, controlled with the trackpad, its corner on the hand given, and
    // `card` showing.
    private static func mobileFilesPad(_ card: CornerCardState, leftHanded: Bool) -> MobileMainState {
      var picture = mobileFiles(card)
      picture.shape = uprightDisplayShape
      picture.padPlaces.leftHanded = leftHanded
      var state = mobileShowing(picture)
      state.picture?.trackpadRoom = true
      state.keys = keyRow
      return state
    }

    /// The Mac's picture, controlled with the trackpad under it, with files going to the Mac.
    static var mobileFilesOnPad: MobilePictureState {
      var picture = mobileFiles(mobileSending)
      picture.trackpadRoom = true
      return picture
    }

    // The Mac's picture, controlled, with `card` showing.
    private static func mobileFiles(_ card: CornerCardState, lift: CGFloat = 0) -> MobilePictureState {
      var chrome = mobileControlled
      chrome.transfer = card
      return MobilePictureState(shape: displayShape, chrome: chrome, lift: lift)
    }
  }
#endif
