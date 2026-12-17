import Foundation

/// Where files another Mac drops on this one go.
struct DropFolders {
  /// Where they arrive.
  let arrivals: URL
  /// Where they stay once handed over.
  let kept: URL
  /// Where files sent to be kept go.
  let sent: URL
}
