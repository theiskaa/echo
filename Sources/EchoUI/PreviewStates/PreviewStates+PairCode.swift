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
        close: "Close",
        request: nil
      )
    }

    /// The code of a Mac whose Tailscale gave no route.
    static let pairCodeNoRoute = variant(pairCode) { state in
      state.note = "Tailscale is off on this Mac, so only a device on this network can pair."
    }

    /// Until the sheet is out of the picture this Mac shares: no code yet.
    static let pairCodePreparing = variant(pairCode) { state in
      state.tile = .preparing
      state.line = "Getting the code ready…"
    }

    /// Five minutes with no scan.
    static let pairCodeStopped = variant(pairCode) { state in
      state.tile = .empty
      state.line = "This code has stopped."
      state.action = RowAction(title: "Show a New Code", event: .showPairCode)
    }

    /// Share this Mac is off.
    static let pairCodeSharingOff = variant(pairCode) { state in
      state.tile = .empty
      state.line = "Turn on Share this Mac to pair."
      state.action = RowAction(title: "Turn On", event: .share(true))
    }

    /// A device scanned the code.
    static let pairCodeAllow = variant(pairCode) { state in
      state.tile = .empty
      state.request = PairAllowState(
        symbol: "iphone",
        title: "Allow Maya’s iPhone?",
        message:
          "Maya’s iPhone scanned the code on this Mac. Allow it only if your iPhone or iPad says Click Allow.",
        countdown: approval.countdown,
        urgent: approval.urgent,
        hear: approval.hear,
        unlock: approval.unlock,
        choicesNote: "You can change these later in Settings › Macs.",
        deny: approval.deny,
        allow: approval.allow
      )
    }

    /// Sharing's page with the row that shows the code.
    static let settingsSharingPairs = variant(settingsSharing) { page in
      page.pairCode = PairCodeRowState(
        symbol: "qrcode",
        title: "Pair iPhone or iPad",
        detail: "Scan a code with Echo on your iPhone or iPad.",
        show: "Show Code"
      )
    }

    /// The panel of a shared Mac, with the row that opens the code.
    static let panelPairs = variant(panelInUse) { $0.pairCode = "Pair iPhone or iPad…" }
  }
#endif
