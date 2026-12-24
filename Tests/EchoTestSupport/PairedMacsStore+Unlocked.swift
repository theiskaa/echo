import EchoLink
import Foundation

extension PairedMacsStore {
  /// A store that takes no lock to change its list, for a list only a test reads.
  ///
  /// - Parameters:
  ///   - keeping: Where the list is kept.
  ///   - seal: Signs and checks the list.
  ///   - file: Where a copy is kept for older builds of Echo; nil for none.
  public init(keeping: ListKeeping, seal: Seal, file: URL? = nil) {
    self.init(keeping: keeping, seal: seal, file: file, lock: ListLock(nil))
  }
}
