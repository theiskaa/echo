#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The watching bar on a phone, with Actions where its row holds it.
    static var watchingBarActions: WatchingBarState {
      var bar = SampleDevice.iPhone.samples { watchingBar }
      bar.actions = "Actions"
      return bar
    }

    /// The watching bar on a phone once a hardware keyboard was used: the control shortcut beside Take Control.
    static var watchingBarKeys: WatchingBarState {
      variant(watchingBarActions) { $0.keys = "⌘ /" }
    }

    /// The watching bar on a phone while the link is tried again: Take Control grey in place, Actions live.
    static var watchingBarReconnecting: WatchingBarState {
      variant(watchingBarActions) { $0.reconnecting = true }
    }

    /// Studio's picture paused while the person watches and the link is tried again: the watching bar keeps its place,
    /// Take Control grey in it and Actions live where the device's row holds it.
    static var mobileWatchingReconnecting: MobileMainState {
      var state = mobileShowing(mobilePaused)
      var bar = watchingBar
      bar.reconnecting = true
      state.picture?.watching = bar
      return state
    }
  }
#endif
