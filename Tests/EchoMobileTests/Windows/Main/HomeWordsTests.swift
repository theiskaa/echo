import EchoFront
import EchoUI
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
    #expect(HomeWords.hint(.check, name: "Studio") == "Opens Studio.")
    #expect(HomeWords.hint(.switchTo, name: "Studio") == "Switches to Studio.")
    #expect(HomeWords.hint(.pair, name: "Studio") == "Pairs with Studio.")
    #expect(HomeWords.hint(.page, name: "Studio") == "Shows its details.")
    #expect(HomeWords.hint(.ended, name: "Studio") == "Shows where it stands.")
    #expect(HomeWords.hint(.busy, name: "Studio") == "Shows where it stands.")
    #expect(HomeWords.shows("Studio") == "Shows Studio.")
  }

  @Test("the empty home mentions Tailscale")
  func emptyMentionsTailscale() {
    #expect(HomeWords.noMacsDetail == "Add a Mac, and your other Macs on Tailscale show up here too.")
  }

  @Test("no sentence a phone shows says sidebar")
  func noSidebar() {
    let sentences = [
      HomeWords.title, HomeWords.openNow, HomeWords.all, HomeWords.details, HomeWords.hint, HomeWords.noMacs,
      HomeWords.noMacsDetail, HomeWords.showsDetails, HomeWords.showsWhereItStands,
    ]
    for sentence in sentences {
      #expect(!sentence.localizedCaseInsensitiveContains("sidebar"))
    }
  }
}
