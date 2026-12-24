import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

struct VisitFeelTests {
  // Studio's visit `serial`, as it shows.
  private func shown(
    serial: Int = 1,
    letIn: Bool = true,
    ended: Bool = false,
    chosen: ViewerMode = .watching,
    switches: Int = 0,
    scanned: Bool = false
  ) -> VisitShown {
    VisitShown(
      address: "studio.local",
      choiceID: "studio",
      serial: serial,
      chrome: .studio(chosen),
      letIn: letIn,
      ended: ended,
      onStage: letIn,
      pulse: 0,
      switches: switches,
      scanned: scanned
    )
  }

  @Test("the person's switch is felt, taking control firmer than giving it back")
  func switches() {
    var feel = VisitFeel()
    #expect(feel.saw(shown()) == nil)
    #expect(feel.saw(shown(chosen: .controlling, switches: 1)) == .tookControl)
    #expect(feel.saw(shown(chosen: .controlling, switches: 1)) == nil)
    #expect(feel.saw(shown(chosen: .watching, switches: 2)) == .gaveBack)
  }

  @Test("nothing is felt as a visit opens, as one takes another's place, or as the Mac takes control away")
  func notThePersons() {
    var feel = VisitFeel()
    #expect(feel.saw(shown(chosen: .controlling, switches: 3)) == nil)
    #expect(feel.saw(shown(serial: 2, chosen: .controlling, switches: 4)) == nil)
    #expect(feel.saw(shown(serial: 2, chosen: .watching, switches: 4)) == nil)
    #expect(feel.saw(nil) == nil)
  }

  @Test("a pairing begun with a scan is felt as the Mac lets this device in, an ordinary open isn't")
  func paired() {
    var feel = VisitFeel()
    #expect(feel.saw(shown(letIn: false, scanned: true)) == nil)
    #expect(feel.saw(shown(letIn: true, scanned: true)) == .answered)
    var plain = VisitFeel()
    #expect(plain.saw(shown(letIn: false)) == nil)
    #expect(plain.saw(shown(letIn: true)) == nil)
  }

  @Test("Try Again on a visit that ended is felt as the Mac answers")
  func triedAgain() {
    var feel = VisitFeel()
    #expect(feel.saw(shown(letIn: false)) == nil)
    #expect(feel.saw(shown(letIn: false, ended: true)) == .notReached)
    #expect(feel.saw(shown(serial: 2, letIn: false)) == nil)
    #expect(feel.saw(shown(serial: 2, letIn: true)) == .answered)
  }

  @Test("each password that leaves the Mac locked is felt once as missed")
  func unlockMissed() {
    var feel = VisitFeel()
    #expect(feel.saw(locked()) == nil)
    for _ in 0..<2 {
      #expect(feel.saw(locked(note: "Still locked")) == .unlockMissed)
      #expect(feel.saw(locked(note: "Still locked")) == nil)
      #expect(feel.saw(locked()) == nil)
    }
  }

  // Studio's visit while it is locked and lets this device unlock it, the last password's note under the field.
  private func locked(note: String? = nil) -> VisitShown {
    var visit = shown()
    let entry = UnlockEntry(placeholder: "Password", button: "Unlock", footnote: "Sent once", note: note)
    visit.chrome.message = ViewerMessage(title: "Studio is locked", body: "", unlock: entry)
    return visit
  }

  @Test("a visit that ends with the Mac never letting this device in is felt once as failed, one that was let in isn't")
  func ended() {
    var feel = VisitFeel()
    #expect(feel.saw(shown(letIn: false)) == nil)
    #expect(feel.saw(shown(letIn: false, ended: true)) == .notReached)
    #expect(feel.saw(shown(letIn: false, ended: true)) == nil)
    var dropped = VisitFeel()
    #expect(dropped.saw(shown(letIn: true)) == nil)
    #expect(dropped.saw(shown(letIn: false, ended: true)) == nil)
  }
}
