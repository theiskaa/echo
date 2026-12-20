import Darwin
import Testing

@testable import EchoHost

@MainActor
struct WebTreesTests {
  // Apps a test drives: which are Chromium's, which trees are on, what was set and what took, what this copy keeps on
  // disk and what a copy no longer running left.
  @MainActor
  private final class Apps {
    var trees: [pid_t: WebTree] = [1: .browser, 2: .electron]
    var on: [pid_t: Bool?] = [1: false, 2: false]
    var refusing: Set<pid_t> = []
    var launched: [pid_t: Double] = [1: 10, 2: 20, 3: 30]
    var sets: [String] = []
    var kept: [WebTrees.Switched] = []
    var keeps = true
    var left: [WebTrees.Switched] = []

    var source: WebTrees.Source {
      WebTrees.Source(
        tree: { self.trees[$0] },
        launched: { self.launched[$0] },
        isOn: { app, _ in self.on[app] ?? nil },
        set: { app, tree, on in
          self.sets.append("\(app) \(tree.attribute) \(on)")
          guard !self.refusing.contains(app) else {
            return false
          }
          self.on[app] = on
          return true
        },
        left: { self.left },
        forgetLeft: { self.left = [] },
        keep: { apps in
          guard self.keeps else {
            return false
          }
          self.kept = apps
          return true
        }
      )
    }
  }

  @Test("a Chromium app followed is switched on by its own attribute, and back off once no watch follows it")
  func switchesWhileFollowed() {
    let apps = Apps()
    let trees = WebTrees(source: apps.source)
    trees.follow(1, by: "a")
    #expect(apps.kept == [WebTrees.Switched(app: 1, launched: 10, tree: .browser)])
    trees.follow(2, by: "a")
    trees.follow(nil, by: "a")
    #expect(
      apps.sets == [
        "1 AXEnhancedUserInterface true", "2 AXManualAccessibility true", "1 AXEnhancedUserInterface false",
        "2 AXManualAccessibility false",
      ]
    )
    #expect(apps.kept.isEmpty)
  }

  @Test("an app that isn't Chromium's, whose tree was on already, or that doesn't say for certain, is never switched")
  func leavesOthersAlone() {
    let apps = Apps()
    apps.on[2] = true
    apps.on[1] = .some(nil)
    let trees = WebTrees(source: apps.source)
    trees.follow(3, by: "a")
    trees.follow(2, by: "a")
    trees.follow(1, by: "a")
    trees.follow(nil, by: "a")
    #expect(apps.sets.isEmpty)
    #expect(apps.on[2] == true)
  }

  @Test("an app still followed by another watch, as the next session's, stays on until that one lets it go")
  func sharedBetweenWatches() {
    let apps = Apps()
    let trees = WebTrees(source: apps.source)
    trees.follow(1, by: "a")
    trees.follow(1, by: "b")
    trees.follow(nil, by: "a")
    #expect(apps.on[1] == true)
    trees.follow(nil, by: "b")
    #expect(apps.sets == ["1 AXEnhancedUserInterface true", "1 AXEnhancedUserInterface false"])
  }

  @Test("an app is never switched on unless it could be kept first")
  func keptFirst() {
    let apps = Apps()
    apps.keeps = false
    let trees = WebTrees(source: apps.source)
    trees.follow(1, by: "a")
    #expect(apps.sets.isEmpty)
  }

  @Test("a switching off that didn't take stays kept and is tried again at the next change, until it takes")
  func switchOffTriedAgain() {
    let apps = Apps()
    let trees = WebTrees(source: apps.source)
    trees.follow(1, by: "a")
    apps.refusing = [1]
    trees.follow(nil, by: "a")
    #expect(apps.kept.map(\.app) == [1])
    apps.refusing = []
    trees.follow(3, by: "a")
    #expect(apps.on[1] == false)
    #expect(apps.kept.isEmpty)
  }

  @Test("an app that quit, or another given its number, is forgotten and never switched off")
  func goneApp() {
    let apps = Apps()
    let trees = WebTrees(source: apps.source)
    trees.follow(1, by: "a")
    apps.launched[1] = 99
    trees.follow(nil, by: "a")
    #expect(apps.sets == ["1 AXEnhancedUserInterface true"])
    #expect(apps.kept.isEmpty)
  }

  @Test("as Echo quits every app switched on is switched off, whichever watch follows it")
  func letGo() {
    let apps = Apps()
    let trees = WebTrees(source: apps.source)
    trees.follow(1, by: "a")
    trees.follow(2, by: "b")
    trees.letGo()
    #expect(apps.on[1] == false)
    #expect(apps.on[2] == false)
    #expect(apps.kept.isEmpty)
  }

  @Test("apps a copy no longer running left switched on are switched off at start, only the same apps still running")
  func leftOnBefore() {
    let apps = Apps()
    apps.left = [
      WebTrees.Switched(app: 1, launched: 10, tree: .browser),
      WebTrees.Switched(app: 2, launched: 99, tree: .electron),
      WebTrees.Switched(app: 4, launched: 40, tree: .electron),
    ]
    _ = WebTrees(source: apps.source)
    #expect(apps.sets == ["1 AXEnhancedUserInterface false"])
    #expect(apps.left.isEmpty)
    #expect(apps.kept.isEmpty)
  }

  @Test("one left on that wouldn't switch off at start is kept by this copy, and its copy's file forgotten")
  func leftOnStillOn() {
    let apps = Apps()
    apps.refusing = [1]
    apps.left = [WebTrees.Switched(app: 1, launched: 10, tree: .browser)]
    _ = WebTrees(source: apps.source)
    #expect(apps.kept == [WebTrees.Switched(app: 1, launched: 10, tree: .browser)])
    #expect(apps.left.isEmpty)
  }
}
