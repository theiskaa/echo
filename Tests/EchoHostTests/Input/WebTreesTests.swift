import Darwin
import Testing

@testable import EchoHost

@MainActor
struct WebTreesTests {
  // Apps a test drives: which are Chromium's, which trees are on, what was set, and what is kept on disk.
  @MainActor
  private final class Apps {
    var trees: [pid_t: WebTree] = [1: .browser, 2: .electron]
    var on: [pid_t: Bool] = [:]
    var refusing: Set<pid_t> = []
    var launched: [pid_t: Double] = [1: 10, 2: 20, 3: 30]
    var sets: [String] = []
    var kept: [WebTrees.Switched] = []

    var source: WebTrees.Source {
      WebTrees.Source(
        tree: { self.trees[$0] },
        launched: { self.launched[$0] },
        isOn: { app, _ in self.on[app] },
        set: { app, tree, on in
          guard !self.refusing.contains(app) else {
            return false
          }
          self.sets.append("\(app) \(tree.attribute) \(on)")
          self.on[app] = on
          return true
        },
        kept: { self.kept },
        keep: { self.kept = $0 }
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

  @Test("an app that isn't Chromium's, or whose tree was on already, is never switched, so never switched off")
  func leavesOthersAlone() {
    let apps = Apps()
    apps.on[2] = true
    let trees = WebTrees(source: apps.source)
    trees.follow(3, by: "a")
    trees.follow(2, by: "a")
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

  @Test("an app that wouldn't be switched on is kept as nothing")
  func refused() {
    let apps = Apps()
    apps.refusing = [1]
    let trees = WebTrees(source: apps.source)
    trees.follow(1, by: "a")
    #expect(apps.kept.isEmpty)
  }

  @Test("apps left switched on are switched off at the next start, only the same apps still running, and forgotten")
  func leftOnBefore() {
    let apps = Apps()
    apps.kept = [
      WebTrees.Switched(app: 1, launched: 10, tree: .browser),
      WebTrees.Switched(app: 2, launched: 99, tree: .electron),
      WebTrees.Switched(app: 4, launched: 40, tree: .electron),
    ]
    _ = WebTrees(source: apps.source)
    #expect(apps.sets == ["1 AXEnhancedUserInterface false"])
    #expect(apps.kept.isEmpty)
  }
}
