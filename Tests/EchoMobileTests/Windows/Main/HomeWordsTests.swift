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
    #expect(HomeWords.hint(.open("Open"), name: "Studio", ended: false) == "Opens Studio.")
    #expect(HomeWords.hint(.open("Check…"), name: "Studio", ended: false) == "Opens Studio.")
    #expect(HomeWords.hint(.open("Switch"), name: "Studio", ended: false) == "Switches to Studio.")
    #expect(HomeWords.hint(.open("Pair"), name: "Studio", ended: false) == "Pairs with Studio.")
    #expect(HomeWords.hint(.page, name: "Studio", ended: false) == "Shows its details.")
    #expect(HomeWords.hint(.page, name: "Studio", ended: true) == "Shows where it stands.")
    #expect(HomeWords.hint(.busy, name: "Studio", ended: false) == "Shows where it stands.")
    #expect(HomeWords.shows("Studio") == "Shows Studio.")
  }

  @Test("every home sentence that names this device has an iPhone's and an iPad's")
  func namesTheDevice() {
    let iPad = HomeWords.noMacsDetail(.iPad)
    #expect(HomeWords.noMacsDetail(.iPhone) == iPad.replacing("iPad", with: "iPhone"))
    #expect(iPad.contains("this iPad"))
  }

  @Test("no sentence a phone shows says sidebar")
  func noSidebar() {
    let sentences = [
      HomeWords.title, HomeWords.openNow, HomeWords.all, HomeWords.details, HomeWords.hint, HomeWords.noMacs,
      HomeWords.noMacsDetail(.iPhone), HomeWords.showsDetails, HomeWords.showsWhereItStands,
    ]
    for sentence in sentences {
      #expect(!sentence.localizedCaseInsensitiveContains("sidebar"))
    }
  }
}
