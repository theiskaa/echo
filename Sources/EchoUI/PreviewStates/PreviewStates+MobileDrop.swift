#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The window over Studio's picture while another app drags files over it: controlled, its edge lit with the note
    /// to drop at its foot, over the keys row; and only watched, no edge, the note saying to take control first.
    static var mobileDropWindows: [PreviewSample<MobileMainState>] {
      var controlled = mobileControlled
      controlled.status = "Controlling"
      controlled.dropping = true
      controlled.note = "Drop to send to Studio"
      var watched = mobileWatched
      watched.note = "Take control to drop files there."
      var dropping = mobileShowing(MobilePictureState(shape: displayShape, chrome: controlled))
      dropping.keys = keyRow
      dropping.windowItems = windowItems(keys: hideKeys, sends: true)
      let refused = mobileShowing(MobilePictureState(shape: displayShape, chrome: watched))
      return [
        PreviewSample(name: "drop-controlling", state: dropping),
        PreviewSample(name: "drop-watching", state: refused),
      ]
    }
  }
#endif
