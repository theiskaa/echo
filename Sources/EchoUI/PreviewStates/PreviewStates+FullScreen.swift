#if DEBUG
  extension PreviewStates {
    /// Full screen the first time: both sides stand, and the note says how they come.
    static let fullScreenFirst = FullScreenSidesState(
      exit: "Exit Full Screen",
      leading: FullScreenSidesState.Side(.keys, isOut: true),
      trailing: FullScreenSidesState.Side(.tools, isOut: true, exits: true),
      handles: [.leading: "Keys", .trailing: "Actions and tools"],
      note: FullScreenSidesState.Note(
        NoteCardState(
          title: "These hide at the sides",
          words: """
            To bring them back, tap the small handle there. To leave full screen, pinch in, or tap the round button.
            """,
          action: "Got It"
        ),
        act: .fullScreen(.understood),
        close: .fullScreen(.understood)
      )
    )

    /// The Mac's picture filling the glass, by the names the samples show it by: the handles alone over it, each
    /// side brought in, both the first time, and with what the sides open.
    static var mobileFullScreens: [PreviewSample<MobileMainState>] {
      let clean = variant(fullScreenFirst) {
        $0.leading?.isOut = false
        $0.trailing?.isOut = false
        $0.note = nil
      }
      let tools = variant(clean) { $0.trailing?.isOut = true }
      let talking = variant(tools) { ($0.leading, $0.handles) = (nil, [:]) }
      let keys = variant(clean) { $0.leading?.isOut = true }
      return [
        PreviewSample(name: "full-screen", state: mobileFullScreen(clean)),
        PreviewSample(name: "full-screen-tools", state: mobileFullScreen(tools)),
        PreviewSample(name: "full-screen-keys", state: mobileFullScreen(keys, windows: true)),
        PreviewSample(name: "full-screen-first", state: mobileFullScreen(fullScreenFirst)),
        PreviewSample(name: "full-screen-latched", state: mobileFullScreen(keys, row: keyRowLatched)),
        PreviewSample(name: "full-screen-all-keys", state: mobileFullScreen(keys, row: keyRowAllKeys)),
        PreviewSample(name: "full-screen-commands", state: mobileFullScreen(keys, row: keyRowCommandsAll)),
        PreviewSample(
          name: "full-screen-talk",
          state: mobileFullScreen(talking, row: keyRow(talking: talkWords))
        ),
        PreviewSample(
          name: "full-screen-windows",
          state: mobileFullScreen(keys, row: variant(keyRow) { $0.windows = windowCard }, windows: true)
        ),
        PreviewSample(
          name: "full-screen-watching",
          state: variant(mobileWatching) {
            $0.fullScreen = FullScreenSidesState(
              exit: fullScreenFirst.exit,
              leading: FullScreenSidesState.Side(.ways, exits: true),
              trailing: FullScreenSidesState.Side(.ways, isOut: true, exits: true),
              handles: [.leading: "Take Control", .trailing: "Take Control"]
            )
          }
        ),
        PreviewSample(
          name: "full-screen-typing",
          state: variant(mobileFullScreen(clean, row: keyRowTyping(keyRow))) {
            $0.fullScreen?.leading = nil
            $0.fullScreen?.handles = [:]
            $0.fullScreen?.trailing = FullScreenSidesState.Side(.exit, isOut: true, exits: true)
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
      state.fullScreen = full
      state.columns = .page
      if windows {
        state.windowItems?.windows = WindowsButtonState(title: windowCard.title, isOpen: row.windows != nil)
      }
      return state
    }
  }
#endif
