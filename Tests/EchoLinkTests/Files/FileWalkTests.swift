import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoLink

struct FileWalkTests {
  private static func url(_ path: String) -> URL {
    URL(filePath: path)
  }

  private static func paths(_ walk: FileWalk) -> [String] {
    walk.items.map { $0.entry.path.parts.joined(separator: "/") }
  }

  @Test("a folder's entry goes before what is inside it, and what is inside goes in name order")
  func order() {
    let tree = FileTree([
      "/d": .folder, "/d/proj": .folder, "/d/proj/b.txt": .file(Data("bb".utf8), runs: false),
      "/d/proj/a": .folder, "/d/proj/a/x": .file(Data("x".utf8), runs: true),
    ])
    let walk = FileWalk([Self.url("/d/proj")], source: tree.source)
    #expect(Self.paths(walk) == ["proj", "proj/a", "proj/a/x", "proj/b.txt"])
    #expect(walk.bytes == 3)
    #expect(walk.roots == ["proj"])
  }

  @Test("a walk stopped looks at nothing more, and says it holds only a part")
  func stopped() {
    let tree = FileTree([
      "/d": .folder, "/d/proj": .folder, "/d/proj/a": .file(Data("a".utf8), runs: false),
      "/d/proj/b": .file(Data("b".utf8), runs: false), "/d/proj/c": .file(Data("c".utf8), runs: false),
    ])
    var asked = 0
    let walk = FileWalk([Self.url("/d/proj")], source: tree.source) {
      asked += 1
      return asked == 3
    }
    #expect(walk.stopped)
    #expect(Self.paths(walk) == ["proj", "proj/a"])
    #expect(asked == 3)
    #expect(!FileWalk([Self.url("/d/proj")], source: tree.source).stopped)
  }

  @Test("a link that points inside the folder is kept and one that points outside is left out and counted")
  func links() throws {
    let tree = FileTree([
      "/d": .folder, "/d/proj": .folder, "/d/proj/lib": .folder, "/d/proj/lib/x": .file(Data(), runs: false),
      "/d/proj/in": .link("lib/x"), "/d/proj/lib/up": .link("../lib"), "/d/proj/abs": .link("/d/proj/lib/x"),
      "/d/proj/out": .link("../elsewhere"), "/d/proj/etc": .link("/etc"),
    ])
    let walk = FileWalk([Self.url("/d/proj")], source: tree.source)
    #expect(walk.linksLeftOut == 2)
    let kept = walk.items.compactMap { item -> String? in
      guard case .link(let up, let path) = item.entry.item else {
        return nil
      }
      return "\(item.entry.path.parts.last ?? "")>\(up):\(path.parts.joined(separator: "/"))"
    }
    #expect(kept.sorted() == ["abs>0:lib/x", "in>0:lib/x", "up>1:lib"])
  }

  @Test("a link to a folder it is in climbs one more and names it")
  func linkToOwnFolder() throws {
    let steps = try #require(FileWalk.steps(from: ["proj", "lib"], to: ["proj"]))
    #expect(steps.up == 2)
    #expect(steps.path == ["proj"])
  }

  @Test("two dropped items of one name, from different folders, get a number as Finder's copies do")
  func sameName() {
    let tree = FileTree([
      "/a": .folder, "/a/notes.txt": .file(Data(), runs: false),
      "/b": .folder, "/b/Notes.txt": .file(Data(), runs: false),
    ])
    let walk = FileWalk([Self.url("/a/notes.txt"), Self.url("/b/Notes.txt")], source: tree.source)
    #expect(walk.roots == ["notes.txt", "Notes 2.txt"])
  }

  @Test("the names a drag is offered by, before any walk, are the names its walk then goes by")
  func namesBeforeTheWalk() {
    let tree = FileTree([
      "/a": .folder, "/a/notes.txt": .file(Data(), runs: false),
      "/b": .folder, "/b/Notes.txt": .file(Data(), runs: false),
    ])
    let dropped = [Self.url("/a/notes.txt"), Self.url("/b/Notes.txt"), Self.url("/a")]
    #expect(FileWalk.names(of: dropped) == FileWalk(dropped, source: tree.source).roots)
  }

  @Test("devices, pipes and sockets are neither sent nor counted")
  func devices() {
    let tree = FileTree(["/d": .folder, "/d/f": .folder, "/d/f/pipe": .device, "/d/f/a": .file(Data(), runs: false)])
    let walk = FileWalk([Self.url("/d/f")], source: tree.source)
    #expect(Self.paths(walk) == ["f", "f/a"])
  }

  @Test("a walk stops one item past the most a transfer carries")
  func tooMany() {
    var nodes: [String: FileTree.Node] = ["/d": .folder, "/d/f": .folder]
    for index in 0..<10 {
      nodes["/d/f/\(index)"] = .file(Data(), runs: false)
    }
    let walk = FileWalk([Self.url("/d/f")], source: FileTree(nodes).source, limit: 5)
    #expect(walk.tooMany)
    #expect(walk.items.count == 5)
  }

  @Test("an item that can't be looked at stops the walk and is named")
  func unreadable() {
    let walk = FileWalk([Self.url("/gone.txt")], source: FileTree().source)
    #expect(walk.unreadable == "gone.txt")
  }

  @Test("a name too long to send keeps its extension, for an item dropped, one in a folder and a link to it")
  func longNames() throws {
    let long = String(repeating: "あ", count: 90) + ".pdf"
    let sent = String(repeating: "あ", count: 83) + ".pdf"
    let tree = FileTree([
      "/d": .folder, "/d/\(long)": .file(Data(), runs: false), "/d/l": .link(long),
    ])
    #expect(FileWalk.names(of: [Self.url("/d/\(long)")]) == [sent])
    let walk = FileWalk([Self.url("/d")], source: tree.source)
    #expect(Self.paths(walk) == ["d", "d/l", "d/\(sent)"])
    #expect(walk.items[1].entry.item == .link(up: 0, path: try #require(WirePath([sent]))))
  }

  @Test("two items in one folder whose names differ only in case stop the walk, unless one of them doesn't go")
  func namesTheOtherMacTakesAsOne() {
    var nodes: [String: FileTree.Node] = [
      "/d": .folder, "/d/Makefile": .file(Data(), runs: false), "/d/makefile": .device,
    ]
    #expect(FileWalk([Self.url("/d")], source: FileTree(nodes).source).unreadable == nil)
    nodes["/d/makefile"] = .file(Data(), runs: false)
    #expect(FileWalk([Self.url("/d")], source: FileTree(nodes).source).unreadable == "makefile")
  }
}
