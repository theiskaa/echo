#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// A Mac's row on the home, with what VoiceOver says of it and of its tap.
    static func homeMac(
      _ id: String,
      _ name: String,
      _ symbol: String,
      line: String,
      dot: PanelMac.Dot? = nil,
      isDimmed: Bool = false,
      action: HomeRowAction
    ) -> HomeMacState {
      let hint =
        switch action {
        case .open("Switch"): "Switches to \(name)."
        case .open("Pair"): "Pairs with \(name)."
        case .open: "Opens \(name)."
        case .page: "Shows its details."
        case .busy: "Shows where it stands."
        }
      return HomeMacState(
        id: id,
        name: name,
        symbol: symbol,
        line: line,
        dot: dot,
        isDimmed: isDimmed,
        action: action,
        spoken: "\(name). \(spoken(line)).",
        hint: hint
      )
    }

    /// A line as VoiceOver hears it: a comma where it shows a dot, and how the Mac is reached in whole words.
    static func spoken(_ line: String) -> String {
      line.replacing(" · Tailscale", with: ", over Tailscale")
        .replacing(" · this network", with: ", on this network")
        .replacing(" · ", with: ", ")
    }

    static let homeWork = homeMac(
      "isswork",
      "isswork",
      "laptopcomputer",
      line: "Sharing · Tailscale",
      dot: .live,
      action: .open("Open")
    )
    static let homeStudio = homeMac(
      "studio",
      "Studio",
      "macstudio",
      line: "Sharing · this network",
      dot: .live,
      action: .open("Open")
    )
    static let homeAir = homeMac(
      "air",
      "Old MacBook Air",
      "laptopcomputer",
      line: "Can't reach · opened Tuesday",
      isDimmed: true,
      action: .page
    )
    static let homeNotSharing = homeMac("work", "Work MacBook", "laptopcomputer", line: "Not sharing", action: .page)

    static let homeOtherKey = homeMac(
      "work",
      "Work MacBook",
      "laptopcomputer",
      line: "Not the Mac you paired",
      dot: .caution,
      action: .open("Check…")
    )

    /// isswork over Tailscale, Studio on this network, and an old Mac that didn't answer.
    static let homeMacs = [homeWork, homeStudio, homeAir]

    /// The home with `macs`, none open: no heading, and the hint under them.
    static func home(_ macs: [HomeMacState]) -> HomeState {
      HomeState(
        title: "Echo",
        add: "Add a Mac",
        settings: "Settings",
        openNow: nil,
        heading: nil,
        macs: macs,
        looking: nil,
        empty: nil,
        hint: "Hold a Mac to rename it, see its details or forget it.",
        menu: MacRowMenuState(
          rename: "Rename…",
          details: "Details",
          forget: "Forget",
          macs: [
            "isswork": pairedMac("isswork", "isswork.local", "laptopcomputer"),
            "studio": pairedMac("Studio", "studio.example.ts.net", "macstudio"),
          ]
        ),
        editor: nil
      )
    }

    /// The card of Studio open here, saying where its visit stands.
    static func openNow(_ line: String, isDimmed: Bool = false) -> OpenNowState {
      OpenNowState(
        heading: "Open now",
        id: "studio",
        name: "Studio",
        symbol: "macstudio",
        line: line,
        show: "Show",
        isDimmed: isDimmed,
        spoken: "Studio. \(spoken(line)).",
        hint: "Shows Studio."
      )
    }

    /// `home` with Studio open here: its card first, the others under "All".
    static func home(_ home: HomeState, open card: OpenNowState) -> HomeState {
      var home = home
      home.openNow = card
      home.macs.removeAll { $0.id == card.id }
      home.heading = home.macs.isEmpty ? nil : "All"
      return home
    }
  }
#endif
