import EchoModel

/// Where the person is in the introduction, kept across launches as one word. Pure.
package struct IntroductionProgress: Equatable, Sendable {
  /// Where they stand.
  package enum Standing: Equatable, Sendable {
    /// Nothing is kept, and whether Echo was used here before isn't known yet. No page shows.
    case reading
    /// On a page.
    case at(IntroductionStep)
    /// They chose to leave it for Echo itself. It never opens by itself again.
    case skipped
    /// It is over for good.
    case done
    /// This launch can't know where they stand. No page shows, and nothing is kept.
    case unread
  }

  /// The Mac's pages, and iOS's, in order. The first is the welcome, the last the one that ends it.
  package static let mac: [IntroductionStep] = [.welcome, .use, .allow, .add]
  package static let mobile: [IntroductionStep] = [.welcome, .find]

  /// How far along its front end's pages a page is, 0 for the welcome. Every page but that is one front end's alone.
  ///
  /// - Parameter step: The page.
  /// - Returns: Its place.
  package static func place(of step: IntroductionStep) -> Int {
    mac.firstIndex(of: step) ?? mobile.firstIndex(of: step) ?? 0
  }

  private static let skippedWord = "skipped"
  private static let doneWord = "done"
  // Pages earlier builds had, by the word they kept, each with the page that says now what it said.
  private static let gone = ["onMac": IntroductionStep.find]

  private let steps: [IntroductionStep]
  /// Where they stand now.
  package private(set) var standing: Standing

  /// Reads where the person was.
  ///
  /// - Parameters:
  ///   - kept: The word kept, if any. One of a page that has gone opens the page with what it said, and one not
  ///     known starts it over.
  ///   - steps: The front end's pages.
  ///   - used: Whether Echo was set up here before there was an introduction: they never see it.
  package init(kept: String?, steps: [IntroductionStep], used: Bool) {
    self.steps = steps
    switch kept {
    case Self.doneWord:
      standing = .done
    case Self.skippedWord:
      standing = .skipped
    case let word?:
      let step = IntroductionStep(rawValue: word) ?? Self.gone[word]
      standing = .at(step.flatMap { steps.contains($0) ? $0 : nil } ?? steps.first ?? .welcome)
    case nil:
      standing = used ? .done : .reading
    }
  }

  /// The word to keep; nil while there is nothing to keep, so a word kept before stays.
  package var kept: String? {
    switch standing {
    case .at(let step): step.rawValue
    case .skipped: Self.skippedWord
    case .done: Self.doneWord
    case .reading, .unread: nil
    }
  }

  /// The page showing; nil while the person is in Echo itself, or nothing is known yet.
  package var step: IntroductionStep? {
    if case .at(let step) = standing { step } else { nil }
  }

  /// Whether the person is in Echo itself for the rest of this launch: skipped, done, or not to be known.
  package var isOver: Bool {
    switch standing {
    case .skipped, .done, .unread: true
    case .reading, .at: false
    }
  }

  /// Whether Echo may look for Macs: not before the page that says it looks, as the first look brings up the system's
  /// Local Network question.
  package var mayLook: Bool {
    isOver || (step != nil && step == steps.last)
  }

  /// Whether the Mac's sidebar offers Finish setting up.
  package var offersFinishing: Bool {
    standing == .skipped
  }

  /// What a read of the paired list says, once: with something paired Echo was used before and it is over; with
  /// nothing, the welcome; when the list can't be read, this launch can't know. Does nothing once that is settled.
  ///
  /// - Parameter paired: Whether anything is paired; nil when the list can't be read.
  package mutating func resolve(paired: Bool?) {
    guard standing == .reading else {
      return
    }
    switch paired {
    case true?: standing = .done
    case false?: standing = .at(steps.first ?? .welcome)
    case nil: standing = .unread
    }
  }

  /// This launch can't show it, as with no key to pair with: no page for the rest of the launch. What was kept stays
  /// for the next one.
  package mutating func setAside() {
    if standing != .done {
      standing = .unread
    }
  }

  /// The main button: the next page, or the end after the last.
  package mutating func next() {
    guard let step, let place = steps.firstIndex(of: step) else {
      return
    }
    let after = steps.index(after: place)
    standing = after < steps.endIndex ? .at(steps[after]) : .done
  }

  /// The page before, from any page but the first.
  package mutating func back() {
    guard let step, let place = steps.firstIndex(of: step), place > steps.startIndex else {
      return
    }
    standing = .at(steps[steps.index(before: place)])
  }

  /// Not Now on the welcome: leaves it from a page for Echo itself.
  package mutating func skip() {
    if step != nil {
      standing = .skipped
    }
  }

  /// Finish setting up: the first page after the welcome, which they have seen.
  package mutating func resume() {
    let later = steps.dropFirst()
    if standing == .skipped, let second = later.first {
      standing = .at(second)
    }
  }

  /// Nothing is left to set up: a Mac let this device in, or, skipped, the person did it all from Echo itself. Acts
  /// only on a page or when skipped.
  package mutating func finish() {
    if step != nil || standing == .skipped {
      standing = .done
    }
  }
}
