import EchoUI
import Foundation
import Testing

@testable import EchoMobile

struct GlanceRuleTests {
  private let now = Date(timeIntervalSinceReferenceDate: 786_000_000)

  private func step(
    _ ask: GlanceAsk,
    age: Duration = .zero,
    sceneActive: Bool = true,
    paired: [String]? = ["studio", "mini"],
    lastOpened: [String: Date] = [:],
    visiting: String? = nil,
    left: StageLeft? = nil
  ) -> GlanceStep {
    GlanceRule.step(
      for: ask,
      age: age,
      sceneActive: sceneActive,
      paired: paired,
      lastOpened: lastOpened,
      visiting: visiting,
      left: left,
      now: now
    )
  }

  @Test("an ask waits until the scene is active, so the scene's step for a paused visit comes first")
  func waitsForScene() {
    #expect(step(.mac(choiceID: "studio"), sceneActive: false) == .wait)
    #expect(step(.recent, sceneActive: false, visiting: "studio") == .wait)
  }

  @Test("an ask kept longer than it lasts is let go, so a person who asked and walked away isn't taken to a Mac later")
  func lasts() {
    let late = GlanceRule.lasting + .milliseconds(1)
    #expect(step(.mac(choiceID: "studio"), age: late) == .drop)
    #expect(step(.recent, age: late, visiting: "studio") == .drop)
    #expect(step(.mac(choiceID: "studio"), age: late, sceneActive: false) == .drop)
    #expect(step(.mac(choiceID: "studio"), age: late, paired: nil) == .drop)
    #expect(step(.mac(choiceID: "studio"), age: GlanceRule.lasting) == .open(choiceID: "studio", scale: nil))
    #expect(step(.mac(choiceID: "studio"), age: GlanceRule.lasting, sceneActive: false) == .wait)
  }

  @Test("an ask lasts ten times the longest wait measured on a launch, and never as long as a visit left carries on")
  func outlastsALaunch() {
    let longestMeasured = Duration.milliseconds(420)
    #expect(GlanceRule.lasting >= longestMeasured * 10)
    #expect(GlanceRule.lasting < SceneRule.lasting)
  }

  @Test("an ask waits until the paired list is read")
  func waitsForList() {
    #expect(step(.mac(choiceID: "studio"), paired: nil) == .wait)
    #expect(step(.recent, paired: nil) == .wait)
  }

  @Test("an ask for the Mac opened last opens the paired Mac opened most lately")
  func recent() {
    let opened = ["studio": now.addingTimeInterval(-900), "mini": now.addingTimeInterval(-60)]
    #expect(step(.recent, lastOpened: opened) == .open(choiceID: "mini", scale: nil))
  }

  @Test("with no Mac opened yet an ask for the Mac opened last opens the Mac paired first")
  func noneOpened() {
    #expect(step(.recent) == .open(choiceID: "studio", scale: nil))
  }

  @Test("with no Mac paired an ask shows the page for adding one")
  func nonePaired() {
    #expect(step(.recent, paired: []) == .add)
    #expect(step(.mac(choiceID: "studio"), paired: []) == .add)
  }

  @Test("a Mac no longer paired opens nothing and shows the home")
  func forgotten() {
    #expect(step(.mac(choiceID: "gone")) == .home)
    #expect(step(.mac(choiceID: "gone"), visiting: "studio") == .home)
    #expect(step(.mac(choiceID: "Found.local")) == .home)
  }

  @Test("a Mac being opened is shown, not dialed again")
  func underWay() {
    #expect(step(.mac(choiceID: "studio"), visiting: "studio") == .show)
  }

  @Test("a paired Mac with no visit under way is opened, whichever Mac was opened last")
  func opensTheMacAsked() {
    let opened = ["mini": now]
    #expect(step(.mac(choiceID: "studio"), lastOpened: opened) == .open(choiceID: "studio", scale: nil))
    #expect(step(.mac(choiceID: "mini"), lastOpened: opened) == .open(choiceID: "mini", scale: nil))
  }

  @Test("the Mac left a moment ago opens at the scale it was left at, and no other Mac does")
  func leftScale() {
    let left = StageLeft(choiceID: "studio", scale: .actual, at: now.addingTimeInterval(-60))
    #expect(step(.mac(choiceID: "studio"), left: left) == .open(choiceID: "studio", scale: .actual))
    #expect(step(.mac(choiceID: "mini"), left: left) == .open(choiceID: "mini", scale: nil))
  }

  @Test("a Mac left longer ago than a scene made again dials for opens at the scale a visit opens at")
  func leftLongAgo() {
    let ago = TimeInterval(SceneRule.watching.components.seconds) + 1
    let left = StageLeft(choiceID: "studio", scale: .actual, at: now.addingTimeInterval(-ago))
    #expect(step(.mac(choiceID: "studio"), left: left) == .open(choiceID: "studio", scale: nil))
  }

  @Test("an ask for the Mac opened last shows a Mac being opened rather than the one opened last")
  func recentShowsVisit() {
    let opened = ["studio": now.addingTimeInterval(-900)]
    #expect(step(.recent, lastOpened: opened, visiting: "mini") == .show)
  }

  @Test("an ask for the Mac opened last shows a Mac being paired for the first time and drops nothing")
  func recentShowsPairing() {
    #expect(step(.recent, paired: [], visiting: "New.local") == .show)
    #expect(step(.recent, visiting: "New.local") == .show)
  }

  @Test("an ask for another Mac while one is open shows that Mac's page and ends nothing")
  func anotherMac() {
    #expect(step(.mac(choiceID: "mini"), visiting: "studio") == .page(choiceID: "mini"))
  }
}
