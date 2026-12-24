import EchoFront
import EchoHost
import EchoLink
import EchoUI
import Foundation
import Testing

@testable import EchoMac

@MainActor
struct BannerPresenterTests {
  @Test("the banner shows only while a Mac is connected, saying whether it controls or watches")
  func banner() {
    var host = HostState()
    #expect(BannerPresenter.banner(host, on: .tahoe, since: .now) == nil)
    let since = Date(timeIntervalSinceReferenceDate: 0)
    let time = since.formatted(date: .omitted, time: .shortened)
    host.viewer = "work"
    host.viewerMayControl = true
    let controls = BannerPresenter.banner(host, on: .tahoe, since: since)
    #expect(controls?.title == BannerWords.connected("work"))
    #expect(controls?.detail == BannerWords.controlling(since: time))
    host.viewerMayControl = false
    #expect(BannerPresenter.banner(host, on: .tahoe, since: since)?.detail == BannerWords.watching(since: time))
  }

  @Test("while the Mac connected asks to hear this one, the banner asks, saying all this Mac plays would be heard")
  func asksToHear() {
    var host = HostState()
    host.viewer = "work"
    #expect(BannerPresenter.banner(host, on: .tahoe, since: .now)?.ask == nil)
    host.askingToHear = 3
    let ask = BannerPresenter.banner(host, on: .tahoe, since: .now)?.ask
    #expect(ask?.id == 3)
    #expect(ask?.line.hasPrefix("work asks to hear this Mac. It would hear everything this Mac plays") == true)
    #expect(ask?.line.hasSuffix("calls too. Your answer is kept for next time; Sound in Settings changes it.") == true)
    #expect(ask?.allow == ApprovalWords.allow)
    #expect(ask?.deny == ApprovalWords.deny)
  }

  @Test("the banner names the Mac as chosen for its key")
  func chosenName() {
    let key = KeyHash(bytes: Data("work".utf8))
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk"), for: ListedMac.choiceID(key: key))
    var host = HostState()
    host.viewer = "work"
    host.viewerKey = key
    #expect(BannerPresenter.banner(host, on: .tahoe, since: .now, looks: looks)?.title == BannerWords.connected("Desk"))
  }

  @Test("the banner names what arrived or was sent, one then a count, and shows again for each transfer")
  func transferred() {
    var host = HostState()
    host.viewer = "work"
    host.viewerMayControl = true
    host.transferred = Transferred(name: "report.pdf", count: 1, way: .arrived, number: 1)
    let one = BannerPresenter.banner(host, on: .tahoe, since: .now)
    #expect(one?.detail == BannerWords.transferred("report.pdf", count: 1, way: .arrived))
    #expect(one?.title == BannerWords.connected("work"))
    host.transferred = Transferred(name: "report.pdf", count: 1, way: .arrived, number: 2)
    #expect(BannerPresenter.banner(host, on: .tahoe, since: .now) != one)
    host.transferred = Transferred(name: "a.txt", count: 12, way: .sent, number: 3)
    let sent = BannerPresenter.banner(host, on: .tahoe, since: .now)?.detail
    #expect(sent == BannerWords.transferred("a.txt", count: 12, way: .sent))
    #expect(sent != BannerWords.transferred("a.txt", count: 12, way: .arrived))
  }

  @Test("with Screen Recording off here the banner says the Mac can't see this screen, with the permission's next step")
  func noPicture() {
    let since = Date(timeIntervalSinceReferenceDate: 0)
    let time = since.formatted(date: .omitted, time: .shortened)
    var host = HostState()
    host.viewer = "work"
    host.viewerMayControl = true
    host.pictureBlocked = true
    host.controlBlocked = true
    let first = BannerPresenter.banner(host, on: .tahoe, since: since)
    #expect(first?.title == BannerWords.cantSeeScreen("work"))
    #expect(first?.detail == SharingWords.connected(since: time))
    #expect(first?.fix?.line == SharingWords.needsScreenRecording)
    #expect(first?.fix?.isPrimary == true)
    let allow = RowAction(title: SettingsWords.allow, event: .allow(Permission.screenRecording.rawValue))
    #expect(first?.fix?.action == allow)
    let asked = BannerPresenter.banner(host, on: .tahoe, since: since, asked: [.screenRecording])
    #expect(asked?.fix?.action == RowAction(title: SettingsWords.reopen, event: .reopen))
    let reopening = BannerPresenter.banner(host, on: .tahoe, since: since, asked: [.screenRecording], reopening: true)
    #expect(reopening?.fix?.line == SharingWords.needsScreenRecording)
    #expect(reopening?.fix?.action == nil)
    let onNotSeen = BannerPresenter.banner(host, on: .tahoe, since: since, permissions: [.screenRecording: true])
    #expect(onNotSeen?.fix?.action == RowAction(title: SettingsWords.reopen, event: .reopen))
  }

