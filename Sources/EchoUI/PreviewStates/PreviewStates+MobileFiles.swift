#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The files card while files go to Studio from a phone or a tablet, two more waiting after them.
    static let mobileSending = CornerCardState(
      line: "Sending report.pdf to Studio…",
      detail: "and 2 more after it",
      progress: 0.4,
      percent: "40%",
      widestPercent: "100%",
      cancel: "Cancel",
      mark: .going
    )

    /// The files card while files copied on Studio wait for Bring, as they never come to a phone or a tablet by
    /// themselves.
    static let mobileBring = CornerCardState(
      line: "Bring 3 items here?",
      detail: "18 MB on Studio",
      action: "Bring",
      cancel: "Cancel",
      mark: .offered
    )

    /// The files card once a picture copied on Studio is on the device's clipboard, in the words of the device the
    /// samples are made for.
    static var mobileCopied: CornerCardState {
      CornerCardState(line: "Copied from Studio to this \(SampleDevice.current.name)'s clipboard.", mark: .done)
    }

    /// The files card as files copied on Studio are offered to a phone or a tablet, which can't keep them yet.
    static var mobileNotKept: CornerCardState {
      CornerCardState(
        line: "Files can't be saved on this \(SampleDevice.current.name) yet.",
        cancel: "Close",
        mark: .offered
      )
    }

    /// The files card once files going to Studio stopped as the connection dropped.
    static let mobileFailed = CornerCardState(
      line: "The connection dropped. report.pdf wasn't sent.",
      lineLimit: nil,
      mark: .problem
    )

    /// Studio's picture, controlled, with the files card in each state it takes on iOS: going, waiting for Bring,
    /// ended, failed. The control note shows over the card while files go, as it may as control begins.
    static var mobileFilesCards: [PreviewSample<MobilePictureState>] {
      [
        PreviewSample(name: "files-sending", state: mobileFiles(mobileSending, controlNote: true)),
        PreviewSample(name: "files-bring", state: mobileFiles(mobileBring)),
        PreviewSample(name: "files-copied", state: mobileFiles(mobileCopied)),
        PreviewSample(name: "files-failed", state: mobileFiles(mobileFailed)),
        PreviewSample(name: "files-not-kept", state: mobileFiles(mobileNotKept)),
      ]
    }

    /// The window over Studio's picture, controlled, with the keys row at its foot, and the files card in each state
    /// it takes on iOS; then with what else stands on the picture: the stats, a keyboard's lift, and the trackpad with
    /// its corner on either hand, over a display turned upright.
    static var mobileFilesWindows: [PreviewSample<MobileMainState>] {
      let alone = mobileFilesCards.map { sample in
        PreviewSample(name: sample.name, state: mobileFilesWindow(sample.state))
      }
      var stats = mobileFiles(mobileBring)
      stats.chrome.showsStats = true
      stats.chrome.statsLines = controlling.statsLines
      let lifted = mobileFiles(mobileFailed, lift: 160)
      return alone + [
        PreviewSample(name: "files-bring-stats", state: mobileFilesWindow(stats)),
        PreviewSample(name: "files-failed-lifted", state: mobileFilesWindow(lifted)),
        PreviewSample(name: "files-bring-pad", state: mobileFilesPad(mobileBring, leftHanded: false)),
        PreviewSample(name: "files-bring-pad-left", state: mobileFilesPad(mobileBring, leftHanded: true)),
        PreviewSample(name: "files-failed-pad", state: mobileFilesPad(mobileFailed, leftHanded: false)),
      ]
    }

    // The window over `picture`, with the keys row at its foot.
    private static func mobileFilesWindow(_ picture: MobilePictureState) -> MobileMainState {
      var state = mobileShowing(picture)
      state.keys = keyRow
      state.windowItems?.keys = hideKeys
      return state
    }

    // The window over a display turned upright, controlled with the trackpad, its corner on the hand given, and
    // `card` on the picture.
    private static func mobileFilesPad(_ card: CornerCardState, leftHanded: Bool) -> MobileMainState {
      var picture = mobileFiles(card)
      picture.shape = uprightDisplayShape
      picture.padPlaces.leftHanded = leftHanded
      var state = mobileShowing(picture)
      state.picture?.trackpadRoom = true
      return state
    }

    // Studio's picture, controlled, with `card` at its foot.
    private static func mobileFiles(
      _ card: CornerCardState,
      controlNote: Bool = false,
      lift: CGFloat = 0
    ) -> MobilePictureState {
      var chrome = mobileControlled
      chrome.status = "Controlling"
      chrome.transfer = card
      return MobilePictureState(shape: displayShape, chrome: chrome, showsControlNote: controlNote, lift: lift)
    }
  }
#endif
