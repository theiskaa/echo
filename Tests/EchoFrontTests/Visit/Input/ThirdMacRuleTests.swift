import Testing

@testable import EchoFront

/// Whose the picture's window is while a viewer controls the device it is on, decided in one place.
struct ThirdMacRuleTests {
  private typealias Step = @Sendable (inout ThirdMacRule) -> Void

  // Everything but a viewer that can come to a window, at one moment.
  private static let steps: [Step] = [
    { $0.tookKeys(at: .zero) },
    { $0.lostKeys(inEcho: false) },
    { $0.lostKeys(inEcho: true) },
    { $0.acted(atWindow: true, at: .zero) },
    { $0.acted(atWindow: false, at: .zero) },
    { $0.settled() },
    { $0.viewer(controls: false) { false } },
  ]

  // A window a viewer gave the keys.
  private func takenByViewer() -> ThirdMacRule {
    var rule = ThirdMacRule()
    rule.viewer(controls: true) { false }
    rule.tookKeys(at: .zero)
    return rule
  }

  @Test("with no viewer controlling the device nothing is held back, whatever comes to its window in whatever order")
  func nothingWithoutViewer() {
    var reached: [ThirdMacRule] = [ThirdMacRule()]
    for _ in 1...5 {
      reached = reached.flatMap { rule in
        Self.steps.map { step in
          var next = rule
          step(&next)
          return next
        }
      }
      #expect(reached.allSatisfy { $0.mayControl })
    }
  }

  @Test("while a viewer controls the device, its window is its own person's only once they did something at it")
  func waitsForPerson() {
    var rule = takenByViewer()
    #expect(!rule.mayControl)
    rule.acted(atWindow: false, at: .zero)
    #expect(!rule.mayControl)
    rule.acted(atWindow: true, at: .zero)
    #expect(rule.mayControl)
  }

  @Test("what the person did in Echo, at the window or elsewhere, counts if the window gets the keys within a second")
  func pressBeforeKeys() {
    for atWindow in [false, true] {
      for (wait, counts) in [(Duration.zero, true), (.seconds(1), true), (.milliseconds(1_001), false)] {
        var rule = ThirdMacRule()
        rule.viewer(controls: true) { false }
        rule.acted(atWindow: atWindow, at: .seconds(5))
        rule.tookKeys(at: .seconds(5) + wait)
        #expect(rule.mayControl == counts, "after \(wait), at the window: \(atWindow)")
      }
    }
  }

  @Test("the keys gone to a panel over the window or to Settings leave it the person's; gone to another app, nobody's")
  func keysGoneElsewhere() {
    var rule = takenByViewer()
    rule.acted(atWindow: true, at: .zero)
    // AppKit tells the window gave them up before it tells who took them.
    rule.lostKeys(inEcho: false)
    rule.tookKeys(at: .zero)
    rule.settled()
    #expect(rule.mayControl)
    rule.lostKeys(inEcho: true)
    rule.settled()
    #expect(rule.mayControl)
    rule.lostKeys(inEcho: false)
    rule.settled()
    #expect(!rule.mayControl)
    rule.tookKeys(at: .zero)
    #expect(!rule.mayControl)
  }

  @Test("a window only a viewer had is nobody's once Settings takes its keys, so what the person does there counts")
  func viewersKeysToSettings() {
    var rule = takenByViewer()
    rule.lostKeys(inEcho: true)
    rule.settled()
    rule.acted(atWindow: false, at: .zero)
    rule.tookKeys(at: .zero)
    #expect(rule.mayControl)
  }

  @Test("with a viewer controlling the device, the picture shows only to its person, and not where the system draws it")
  func pictureCovered() {
    var rule = takenByViewer()
    #expect(!rule.mayShow(drawnBySystem: false))
    rule.acted(atWindow: true, at: .zero)
    #expect(rule.mayShow(drawnBySystem: false))
    #expect(!rule.mayShow(drawnBySystem: true))
    rule.viewer(controls: false) { false }
    #expect(rule.mayShow(drawnBySystem: true))
  }

  @Test("as a viewer comes nobody is at the window until they do something there, but for one holding the mouse button")
  func viewerComes() {
    for (touched, held) in [(true, true), (true, false), (false, true), (false, false)] {
      var rule = ThirdMacRule()
      rule.tookKeys(at: .zero)
      if touched {
        rule.acted(atWindow: true, at: .zero)
      }
      rule.viewer(controls: true) { held }
      #expect(rule.mayControl == (touched && held), "touched \(touched), held \(held)")
    }
  }

  @Test("a window a viewer left with the keys still waits for the person once the viewer has gone")
  func viewerGoes() {
    var rule = takenByViewer()
    rule.viewer(controls: false) { false }
    #expect(!rule.mayControl)
    rule.acted(atWindow: true, at: .zero)
    #expect(rule.mayControl)
  }

  @Test("a drag is judged as it first comes, whoever controls the device by its drop; with no viewer any is taken")
  func dragJudgedOnce() {
    for (viewed, held, taken) in [(false, false, true), (true, true, true), (true, false, false)] {
      var rule = ThirdMacRule()
      rule.viewer(controls: viewed) { false }
      #expect(rule.mayTake(drag: 1) { held } == taken)
      // The button is up, and a viewer came or went meanwhile.
      rule.viewer(controls: !viewed) { false }
      #expect(rule.mayTake(drag: 1) { false } == taken)
      #expect(rule.mayTake(drag: 2) { false } == viewed)
    }
  }
}
