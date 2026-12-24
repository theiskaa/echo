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

    /// Studio's picture paused while the person watches and the link is tried again: the watching bar keeps its place,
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
