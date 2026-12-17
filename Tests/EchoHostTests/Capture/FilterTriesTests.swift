import Testing

@testable import EchoHost

struct FilterTriesTests {
  @Test("a filter the stream didn't take is tried once more, then given up, and not as a window that was missed")
  func filterNotTaken() {
    var tries = FilterTries()
    tries.failed()
    #expect(tries.goesOn)
    tries.failed()
    #expect(!tries.goesOn)
    #expect(!tries.missedWindow)
  }

  @Test("a window the capture doesn't list is looked for again each time it is missed, up to the last look")
  func looksAgain() {
    var tries = FilterTries()
    for _ in 0..<FilterTries.looksAgain {
      tries.missed()
    }
    #expect(tries.goesOn)
    #expect(!tries.missedWindow)
    tries.missed()
    #expect(!tries.goesOn)
    #expect(tries.missedWindow)
  }

  @Test("the looks for a window end inside the wait for it, so the wait is answered by a picture that stopped")
  func insideTheWait() {
    // A wait follows every look that missed, the last one too.
    let looking = FilterTries.lookEvery * (FilterTries.looksAgain + 1)
    #expect(looking < HiddenWindows.longestWait)
  }

  @Test(
    "a listing that misses a window which must reach no viewer goes to the stream only if the stream shows it too, and loses none it keeps out"
  )
  func takes() {
    #expect(FilterTries.takes(allowed: true, runningAllowed: true, keepsLeftOut: true))
    #expect(FilterTries.takes(allowed: true, runningAllowed: false, keepsLeftOut: true))
    #expect(FilterTries.takes(allowed: false, runningAllowed: false, keepsLeftOut: true))
    #expect(!FilterTries.takes(allowed: false, runningAllowed: false, keepsLeftOut: false))
    #expect(!FilterTries.takes(allowed: false, runningAllowed: true, keepsLeftOut: true))
  }
}
