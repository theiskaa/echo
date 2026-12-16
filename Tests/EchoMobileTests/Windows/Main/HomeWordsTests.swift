import EchoFront
import EchoUI
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct HomeWordsTests {
  @Test("a line says its state, then what follows it past a dot, and the state alone with nothing to follow")
  func line() {
    #expect(HomeWords.line("Sharing", then: HomeWords.reached(.tailnet)) == "Sharing · Tailscale")
    #expect(HomeWords.line("Sharing", then: HomeWords.reached(.network)) == "Sharing · this network")
    #expect(HomeWords.line("Sharing", then: nil) == "Sharing")
  }

  @Test("VoiceOver hears a comma where the line shows a dot")
  func spoken() {
    let over = HomeWords.reachedInWords(.tailnet)
    #expect(HomeWords.spoken("Studio", "Sharing", then: over) == "Studio. Sharing, over Tailscale.")
    #expect(
      HomeWords.spoken("Studio", "Watching", then: HomeWords.reachedInWords(.network))
        == "Studio. Watching, on this network."
    )
    #expect(HomeWords.spoken("Studio", "Can't reach", then: nil) == "Studio. Can't reach.")
  }

  @Test("a row's hint says what its tap does")
  func hints() {
    #expect(HomeWords.hint(.open, name: "Studio") == "Opens Studio.")
    #expect(HomeWords.hint(.switchTo, name: "Studio") == "Switches to Studio.")
    #expect(HomeWords.hint(.pair, name: "Studio") == "Pairs with Studio.")
    #expect(HomeWords.hint(.nameFirst, name: "Studio") == "Shows its details.")
    #expect(HomeWords.hint(.page, name: "Studio") == "Shows its details.")
    #expect(HomeWords.hint(.busy, name: "Studio") == "Shows where it stands.")
    #expect(HomeWords.shows("Studio") == "Shows Studio.")
  }

  @Test("every home sentence that names this device has an iPhone's and an iPad's")
  func namesTheDevice() {
    let iPad = HomeWords.firstMacDetail(.iPad)
    #expect(HomeWords.firstMacDetail(.iPhone) == iPad.replacing("iPad", with: "iPhone"))
    #expect(iPad.contains("this iPad"))
  }

  @Test("no sentence a phone shows says sidebar")
  func noSidebar() {
    let sentences = [
      HomeWords.title, HomeWords.openNow, HomeWords.otherMacs, HomeWords.details, HomeWords.firstMac,
      HomeWords.firstMacDetail(.iPhone), HomeWords.otherWays, HomeWords.showsDetails, HomeWords.showsWhereItStands,
    ]
    for sentence in sentences {
      #expect(!sentence.localizedCaseInsensitiveContains("sidebar"))
    }
  }

  @Test("when a Mac was opened says minutes and hours the same day, then the day")
  func opened() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
    calendar.locale = Locale(identifier: "en_GB")
    // Friday 4 December 2026, 22:00 UTC.
    let now = Date(timeIntervalSince1970: 1_796_421_600)
    let ago = { (seconds: TimeInterval) in
      HomeWords.opened(now.addingTimeInterval(-seconds), now: now, calendar: calendar)
    }
    #expect(ago(20) == "opened just now")
    #expect(ago(25 * 60) == "opened 25\u{00A0}min ago")
    #expect(ago(2 * 3600 + 600) == "opened 2\u{00A0}h ago")
    #expect(ago(24 * 3600) == "opened yesterday")
    #expect(ago(72 * 3600) == "opened Tuesday")
  }

  @Test("the home says the shared words and quotes the Mac's labels exactly, the bold ones bold")
  func sharedWords() {
    #expect(HomeWords.notThePairedMac == "Not the Mac you paired")
    #expect(HomeWords.checkSharing == "Share this Mac is on in Echo's menu.")
    #expect(HomeWords.turnSharingOn("Studio") == "On Studio, turn on Share this Mac in Echo's menu, then try again.")
    #expect(
      HomeWords.turnOnSharing
        == AttributedString(
          localized: "On your Mac, open **Echo's menu** in the menu bar and turn on **Share this Mac**."
        )
    )
    #expect(
      String(HomeWords.turnOnSharing.characters)
        == "On your Mac, open Echo's menu in the menu bar and turn on Share this Mac."
    )
    #expect(
      HomeWords.pair(scans: true)
        == AttributedString(localized: "Choose **Pair iPhone or iPad**, then scan the code it shows.")
    )
    #expect(
      String(HomeWords.pair(scans: true).characters) == "Choose Pair iPhone or iPad, then scan the code it shows."
    )
  }
}
