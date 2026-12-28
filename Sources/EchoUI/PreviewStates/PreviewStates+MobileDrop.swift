#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The window over the Mac's picture while another app drags files over it: controlled, its edge lit with the note
    /// to drop at its foot, over the keys row; and only watched, no edge, the note saying to take control first.
    static var mobileDropWindows: [PreviewSample<MobileMainState>] {
      [
        PreviewSample(name: "drop-controlling", state: mobileDropping),
        PreviewSample(name: "drop-watching", state: mobileDropRefused),
      ]
    }

    private static var mobileDropping: MobileMainState {
      let controlled = variant(mobileControlled) {
        $0.status = "Controlling"
        $0.dropping = true
        $0.note = "Drop to send to Everly’s MacBook Pro"
      }
      return variant(mobileShowing(MobilePictureState(shape: displayShape, chrome: controlled))) {
        $0.keys = keyRow
        $0.windowItems = windowItems(keys: hideKeys, sends: true)
      }
    }

    private static var mobileDropRefused: MobileMainState {
      let watched = variant(mobileWatched) { $0.note = "Take control to drop files there." }
      return mobileShowing(MobilePictureState(shape: displayShape, chrome: watched))
    }
  }
#endif
