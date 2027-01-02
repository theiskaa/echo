#if DEBUG
  extension PreviewStates {
    /// Full screen the first time: both sides stand, and the note says how they come.
    static let fullScreenFirst = FullScreenSidesState(
      exit: "Exit Full Screen",
      leading: FullScreenSidesState.Side(.keys, isOut: true),
      trailing: FullScreenSidesState.Side(.tools, isOut: true),
      handle: FullScreenSidesState.Handle(side: .trailing, name: "Show Controls"),
      note: FullScreenSidesState.Note(
        NoteCardState(
          title: "These hide at the sides",
          words: """
            To bring them back, tap the small handle. To leave full screen, pinch in, or tap the round button.
            """,
          action: "Got It"
        ),
        act: .fullScreen(.understood),
        close: .fullScreen(.understood)
      )
    )

    /// The card of what the person says, at the glass's foot.
    static let fullScreenTalk = FullScreenSidesState.Talk(place: TalkPlace(), move: "Move to Top", size: "Card Size")

    /// The Mac's picture filling the glass, by the names the samples show it by: the handle alone over it, both
    /// sides brought in, the first time too, and with what the sides open.
    static var mobileFullScreens: [PreviewSample<MobileMainState>] {
      let clean = variant(fullScreenFirst) {
        $0.leading?.isOut = false
        $0.trailing?.isOut = false
        $0.note = nil
      }
      let sides = variant(fullScreenFirst) { $0.note = nil }
      let talking = variant(clean) {
        $0.handle = nil
        $0.talk = fullScreenTalk
      }
      let left = variant(talking) { $0.talk?.place = TalkPlace(x: 1, y: 0, width: 360, height: 180) }
      return [
        PreviewSample(name: "full-screen", state: mobileFullScreen(clean)),
        PreviewSample(name: "full-screen-sides", state: mobileFullScreen(sides, windows: true)),
        PreviewSample(
          name: "full-screen-own-tools",
          state: mobileFullScreen(
            sides,
            row: variant(keyRow) { $0.right = [.command, .paste] + $0.right },
            windows: true
          )
        ),
        PreviewSample(name: "full-screen-first", state: mobileFullScreen(fullScreenFirst)),
        PreviewSample(name: "full-screen-latched", state: mobileFullScreen(sides, row: keyRowLatched)),
        PreviewSample(name: "full-screen-all-keys", state: mobileFullScreen(sides, row: keyRowAllKeys)),
        PreviewSample(name: "full-screen-commands", state: mobileFullScreen(sides, row: keyRowCommandsAll)),
        PreviewSample(
          name: "full-screen-tip",
          state: mobileFullScreen(sides, row: variant(keyRow) { $0.tip = pasteMissedTip })
        ),
        PreviewSample(
          name: "full-screen-paused",
          state: variant(mobileFullScreen(sides, row: variant(keyRow) { $0.isEnabled = false })) {
            $0.picture = mobilePaused
            $0.strip = stripAhead
          }
        ),
        PreviewSample(
          name: "full-screen-talk",
          state: mobileFullScreen(talking, row: keyRow(talking: talkWords))
        ),
        PreviewSample(
          name: "full-screen-talk-left",
          state: mobileFullScreen(left, row: keyRow(talking: talkLong))
        ),
        PreviewSample(
          name: "full-screen-unsent",
          state: variant(mobileFullScreen(clean)) { $0.strip = stripUnsent }
        ),
        PreviewSample(
          name: "full-screen-windows",
          state: mobileFullScreen(sides, row: variant(keyRow) { $0.windows = windowCard }, windows: true)
        ),
        PreviewSample(
          name: "full-screen-watching",
          state: variant(mobileWatching) {
            $0.fullScreen = FullScreenSidesState(
              exit: fullScreenFirst.exit,
              trailing: FullScreenSidesState.Side(.ways, isOut: true),
              handle: fullScreenFirst.handle
            )
          }
        ),
        PreviewSample(
          name: "full-screen-typing",
          state: variant(mobileFullScreen(clean, row: keyRowTyping(keyRow))) {
            $0.fullScreen?.leading = nil
            $0.fullScreen?.handle = nil
            $0.fullScreen?.trailing = FullScreenSidesState.Side(.exit, isOut: true)
          }
        ),
      ]
    }

    // The Mac controlled in full screen.
    private static func mobileFullScreen(
      _ full: FullScreenSidesState,
      row: KeyRowState = keyRow,
      windows: Bool = false
    ) -> MobileMainState {
      var state = mobileKeys(row)
      // The keys row's own, as the app's stay whatever keys the person has at the sides.
      state.picture?.rowCards = keyRow.cards
      state.fullScreen = full
      state.columns = .page
      if windows {
        state.windowItems?.windows = WindowsButtonState(title: windowCard.title, isOpen: row.windows != nil)
      }
      return state
    }
  }
#endif
