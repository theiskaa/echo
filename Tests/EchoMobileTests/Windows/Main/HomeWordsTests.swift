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
    #expect(HomeWords.spoken("Studio", "Can’t reach", then: nil) == "Studio. Can’t reach.")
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
      HomeWords.title, HomeWords.openNow, HomeWords.otherMacs, HomeWords.details, MacWords.addFirstMac,
      HomeWords.firstMacDetail(.iPhone), HomeWords.otherWays, HomeWords.showsDetails, HomeWords.showsWhereItStands,
    ]
    for sentence in sentences {
      #expect(!sentence.localizedCaseInsensitiveContains("sidebar"))
    }
  }

  @Test("the home quotes the Mac's labels exactly, the bold ones bold")
  func sharedWords() {
    let share = "Share this Mac".inSentence
    #expect(HomeWords.checkSharing == "Share this Mac is on")
    #expect(HomeWords.turnSharingOn("Studio") == "On Studio, turn on Share this Mac in Echo’s menu, then try again.")
    #expect(
      HomeWords.turnOnSharing
        == AttributedString(
          localized: "Open **Echo’s menu** in the menu bar and turn on **\(share)**."
        )
    )
    #expect(
      String(HomeWords.turnOnSharing.characters)
        == "Open Echo’s menu in the menu bar and turn on \(share)."
    )
    #expect(
      HomeWords.getEcho("echotail.net")
        == AttributedString(localized: "On the device you want to see, get Echo at **echotail.net**.")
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
