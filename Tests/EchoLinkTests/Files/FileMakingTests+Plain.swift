import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoLink

// Blocks that go as they are: where each is cut, what it holds part by part, and that a packed block holds the same.
extension FileMakingTests {
  // Each step in a word and its sizes: a plain block's parts as e for an entry and the byte count of each run of data.
  private static func shape(_ steps: [FileStep]) -> [String] {
    steps.map { step in
      switch step {
      case .plain(let parts, let size):
        let each = parts.map { part in
          switch part {
          case .entry: "e"
          case .bytes(let bytes): "\(bytes.count)"
          }
        }
        return "plain \(size): " + each.joined(separator: " ")
      case .packed(let block, _, let files):
        return "packed \(block.unpacked) holding \(files)"
      case .from(let from, let handed):
        return "from \(from.offset) after \(handed)"
      case .unreadable(let root):
        return "unreadable \(root ?? "")"
      }
    }
  }

  // Random files of mixed sizes, one empty, around a folder, so blocks are cut inside files and between entries.
  private static let mixed = FileTree([
    "/d": .folder, "/d/a": .file(.noise(300_000), runs: false), "/d/b": .file(Data(), runs: false),
    "/d/c": .folder, "/d/c/d": .file(.noise(900_000), runs: false), "/d/e": .file(.noise(65_536), runs: false),
    "/d/f": .file(.noise(1), runs: false),
  ])

  @Test("blocks that go as they are are cut where a whole message no longer fits, each file's data one run")
  func plainShape() async throws {
    let steps = await Self.steps(["/d"], from: Self.mixed)
    #expect(
      Self.shape(steps) == [
        "plain 1048656: e e 300000 e e e 748431",
        "plain 217187: 151569 e 65536 e 1",
      ]
    )
  }

  @Test("blocks that go as they are hold every byte of every file once, in the walk's order")
  func plainWhole() async throws {
    let steps = await Self.steps(["/d"], from: Self.mixed)
    let walk = FileWalk([URL(filePath: "/d")], source: Self.mixed.source)
    var expected: [FileStep.Part] = []
    for item in walk.items {
      FileStep.add(.entry(item.entry), to: &expected)
      if let url = item.source, case .file(let data, _)? = Self.mixed.node(url.path(percentEncoded: false)),
        !data.isEmpty
      {
        FileStep.add(.bytes(data), to: &expected)
      }
    }
    #expect(try Self.parts(of: steps) == expected)
  }

  @Test("files of text go packed a whole block at a time, each block holding the bytes of files it says")
  func packedSameCuts() async throws {
    let text = FileTree([
      "/d": .folder, "/d/a": .file(.logLines(300_000), runs: false), "/d/b": .file(Data(), runs: false),
      "/d/c": .folder, "/d/c/d": .file(.logLines(900_000), runs: false), "/d/e": .file(.logLines(65_536), runs: false),
      "/d/f": .file(.logLines(1), runs: false),
    ])
    let steps = await Self.steps(["/d"], from: text)
    #expect(Self.shape(steps) == ["packed 1048656 holding 1048431", "packed 217391 holding 217305"])
  }
}
