#if DEBUG
  import Foundation

  /// The paired Macs as an ask from outside the window reads them. Pure.
  nonisolated enum GlanceList {
    /// The Mac opened last: among the paired Macs, the one opened most lately; with none opened yet, the one paired
    /// first.
    ///
    /// - Parameters:
    ///   - paired: The paired Macs' ids, in the order they were paired.
    ///   - lastOpened: When each Mac was last opened, by its id.
    /// - Returns: Its id; nil with no Mac paired.
    static func recent(of paired: [String], lastOpened: [String: Date]) -> String? {
      let opened = paired.compactMap { id in lastOpened[id].map { (id: id, at: $0) } }
      return opened.max { $0.at < $1.at }?.id ?? paired.first
    }
  }
#endif
