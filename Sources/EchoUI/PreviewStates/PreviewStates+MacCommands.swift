#if DEBUG
  extension PreviewStates {
    /// Studio's own items: applying while the person controls it, greyed out under why while they only watch, and
    /// with Switch Apps alone greyed out while Tab is held down there.
    static var macCommandItems: [PreviewSample<MacItemsState>] {
      var held = macItems(sends: true)
      held.switchAppsSends = false
      return [
        PreviewSample(name: "Enabled", state: macItems(sends: true)),
        PreviewSample(name: "Disabled", state: macItems(sends: false)),
        PreviewSample(name: "Tab held", state: held),
      ]
    }

    /// Studio's own items, applying or greyed out under why.
    static func macItems(sends: Bool) -> MacItemsState {
      MacItemsState(
        name: "Studio",
        symbol: MacIcon.macStudio.symbol,
        switchApps: "Switch Apps",
        spotlight: "Spotlight",
        commands: [
          .init(command: .find, title: "Find"), .init(command: .closeWindow, title: "Close Tab or Window"),
          .init(command: .hideApp, title: "Hide App"), .init(command: .quitApp, title: "Quit App"),
        ],
        sends: sends,
        reason: sends ? nil : "Take control to use these"
      )
    }
  }
#endif
