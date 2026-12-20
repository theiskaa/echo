#if DEBUG
  /// The sheet that pairs an iPhone or iPad, with its code and with its question, and the rows that open it.
  extension PreviewStates {
    // A real code of 49 modules a side, at level Q, as the Mac draws one for a Mac named Studio, with a made-up key
    // and secret: a mark where a module is dark.
    private static let pairCodeRows = [
      "#######.#.##.#.##..#...#..#.#.#######...#.#######",
      "#.....#....#.####.##.###.....#.#.#.#.####.#.....#",
      "#.###.#.#.####.#..#.#....##.#.##.##.#..##.#.###.#",
      "#.###.#.##.#.###..#.##..........#..#.#.#..#.###.#",
      "#.###.#..#..##..####..#####.#.#.#####.....#.###.#",
      "#.....#.#....#..###...#...######.#..###...#.....#",
      "#######.#.#.#.#.#.#.#.#.#.#.#.#.#.#.#.#.#.#######",
      "........#...##.#.###..#...#..#####.##...#........",
      ".#.#.####.#.####.#...#######.##.####.....###.##.#",
      ".###...##.....##.##.##..#..##.#..##...#.###..##..",
      "#....###.##......##.#...########.##..#...#...#...",
      "#.#..#.#...#.....###.##.#.###.##..#...##...#...#.",
      "..#######.#..#..#..........#.####.#..##.####.###.",
      "#..#.#.##..#...#####.#.#.#.#.#.#.....#.#......#.#",
      ".##..###..#.#.####.#.#....###.##..#.##.##.######.",
      ".##.#..###.###...#.###.###..####..#...#.#.....#..",
      "###.#.##.#....##.##.#######...#.##..#.#...###.#..",
      "#####..#..##.##....#.#.####.#...#..#.##.###.###.#",
      "#..#..#..##...#....##....####.#.#...#.###.###.##.",
      "#.#..#.###..#...#...##.####.#.###..#..##...#.###.",
      ".....####.#.#.#.##.#.##.##..#.#.######..#...#....",
      "###.#..#.#.....###.##.#####..###.##....####.#..##",
      ".#..#####.##.....#.#########....##....########..#",
      ".##.#...#.#.#..##..#..#...##.###.##.#####...#.###",
      "##.##.#.##..#.#..#..#.#.#.##.###.###.####.#.###.#",
      "#..##...#..#.####.##..#...##...#.#.#....#...#...#",
      "##########.##...#.#...######.##.##...#..########.",
      "#..##..#...#.....##.#.#.###.##..#######.#..###...",
      "..#.####..#.....###...#.#.#..###.#....##.###..#.#",
      "#....#.#.#.#.##.#.#..######..#..#..#...###..#.#.#",
      "#.#.#.#..####..###...##.###...#...#...#.##.######",
      "#..##...##.#.#..##..#.#.....#.#.#.###..#.##.###..",
      "..#.####.#.#.#....####....#.####.#####...##.#....",
      "#.##.#.#.#..##.####...#.#.....#...#...##...#.#.##",
      ".#..####...##..##.#....####..##....###...##.##...",
      ".#.##....#####....#.##.#..#..####.###..###.#####.",
      "#.#.#.#..##.###...#.#..###.#.###.##.#.##..#.###.#",
      "#.#.##..#....##.###.##.#..#.###...#..####....###.",
      ".#...##...#.###.....###.#.#.#...#.###.#.#..#.###.",
      ".###...#...##...####...#.#....#..###...#.##.#.#..",
      "###...#.#..###...##..######.#..###.#..########.##",
      "........###.#.###.....#...#..##.#..#..#.#...#...#",
      "#######.#.#......##...#.#.###.#..##.#.#.#.#.#...#",
      "#.....#.#.##....#.##.##...##...##.#.##.##...###..",
      "#.###.#...##.##....##########.#.######..#####....",
      "#.###.#.######.#...#.#.##....##..#...#...###...#.",
      "#.###.#..#.##.#..###..#.#.###.##.#.####..##.##..#",
      "#.....#.##..##..#.##.####.##..#.#.####....#.#...#",
      "#######...###...###..#.#..##..##..#####....####.#",
    ]

    static var pairCodeModules: QRModules? {
      let dark = pairCodeRows.flatMap { row in row.map { $0 == "#" } }
      return QRModules(side: pairCodeRows.count, dark: dark)
    }

    static var pairCode: PairCodeState {
      PairCodeState(
        title: "Pair iPhone or iPad",
        tile: pairCodeModules.map(PairCodeState.Tile.code) ?? .empty,
        codeLabel: "Code to scan with Echo on your iPhone or iPad",
        line: "Scan this code with Echo on your iPhone or iPad.",
        note: nil,
        action: nil,
        cantScanTitle: "Can't scan?",
        cantScan: "Pair from Echo's list on your iPhone or iPad, or type this Mac's Tailscale name.",
        done: "Done",
        request: nil
      )
    }

    /// The code of a Mac whose Tailscale gave no route.
    static var pairCodeNoRoute: PairCodeState {
      var state = pairCode
      state.note = "Tailscale is off on this Mac, so only a device on this network can pair."
      return state
    }

    /// Until the sheet is out of the picture this Mac shares: no code yet.
    static var pairCodePreparing: PairCodeState {
      var state = pairCode
      state.tile = .preparing
      return state
    }

    /// Five minutes with no scan.
    static var pairCodeStopped: PairCodeState {
      var state = pairCode
      state.tile = .empty
      state.line = "This code has stopped."
      state.action = RowAction(title: "Show Code Again", event: .showPairCode)
      return state
    }

    /// Share this Mac is off.
    static var pairCodeSharingOff: PairCodeState {
      var state = pairCode
      state.tile = .empty
      state.line = "Turn on Share this Mac to pair."
      state.action = RowAction(title: "Turn On", event: .share(true))
      return state
    }

    /// A device scanned the code.
    static var pairCodeAllow: PairCodeState {
      var state = pairCode
      state.tile = .empty
      state.request = PairAllowState(
        symbol: "iphone",
        title: "Allow Maya’s iPhone?",
        message:
          "Maya’s iPhone scanned the code on this Mac. Allow it only if your iPhone or iPad says Click Allow.",
        countdown: "Closes in 0:52 if you don't answer.",
        urgent: false,
        unlock: "Let it unlock this Mac",
        unlockDetail: "It can type this Mac's password at the lock screen. Echo never keeps it.",
        unlocks: false,
        deny: "Don't Allow",
        allow: "Allow"
      )
      return state
    }

    /// Sharing's page with the row that shows the code.
    static var settingsSharingPairs: SharingPageState {
      var page = settingsSharing
      page.pairCode = PairCodeRowState(
        symbol: "qrcode",
        title: "Pair iPhone or iPad",
        detail: "Scan a code with Echo on your iPhone or iPad.",
        show: "Show Code"
      )
      return page
    }

    /// The panel of a shared Mac, with the row that opens the code.
    static var panelPairs: PanelState {
      var panel = panelInUse
      panel.pairCode = "Pair iPhone or iPad…"
      return panel
    }
  }
#endif
