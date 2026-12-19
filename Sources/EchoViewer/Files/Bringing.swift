import EchoLink
import Foundation

/// Where fetched files arrive on this device, what comes by itself and where it goes: a seam, live on the disk and the
/// device's clipboard, and faked in tests.
public struct Bringing: Sendable {
  /// Puts what came on the clipboard: `since` is the clipboard's change count it answers, and `claim` takes the
  /// fetch's place for good, false once the person cancelled it or a newer copy took its place. Called last, just
  /// before writing, so a cancel either comes before it and nothing is written, or after it and comes too late.
  public typealias Copy =
    @Sendable (_ files: ClipboardFiles, _ since: Int, _ claim: @escaping @Sendable () -> Bool)
    async -> ClipboardPlacing

  /// Where files arrive, one folder per visit, and are kept once whole, so what was pasted can still be read after it.
  public var folder: ArrivalFolder
  /// What comes here by itself, as this device takes it.
  public var alone: BringAlone
  /// Puts what came on this device's clipboard, only while the visit may still write there, the clipboard can be
  /// written, nothing was copied here since `since`, and the fetch still claims its place: what became of it.
  public var copy: Copy

  /// Creates where fetched files go.
  ///
  /// - Parameters:
  ///   - folder: Where files arrive and are kept.
  ///   - alone: What comes here by itself.
  ///   - copy: Puts what came on the clipboard.
  public init(folder: ArrivalFolder, alone: BringAlone, copy: @escaping Copy) {
    self.folder = folder
    self.alone = alone
    self.copy = copy
  }
}
