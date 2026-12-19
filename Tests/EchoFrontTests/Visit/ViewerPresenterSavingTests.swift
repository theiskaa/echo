import EchoLink
import EchoModel
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct ViewerPresenterSavingTests {
  // What a device, an iPad unless given, shows of Studio's picture while it saves as `saving` says, the stats on.
  private func saved(
    _ saving: SavingShown,
    watching: Watching? = nil,
    note: String? = nil,
    carried: DataCount = .zero,
    here: Here = .iPad
  ) -> ViewerChromeState {
    var macs = VisitMacs(own: "Studio", id: "", thisDevice: "iPad", looks: MacLooks(), here: .mac)
    macs.here = here
    return ViewerPresenter.chrome(
      ChromeFacts(
        macs: macs,
        phase: .connected(watching ?? Watching.sample()),
        mode: .watching,
        scale: .fit,
        showsStats: true,
        connectingShown: true,
        reconnectingShown: true,
        stillWaiting: false,
        passingNote: note,
        pairAgainFailed: nil,
        routed: false,
        keys: "⌘/",
        keysCapped: "⌘ /",
        saving: saving,
        carried: { carried }
      )
    )
  }

  private func saving(
    _ reason: SavingReason?,
    cap: FrameCap = .thirty,
    sleepsSooner: Bool = false,
    saveEnergy: Bool = true,
    note: SavingShown.Note? = nil
  ) -> SavingShown {
    SavingShown(reason: reason, cap: cap, sleepsSooner: sleepsSooner, saveEnergy: saveEnergy, note: note)
  }

  @Test("a Mac's header carries no mark and its stats card is as it was")
  func noMarkOnAMac() {
    let shown = ChromeFacts.chrome(.connected(.sample()))
    #expect(shown.saving == nil)
    #expect(shown.savingCard == nil)
    #expect(shown.note == nil)
    let labels = ViewerPresenter.stats(Watching.sample())
      .map(\.label)
    #expect(!labels.contains(ViewerWords.saving))
    let visit = VisitShown(
      address: "work",
      choiceID: "work",
      serial: 1,
      chrome: shown,
      letIn: true,
      ended: false,
      onStage: true,
      pulse: 0
    )
    #expect(visit.page?.0.saving == nil)
  }

  @Test("the iPad's mark is a leaf in Low Power Mode and a thermometer when warm")
  func mark() {
    let leaf = saved(saving(.lowPowerMode)).saving
    #expect(leaf?.symbol == "leaf.fill")
    #expect(leaf?.tone == .chosen)
    #expect(leaf?.label == "Saving energy")
    #expect(leaf?.value == "Low Power Mode is on")
    #expect(leaf?.hint == "Shows what Echo saves, and turns it off.")
    #expect(saved(saving(.lowDataMode)).saving?.symbol == "leaf.fill")
    #expect(saved(saving(.lowDataMode)).saving?.value == "Low Data Mode is on")
    let warm = saved(saving(.warm)).saving
    #expect(warm?.symbol == "thermometer.medium")
    #expect(warm?.tone == .heat)
    #expect(warm?.value == "This iPad is warm")
    let hot = saved(saving(.hot, cap: .fifteen)).saving
    #expect(hot?.symbol == "thermometer.high")
    #expect(hot?.value == "This iPad is hot")
    // Nothing a person can feel is saved: no mark, and no card.
    let nothing = saved(saving(nil, cap: .sixty))
    #expect(nothing.saving == nil)
    #expect(nothing.savingCard == nil)
  }

  @Test("the mark stands in the bar's header beside the state, and stays while the picture is paused")
  func markInTheHeader() {
    let shown = saved(saving(.lowPowerMode))
    let visit = VisitShown(
      address: "studio",
      choiceID: "studio",
      serial: 1,
      chrome: shown,
      letIn: true,
      ended: false,
      onStage: true,
      pulse: 0
    )
    #expect(visit.page?.0.saving == shown.saving)
    var silent = Watching.sample()
    silent.silent = true
    #expect(saved(saving(.lowPowerMode), watching: silent).saving == shown.saving)
    // With no picture to show, there is no mark.
    #expect(saved(saving(.lowPowerMode), watching: Watching.sample(.locked)).saving == nil)
  }

  @Test("the card names the reason and each step that holds")
  func card() {
    let lowPower = saved(saving(.lowPowerMode, sleepsSooner: true)).savingCard
    #expect(lowPower?.title == "Low Power Mode is on")
    #expect(lowPower?.symbol == "leaf.fill")
    let lines = [
      "Studio's picture shows up to 30 frames a second.",
      "This iPad's screen may sleep sooner while Studio's screen is still.",
    ]
    #expect(lowPower?.lines == lines)
    #expect(lowPower?.saveEnergy == SwitchRowState(title: "Save Energy", detail: nil, isOn: true))
    #expect(lowPower?.footnote == "Also in Settings, under Picture.")
    // A device whose screen keeps its usual time doesn't say it sleeps sooner.
    #expect(saved(saving(.lowDataMode)).savingCard?.lines == [lines[0]])
    let hot = saved(saving(.hot, cap: .fifteen, sleepsSooner: true)).savingCard
    #expect(hot?.title == "This iPad is hot")
    #expect(hot?.lines.first == "Studio's picture shows up to 15 frames a second.")
    #expect(hot?.footnote == "A warm iPad slows the picture even with Save Energy off, to protect it.")
    let off = saved(saving(.warm, saveEnergy: false, note: .warm)).savingCard
    #expect(off?.title == "This iPad is warm")
    #expect(off?.saveEnergy.isOn == false)
    #expect(off?.footnote == hot?.footnote)
  }

  @Test("the iPad's stats card says what it saves")
  func savingLine() {
    let lines = saved(saving(.lowDataMode)).statsLines
    #expect(lines[11] == StatsLine(label: "Saving", value: "Low Data Mode is on"))
    #expect(saved(saving(nil, cap: .sixty)).statsLines[11] == StatsLine(label: "Saving", value: ViewerWords.none))
  }

  @Test("the iPad's stats card shows the visit's data")
  func visitData() {
    let carried = DataCount(
      sentBytes: 2_000_000,
      sentPackets: 1_500,
      receivedBytes: 36_000_000,
      receivedPackets: 25_000
    )
    let lines = saved(saving(.lowDataMode), carried: carried).statsLines
    #expect(lines.count == 13)
    #expect(lines.last == StatsLine(label: "This visit", value: "38 MB"))
  }

  @Test("what the visit carried is read only where the stats card shows it, once for each card drawn")
  func carriedReadOnlyWhenShown() {
    var reads = 0
    var facts = ChromeFacts.sample(.connected(.sample()), here: .iPad)
    facts.saving = saving(.lowDataMode)
    facts.carried = {
      reads += 1
      return .zero
    }
    _ = ViewerPresenter.chrome(facts)
    #expect(reads == 0)
    facts.showsStats = true
    _ = ViewerPresenter.chrome(facts)
    #expect(reads == 1)
    facts.showsStats = false
    _ = ViewerPresenter.chrome(facts)
    #expect(reads == 1)
  }

  @Test("with no reader the card has no line for the visit's data, and a reader that measured none says so")
  func unavailableIsNotZero() {
    var facts = ChromeFacts.sample(.connected(.sample()), here: .iPad)
    facts.saving = saving(.lowDataMode)
    facts.showsStats = true
    let unread = ViewerPresenter.chrome(facts)
      .statsLines
    let labels = unread.map(\.label)
    #expect(!labels.contains(ViewerWords.thisVisit))
    #expect(unread.last == StatsLine(label: "Saving", value: "Low Data Mode is on"))
    facts.carried = { .zero }
    let none = ViewerPresenter.chrome(facts)
      .statsLines
    #expect(none.count == unread.count + 1)
    #expect(none.last == StatsLine(label: "This visit", value: "Zero KB"))
  }

  @Test("the visit's data shows where the device gives what it saves, and not where it gives nothing")
  func carriedWhereItSaves() {
    let mac = VisitFacts(
      name: "Home",
      here: .mac,
      looks: MacLooks(),
      showsStats: true,
      shortcut: ControlShortcut(keyCode: 53, character: "⎋", modifiers: .command)
    )
    var iPad = mac
    (iPad.here, iPad.saving) = (.iPad, saving(.lowDataMode))
    let state = VisitState()
    #expect(state.chromeFacts(mac, canDownload: false) { .zero }.carried == nil)
    #expect(state.chromeFacts(iPad, canDownload: false) { .zero }.carried != nil)
  }

  @Test("a hot iPad says so at the picture's foot, under a note already there")
  func hotNote() {
    let hot = saving(.hot, cap: .fifteen, note: .hot)
    let words = "This iPad is hot. Studio's picture is slower until it cools."
    #expect(saved(hot).note == words)
    // A note already there stays: why Control is greyed out, or one that passes.
    #expect(saved(hot, watching: Watching.sample(.watchOnly)).note == ViewerWords.watchOnly("Studio"))
    #expect(saved(hot, note: "copied").note == "copied")
    // While only warm, with Save Energy on, the mark alone says it.
    #expect(saved(saving(.warm)).note == nil)
  }

  @Test("with Save Energy off, a warm iPad's note says why")
  func warmNote() {
    let warm = saving(.warm, saveEnergy: false, note: .warm)
    #expect(saved(warm).note == "This iPad is warm. Studio's picture is slower until it cools.")
    #expect(saved(warm).saving?.symbol == "thermometer.medium")
  }

  @Test("every saving sentence names the device that saves, as a sentence begins with it or holds it")
  func savingWords() {
    for (here, first, kind) in [(Here.iPad, "This iPad", "iPad"), (.iPhone, "This iPhone", "iPhone")] {
      #expect(ViewerWords.savingReason(.warm, here: here) == "\(first) is warm")
      #expect(ViewerWords.savingReason(.hot, here: here) == "\(first) is hot")
      #expect(ViewerWords.savingReason(.lowPowerMode, here: here) == "Low Power Mode is on")
      #expect(ViewerWords.savingReason(.lowDataMode, here: here) == "Low Data Mode is on")
      #expect(
        ViewerWords.savingScreen("Studio", here: here)
          == "\(first)'s screen may sleep sooner while Studio's screen is still."
      )
      #expect(
        ViewerWords.savingHeatFootnote(here)
          == "A warm \(kind) slows the picture even with Save Energy off, to protect it."
      )
      #expect(
        ViewerWords.savingNote(.hot, name: "Studio", here: here)
          == "\(first) is hot. Studio's picture is slower until it cools."
      )
      #expect(
        ViewerWords.savingNote(.warm, name: "Studio", here: here)
          == "\(first) is warm. Studio's picture is slower until it cools."
      )
    }
    #expect(ViewerWords.savingCap("Studio", cap: .thirty) == "Studio's picture shows up to 30 frames a second.")
  }

  @Test("a Mac that gives what it saves says so of itself, with the mark, the card, the note and the stats line")
  func macSaving() {
    let hot = saved(saving(.hot, cap: .fifteen, sleepsSooner: true, note: .hot), here: .mac)
    #expect(hot.saving?.value == "This Mac is hot")
    #expect(hot.savingCard?.title == "This Mac is hot")
    #expect(
      hot.savingCard?.lines == [
        "Studio's picture shows up to 15 frames a second.",
        "This Mac's screen may sleep sooner while Studio's screen is still.",
      ]
    )
    #expect(hot.savingCard?.footnote == "A warm Mac slows the picture even with Save Energy off, to protect it.")
    #expect(hot.note == "This Mac is hot. Studio's picture is slower until it cools.")
    let lowData = saved(saving(.lowDataMode), here: .mac)
    #expect(lowData.saving?.value == "Low Data Mode is on")
    #expect(lowData.statsLines.contains(StatsLine(label: ViewerWords.saving, value: "Low Data Mode is on")))
  }
}
