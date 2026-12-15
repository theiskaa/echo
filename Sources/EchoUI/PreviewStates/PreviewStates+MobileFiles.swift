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
      ]
    }

    /// The window over Studio's picture, controlled, with the keys row at its foot, and the files card in each state
    /// it takes on iOS.
    static var mobileFilesWindows: [PreviewSample<MobileMainState>] {
      mobileFilesCards.map { sample in
        var state = mobileShowing(sample.state)
        state.keys = keyRow
        state.windowItems?.keys = hideKeys
        return PreviewSample(name: sample.name, state: state)
      }
    }

    // Studio's picture, controlled, with `card` at its foot.
    private static func mobileFiles(_ card: CornerCardState, controlNote: Bool = false) -> MobilePictureState {
      var chrome = mobileControlled
      chrome.status = "Controlling"
      chrome.transfer = card
      return MobilePictureState(shape: displayShape, chrome: chrome, showsControlNote: controlNote)
    }
  }
#endif