  @Test("with Accessibility off, a Mac allowed to control is said to be watching only, with Allow… plain")
  func watchingOnly() {
    let since = Date(timeIntervalSinceReferenceDate: 0)
    let time = since.formatted(date: .omitted, time: .shortened)
    var host = HostState()
    host.viewer = "work"
    host.viewerMayControl = true
    host.controlBlocked = true
    let banner = BannerPresenter.banner(host, on: .tahoe, since: since, asked: [.accessibility])
    #expect(banner?.title == BannerWords.connected("work"))
    #expect(banner?.detail == SharingWords.watchingOnly(since: time))
    #expect(banner?.fix?.line == SharingWords.needsAccessibility(SettingsWords.accessibility))
    let renamed = BannerPresenter.banner(host, on: .macOS27, since: since)?.fix?.line
    #expect(renamed == SharingWords.needsAccessibility(SettingsWords.deviceControl))
    #expect(banner?.fix?.isPrimary == false)
    let allow = RowAction(title: SettingsWords.allow, event: .allow(Permission.accessibility.rawValue))
    #expect(banner?.fix?.action == allow)
    let seenOn = BannerPresenter.banner(host, on: .tahoe, since: since, permissions: [.accessibility: true])
    #expect(seenOn?.fix?.action == nil)
  }

  @Test("the banner says the Mac can't see, else that it only watches, else what it last dropped, else what it does")
  func words() {
    let since = Date(timeIntervalSinceReferenceDate: 0)
    let time = since.formatted(date: .omitted, time: .shortened)
    let dropped = Transferred(name: "report.pdf", count: 1, way: .arrived, number: 1)
    let screenRecording = "Echo needs Screen Recording to share this Mac."
    let accessibility = "Echo needs Accessibility to let it control this Mac."
    let cases: [(HostState, MacLooks, String, String, String?, Int)] = [
      (.using(controls: false), MacLooks(), "work is connected", "Watching this Mac · since \(time)", nil, 0),
      (.using(controls: true), MacLooks(), "work is connected", "Controlling this Mac · since \(time)", nil, 0),
      (
        .using(controls: true, noControl: true, transferred: dropped), MacLooks(), "work is connected",
        "Watching only · since \(time)", accessibility, 0
      ),
      (
        .using(controls: false, noControl: true), MacLooks(), "work is connected", "Watching this Mac · since \(time)",
        nil, 0
      ),
      (
        .using(controls: false, noPicture: true), MacLooks(), "work can't see this screen", "Connected · since \(time)",
        screenRecording, 0
      ),
      (
        .using(controls: true, noPicture: true, noControl: true, hears: true, transferred: dropped), HostState.renamed,
        "Desk can't see this screen", "Connected · since \(time)", screenRecording, 0
      ),
      (
        .using(controls: true, hears: true, transferred: dropped), HostState.renamed, "Desk is connected",
        "report.pdf arrived", nil, 1
      ),
      (
        .using(controls: false, transferred: dropped), MacLooks(), "work is connected", "report.pdf arrived", nil, 1
      ),
    ]
    for (host, looks, title, detail, fix, transfer) in cases {
      let banner = BannerPresenter.banner(host, on: .tahoe, since: since, looks: looks)
      #expect(banner?.title == title)
      #expect(banner?.detail == detail)
      #expect(banner?.fix?.line == fix)
      #expect(banner?.transfer == transfer)
    }
  }

  @Test("a Mac only allowed to watch gets no fix line")
  func watchOnlyNoFix() {
    var host = HostState()
    host.viewer = "work"
    host.viewerMayControl = false
    host.controlBlocked = true
    #expect(BannerPresenter.banner(host, on: .tahoe, since: .now)?.fix == nil)
  }
}
