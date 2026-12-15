import EchoLink
import Foundation

/// Where fetched files arrive on this device, what comes by itself and where it goes: a seam, live on the disk and the
/// device's clipboard, and faked in tests.
public struct Bringing: Sendable {
  /// Where files arrive, one folder per visit, and are kept once whole, so what was pasted can still be read after it.
  public var folder: ArrivalFolder
  /// What comes here by itself, as this device takes it.
  public var alone: BringAlone
  /// Puts what came on this Mac's clipboard, only while the visit may still write there and nothing was copied here
  /// since the clipboard's change count read `since`: whether it went on.
  public var copy: @Sendable (_ files: ClipboardFiles, _ since: Int) async -> Bool

  /// Creates the seam from its parts.
  ///
  /// - Parameters:
  ///   - folder: Where files arrive and are kept.
  ///   - alone: What comes here by itself.
  ///   - copy: Puts what came on the clipboard.
  public init(
    folder: ArrivalFolder,
    alone: BringAlone,
    copy: @escaping @Sendable (_ files: ClipboardFiles, _ since: Int) async -> Bool
  ) {
    self.folder = folder
    self.alone = alone
    self.copy = copy
  }
}
