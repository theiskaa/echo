#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The watching bar on a phone, with Actions where its row holds it.
    static var watchingBarActions: WatchingBarState {
      var bar = SampleDevice.iPhone.samples { watchingBar }
      bar.actions = "Actions"
      return bar
    }

    /// The watching bar on a phone while the link is tried again: Take Control faded out in place, Actions live.
    static var watchingBarReconnecting: WatchingBarState {
      var bar = watchingBarActions
      bar.reconnecting = true
      return bar
    }

    /// The tip when a key of the row dimmed as the person watches is tapped.
    static let watchingTip = KeyRowTip(
      words: "Keys go to Studio once you take control.",
      open: "Take Control",
      action: .takeControl
    )

    /// The keys row as the person watches Studio, under the trackpad: Actions live, every other key quiet, waiting for
    /// control.
    static var keyRowWatching: KeyRowState {
      var row = keyRow
      for index in row.caps.indices where row.caps[index].key != .palette {
        row.caps[index].quiet = true
        row.caps[index].hint = "Take control to use"
      }
      return row
    }

    /// The row dimmed as the person watches, after a tap on one of its keys: the tip says how its keys go.
    static var keyRowWatchingTip: KeyRowState {
      keyRowWatching(tapped: true)
    }

    /// The row dimmed as the person watches, before or after a tap on one of its keys.
    ///
    /// - Parameter tapped: Whether a key was tapped, so the tip shows.
    /// - Returns: The row.
    static func keyRowWatching(tapped: Bool) -> KeyRowState {
      var row = keyRowWatching
      row.tip = tapped ? watchingTip : nil
      return row
    }

    /// Studio's picture watched over the trackpad, its row dimmed as the person watches, after a tap on one of its
    /// keys.
    static var mobileWatchingRowTip: MobileMainState {
      var state = mobileWatching
      state.picture?.trackpadRoom = true
      state.keys = keyRowWatchingTip
      return state
    }

    /// Studio's picture paused while the person watches and the link is tried again: the watching bar keeps its place,
    /// Take Control faded out in it and Actions live where the device's row holds it.
    static var mobileWatchingReconnecting: MobileMainState {
      var state = mobileShowing(mobilePaused)
      var bar = watchingBar
      bar.reconnecting = true
      state.picture?.watching = bar
      return state
    }
  }
#endif
