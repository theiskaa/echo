#if DEBUG
  extension PreviewStates {
    static let banner = BannerState(
      title: "Maya's iMac is connected",
      detail: "Controlling this Mac · since 10:31",
      stop: "Stop"
    )

    /// The Mac connected asks to hear this one.
    static let bannerAskingToHear = BannerState(
      title: "Maya's iMac is connected",
      detail: "Controlling this Mac · since 10:31",
      stop: "Stop",
      ask: BannerState.Ask(
        id: 1,
        line: """
          Maya's iMac asks to hear this Mac. It would hear everything this Mac plays: other apps, alerts and calls \
          too. Your answer is kept for next time; you can change it in Settings › Devices.
          """,
        deny: "Don't Allow",
        allow: "Allow"
      )
    )

    /// Screen Recording off here, never asked for.
    static let bannerNoPicture = BannerState(
      title: "MacBook Pro can't see this screen",
      detail: "Connected · since 10:31",
      stop: "Stop",
      fix: BannerState.Fix(
        line: "Echo needs Screen Recording to share this Mac.",
        action: RowAction(title: "Allow…", event: .allow("screenRecording")),
        isPrimary: true
      )
    )

    /// Accessibility off here, for a Mac allowed to control.
    static let bannerWatchingOnly = BannerState(
      title: "MacBook Pro is connected",
      detail: "Watching only · since 10:31",
      stop: "Stop",
      fix: BannerState.Fix(
        line: "Echo needs Accessibility to let it control this Mac.",
        action: RowAction(title: "Allow…", event: .allow("accessibility")),
        isPrimary: false
      )
    )
  }
#endif
