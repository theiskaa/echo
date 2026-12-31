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

    /// What the ask kept from outside the window comes to now (``GlanceRule``).
    private var glanceStep: GlanceStep? {
      glanceKept.map { kept in
        GlanceRule.step(
          for: kept.ask,
          age: kept.since(),
          sceneActive: isActive,
          paired: pairedRead ? search.directory.paired.map(\.choiceID) : nil,
          lastOpened: preferences.lastOpened,
          visiting: visit?.shown.flatMap { $0.ended ? nil : $0.choiceID },
          left: preferences.left,
          now: now()
        )
      }
    }

    /// Does what an ask from outside the window came to. A Mac is opened as its row's Open opens it, whatever the last
    /// look said of it, and leaving its visit lands on the home. Whatever stood over the window gives way, the scan
    /// sheet, Settings and Help › Gestures, and the visit the stage left is kept no longer.
    ///
    /// - Parameters:
    ///   - step: What it came to.
    ///   - first: What came before the dial, on the way to the first picture of a Mac it opens.
    func take(_ step: GlanceStep, counting first: FirstPicture) {
      switch step {
      case .wait, .drop:
        return
      case .show:
        showVisit()
      case .add:
        backToList()
      case .home:
        backToList()
      case .page(let choiceID):
        select(choiceID: choiceID)
      case .open(let choiceID, let scale):
        if let mac = search.directory.listed.first(where: { $0.choiceID == choiceID }), mac.address != nil {
          open(mac, from: .list, at: scale, counting: first)
        } else {
          // A paired Mac whose address another now answers at has no dial: its page says so.
          select(choiceID: choiceID)
        }
      }
      settings.close()
      scan.close()
      clearWindow()
      _ = stage?.takeLeft(now: now())
      // Adding a Mac is its sheet, which goes up once whatever stood over the window gave way.
      if step == .add {
        addMac()
      }
    }

    // The page of the paired Mac known by `choiceID` comes in front, as its row chosen in the list brings it.
    private func select(choiceID: String) {
      if let mac = search.directory.listed.first(where: { $0.choiceID == choiceID }) {
        select(mac.id)
      }
    }
  }
#endif
