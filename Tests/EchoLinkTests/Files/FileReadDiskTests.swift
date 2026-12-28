import Darwin
import Foundation
import Testing

@testable import EchoLink

// Files read from the disk, as a source opens what is sent and a store what arrived: bytes up to the count asked, none
// at the end, nil when a read fails.
struct FileReadDiskTests {
  // A folder of its own on the disk for one test, holding a file of these bytes and a folder; the caller removes it.
  private static func folder(_ bytes: Data) throws -> URL {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
    try bytes.write(to: root.appending(path: "a"))
    try FileManager.default.createDirectory(at: root.appending(path: "f"), withIntermediateDirectories: false)
    return root
  }

  // Reads in pieces of four until a read comes back empty or nil, at most four times.
  private static func pieces(_ read: FileRead) -> [Data?] {
    var pieces: [Data?] = []
    for _ in 0..<4 {
      let piece = read.read(4)
      pieces.append(piece)
      if piece?.isEmpty ?? true {
        break
      }
    }
    read.close()
    return pieces
  }

  @Test("a file sent is read up to the count asked, fewer at its end, and nothing past it")
  func sourceEnd() throws {
    let root = try Self.folder(Data("123456".utf8))
    defer { try? FileManager.default.removeItem(at: root) }
    let read = try #require(FileSource.disk.open(root.appending(path: "a")))
    #expect(Self.pieces(read) == [Data("1234".utf8), Data("56".utf8), Data()])
  }

  @Test("a folder, or a file that isn't there, doesn't open to be sent")
  func sourceMissing() throws {
    let root = try Self.folder(Data())
    defer { try? FileManager.default.removeItem(at: root) }
    #expect(FileSource.disk.open(root.appending(path: "f")) == nil)
    #expect(FileSource.disk.open(root.appending(path: "gone")) == nil)
  }

  @Test("an empty file opens and ends at once")
  func emptyFile() throws {
    let root = try Self.folder(Data())
    defer { try? FileManager.default.removeItem(at: root) }
    let read = try #require(FileSource.disk.open(root.appending(path: "a")))
    #expect(Self.pieces(read) == [Data()])
    let store = FileStore.disk(at: root)
    let again = try #require(store.read(["a"]))
    #expect(Self.pieces(again) == [Data()])
  }

  @Test("a file open on the disk whose read fails gives nil, never the empty read of its end")
  func readFails() throws {
    let root = try Self.folder(Data("123456".utf8))
    defer { try? FileManager.default.removeItem(at: root) }
    // Open for writing alone, so every read of it fails.
    let read = FileRead(try FileHandle(forWritingTo: root.appending(path: "a")))
    #expect(Self.pieces(read) == [nil])
  }

  @Test("a file that arrived is read again up to the count asked, fewer at its end, and nothing past it")
  func storeEnd() throws {
    let root = try Self.folder(Data("123456".utf8))
    defer { try? FileManager.default.removeItem(at: root) }
    let store = FileStore.disk(at: root)
    let read = try #require(store.read(["a"]))
    #expect(Self.pieces(read) == [Data("1234".utf8), Data("56".utf8), Data()])
    #expect(store.read(["f"]) == nil)
    #expect(store.read(["gone"]) == nil)
  }

  @Test("a long file read to its end without a wait keeps none of what was read in memory")
  func readingKeepsNothing() throws {
    let root = try Self.folder(Data())
    defer { try? FileManager.default.removeItem(at: root) }
    let long = root.appending(path: "a")
    let size = 256 << 20
    let handle = try FileHandle(forWritingTo: long)
    try handle.truncate(atOffset: UInt64(size))
    try handle.close()
    let file = try #require(FileSource.disk.open(long))
    defer { file.close() }
    let before = try #require(Self.footprint())
    var count = 0
    while let read = file.read(1 << 20), !read.isEmpty {
      count += read.count
    }
    let after = try #require(Self.footprint())
    #expect(count == size)
    // Half the file: tests run beside this one hold memory of their own.
    #expect(after < before + size / 2)
  }

  // The memory this process holds now, in bytes.
  private static func footprint() -> Int? {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
    let result = withUnsafeMutablePointer(to: &info) { info in
      info.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
        task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
      }
    }
    return result == KERN_SUCCESS ? Int(info.phys_footprint) : nil
  }
}
