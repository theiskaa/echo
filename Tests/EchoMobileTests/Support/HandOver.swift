import Foundation

@testable import EchoMobile

/// A hand-over an item's app was asked for: the folder its file goes in, and what tells Echo the file is there.
struct HandOver: Sendable {
  /// The folder the file goes in.
  let folder: URL
  /// Tells Echo where the file was put, or nil once it failed.
  let copied: HandedItem.Copied
}
