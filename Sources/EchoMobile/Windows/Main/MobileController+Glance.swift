#if DEBUG
  import EchoFront

  /// Asks from outside the window to show a Mac, which only a debug build launched to ask makes (``GlancePin``),
  /// as nothing else in the app asks yet. An ask is kept and settled only once the scene is active, so the
  /// scene's own step for a visit it paused comes first, and the paired Macs are read (``GlanceRule``); on a launch it
  /// wins over the Mac a scene made again would open. One that waits longer than ``GlanceRule/lasting`` is let go. It
  /// names a Mac and nothing more: the Mac is found in the window's own list and dialed as that says, watching, as
  /// every visit starts.
  extension MobileController {
    /// An ask came. It takes the place of one still kept.
    ///
    /// - Parameter ask: The Mac to show.
    func glance(_ ask: GlanceAsk) {
      glanceKept = (ask, clock.elapsed(), nil)
      settleGlance()
    }

    /// Settles the ask kept, if one is and it waits no longer; one too old to act on is let go.
    func settleGlance() {
      guard let kept = glanceKept, let step = glanceStep, step != .wait else {
        return
      }
      glanceKept = nil
      let asked = kept.since()
      take(step, counting: FirstPicture(asked: asked, listRead: kept.listRead.map { asked - $0 }))
    }

    /// The paired Macs were first read: an ask kept since before notes when, and is settled.
    ///
    /// - Returns: Whether an ask was kept and still stands, which wins over the Mac a scene made again would open.
    func settleGlanceOnList() -> Bool {
      guard let kept = glanceKept else {
        return false
      }
      glanceKept?.listRead = kept.since()
      let stands = glanceStep != .drop
      settleGlance()
      return stands
    }
  }
#endif
