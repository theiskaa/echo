import EchoFront

extension MainMenuActions {
  /// The main menu's items bound to the app: a visit's commands go through the main window's controller, as the menu
  /// gives them, the picture's own through its pane, and the sidebar's item to Settings or the main window, whichever
  /// is key, and Settings' own items to Settings. The main window's sidebar rests while the introduction is over it,
  /// and so do Pair…, Open and Look Again. Pair… chooses its page before the window comes forward, so the window comes
  /// with it.
  ///
  /// - Parameters:
  ///   - main: The main window's controller, with the app's state, the person's choices and the picture.
  ///   - settings: Settings, whose sidebar the item shows or hides while Settings is key; only opening it makes it.
  ///   - mainIsKey: Whether the main window is the key window.
  ///   - sheetIsKey: Whether a sheet of the main window's is, as the question before forgetting a Mac.
  ///   - checkUpdates: Checks for a newer Echo.
  ///   - showWindow: Brings the main window forward.
  init(
    main: MainController,
    settings: Later<SettingsController>,
    mainIsKey: @escaping () -> Bool,
    sheetIsKey: @escaping () -> Bool,
    checkUpdates: @escaping () -> Void,
    showWindow: @escaping () -> Void
  ) {
    let echo = main.echo
    let pane = main.pane
    self.init(
      settings: { settings.now.show() },
      checkUpdates: checkUpdates,
      viewer: { echo.viewer?.visit.menu },
      controlShortcut: { main.preferences.controlShortcut },
      send: { main.handle($0, from: .menu) },
      sound: { echo.viewer?.visit.toggleSound() },
      zoom: { pane.step(in: $0) },
      sidebarShown: {
        settings.made?.sidebarShown ?? (mainIsKey() && !main.preferences.isIntroducing ? main.sidebarShown : nil)
      },
      toggleSidebar: {
        if let settings = settings.made, settings.sidebarShown != nil {
          settings.toggleSidebar()
        } else if !main.preferences.isIntroducing {
          main.toggleSidebar()
        }
      },
      settingsMenu: { settings.made?.menu },
      settingsSend: { settings.made?.send($0) },
      showWindow: showWindow,
      macName: { echo.viewer?.visit.macMenuName },
      macAvailability: { echo.viewer?.visit.macAvailability(reaches: pane.isControlling, holding: pane.holdsKeys) },
      run: { pane.run($0) },
      spotlight: { pane.spotlight() },
      leaveTitle: { echo.viewer?.visit.leaveTitle },
      pairingShows: { main.pairingShows },
      addMac: {
        main.send(.select(.add))
        showWindow()
      },
      addMacApplies: {
        !main.preferences.isIntroducing && !((mainIsKey() || sheetIsKey()) && main.pairingShows)
      },
      open: {
        if let open = main.state.open {
          main.send(open)
        }
      },
      openApplies: { mainIsKey() && main.state.open != nil },
      lookAgain: { main.send(.lookAgain) },
      lookAgainApplies: { !main.preferences.isIntroducing && !main.onStage && echo.canLook && !echo.isLooking }
    )
  }
}
