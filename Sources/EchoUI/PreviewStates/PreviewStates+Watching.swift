#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The watching bar once a hardware keyboard was used: the control shortcut beside Take Control.
    static var watchingBarKeys: WatchingBarState {
      variant(watchingBar) { $0.keys = "⌘ /" }
    }

    /// The watching bar while the link is tried again: Take Control grey in place, Actions live.
    static var watchingBarReconnecting: WatchingBarState {
      variant(watchingBar) { $0.reconnecting = true }
    }

    /// The person is back after some minutes away, having controlled the Mac: it is reached again, to watch.
    static var mobileWatchingBack: MobileMainState {
      variant(mobileWatchingReconnecting) {
        $0.picture?.search = PadSearchState(
          title: "Reconnecting to Everly’s MacBook Pro",
          detail: "You were away for 6 minutes. It opens to watch. Take control when you’re ready.",
          showsDetail: true
        )
      }
    }

    /// The Mac's picture paused while the person watches and the link is tried again: the watching bar keeps its place,
    /// Take Control grey in it and Actions live.
    static var mobileWatchingReconnecting: MobileMainState {
      var state = mobileShowing(mobilePaused)
      var bar = watchingBar
      bar.reconnecting = true
      state.picture?.watching = bar
      return state
    }
  }
#endif
