import EchoModel
import Testing

@testable import EchoFront

struct IntroductionProgressTests {
  private static func fresh(_ steps: [IntroductionStep] = IntroductionProgress.mac) -> IntroductionProgress {
    var progress = IntroductionProgress(kept: nil, steps: steps, used: false)
    progress.resolve(paired: false)
    return progress
  }

  @Test(
    "the main button goes through a front end's pages in order and ends it after the last",
    arguments: [IntroductionProgress.mac, IntroductionProgress.mobile]
  )
  func next(steps: [IntroductionStep]) {
    var progress = Self.fresh(steps)
    var seen: [IntroductionStep] = []
    while let step = progress.step {
      seen.append(step)
      progress.next()
    }
    #expect(seen == steps)
    #expect(progress.standing == .done)
  }

  @Test("Back goes to the page before, and nowhere from the welcome")
  func back() {
    var progress = Self.fresh()
    progress.back()
    #expect(progress.step == .welcome)
    progress.next()
    progress.next()
    progress.back()
    #expect(progress.step == .use)
  }

  @Test("Not Now on the welcome leaves it, and Finish setting up opens the first page after the welcome")
  func skipThenResume() {
    var progress = Self.fresh()
    progress.skip()
    #expect(progress.standing == .skipped)
    #expect(progress.offersFinishing)
    progress.resume()
    #expect(progress.step == .use)
    #expect(!progress.offersFinishing)
  }

  @Test("Finish setting up does nothing unless it was skipped")
  func resumeOnlyWhenSkipped() {
    var progress = Self.fresh()
    progress.resume()
    #expect(progress.step == .welcome)
  }

  @Test(
    "each standing with a word reads back from it",
    arguments: [
      IntroductionProgress.Standing.at(.welcome), .at(.use), .at(.allow), .at(.add), .skipped, .done,
    ]
  )
  func readsBack(standing: IntroductionProgress.Standing) throws {
    var progress = Self.fresh()
    while progress.standing != standing, progress.step != nil {
      if standing == .skipped {
        progress.skip()
      } else {
        progress.next()
      }
    }
    try #require(progress.standing == standing)
    let again = IntroductionProgress(kept: progress.kept, steps: IntroductionProgress.mac, used: false)
    #expect(again.standing == standing)
  }

  @Test("a word no longer known, or another front end's page, starts it over")
  func unknownWord() {
    #expect(IntroductionProgress(kept: "elsewhere", steps: IntroductionProgress.mac, used: false).step == .welcome)
    #expect(IntroductionProgress(kept: "find", steps: IntroductionProgress.mac, used: false).step == .welcome)
  }

  @Test("the word kept of iOS's page about the Mac, which has gone, opens the page that finds one, on iOS alone")
  func wordOfAPageThatHasGone() {
    #expect(IntroductionProgress(kept: "onMac", steps: IntroductionProgress.mobile, used: false).step == .find)
    #expect(IntroductionProgress(kept: "onMac", steps: IntroductionProgress.mac, used: false).step == .welcome)
  }

  @Test("a word kept wins over Echo having been used before, which alone means it is over")
  func keptBeforeUsed() {
    #expect(IntroductionProgress(kept: "allow", steps: IntroductionProgress.mac, used: true).step == .allow)
    #expect(IntroductionProgress(kept: nil, steps: IntroductionProgress.mac, used: true).standing == .done)
  }

  @Test("with nothing kept it shows no page and keeps no word until the paired list is read")
  func reading() {
    let progress = IntroductionProgress(kept: nil, steps: IntroductionProgress.mac, used: false)
    #expect(progress.standing == .reading)
    #expect(progress.step == nil)
    #expect(progress.kept == nil)
    #expect(!progress.isOver)
    #expect(!progress.mayLook)
  }

  @Test("the first read settles it: over with something paired, the welcome with nothing, unknown when unreadable")
  func resolves() {
    var paired = IntroductionProgress(kept: nil, steps: IntroductionProgress.mac, used: false)
    paired.resolve(paired: true)
    #expect(paired.standing == .done)
    var new = IntroductionProgress(kept: nil, steps: IntroductionProgress.mobile, used: false)
    new.resolve(paired: false)
    #expect(new.step == .welcome)
    var unknown = IntroductionProgress(kept: nil, steps: IntroductionProgress.mac, used: false)
    unknown.resolve(paired: nil)
    #expect(unknown.standing == .unread)
  }

  @Test("a later read changes nothing, so forgetting every Mac never brings the introduction back")
  func resolvesOnce() {
    var done = IntroductionProgress(kept: nil, steps: IntroductionProgress.mac, used: false)
    done.resolve(paired: true)
    done.resolve(paired: false)
    #expect(done.standing == .done)
    var onPage = IntroductionProgress(kept: "allow", steps: IntroductionProgress.mac, used: false)
    onPage.resolve(paired: true)
    #expect(onPage.step == .allow)
    var unread = IntroductionProgress(kept: nil, steps: IntroductionProgress.mac, used: false)
    unread.resolve(paired: nil)
    unread.resolve(paired: false)
    #expect(unread.standing == .unread)
  }

  @Test("set aside, a page or a skipped one shows nothing this launch and its word stays for the next")
  func setAside() {
    var onPage = IntroductionProgress(kept: "allow", steps: IntroductionProgress.mac, used: false)
    onPage.setAside()
    #expect(onPage.standing == .unread)
    #expect(onPage.kept == nil)
    var skipped = IntroductionProgress(kept: "skipped", steps: IntroductionProgress.mac, used: false)
    skipped.setAside()
    #expect(skipped.standing == .unread)
    #expect(!skipped.offersFinishing)
    var done = IntroductionProgress(kept: "done", steps: IntroductionProgress.mac, used: false)
    done.setAside()
    #expect(done.standing == .done)
  }

  @Test("unread is over for the launch: Echo may look, and finishing keeps nothing")
  func unread() {
    var progress = IntroductionProgress(kept: nil, steps: IntroductionProgress.mac, used: false)
    progress.setAside()
    #expect(progress.isOver)
    #expect(progress.mayLook)
    progress.finish()
    progress.next()
    progress.skip()
    #expect(progress.standing == .unread)
    #expect(progress.kept == nil)
  }

  @Test("finishing ends it from a page and when skipped")
  func finish() {
    var onPage = Self.fresh()
    onPage.finish()
    #expect(onPage.standing == .done)
    var skipped = Self.fresh()
    skipped.skip()
    skipped.finish()
    #expect(skipped.standing == .done)
    var reading = IntroductionProgress(kept: nil, steps: IntroductionProgress.mac, used: false)
    reading.finish()
    #expect(reading.standing == .reading)
  }

  @Test("Echo may look for Macs on the last page and once it is over, never on a page before")
  func mayLook() {
    var progress = Self.fresh(IntroductionProgress.mobile)
    #expect(!progress.mayLook)
    progress.next()
    #expect(progress.step == .find)
    #expect(progress.mayLook)
    progress.next()
    #expect(progress.mayLook)
    var skipped = Self.fresh()
    skipped.skip()
    #expect(skipped.mayLook)
  }
}
