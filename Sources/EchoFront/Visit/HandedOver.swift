import Foundation

/// Files an app handed over as it promised, received into a folder of Echo's own.
package struct HandedOver: Sendable {
  /// The files that came.
  package var files: [URL]
  /// The folder they came into, removed once they are sent.
  package var folder: URL
  /// How many files promised never came.
  package var missed: Int

  /// Creates what was handed over.
  ///
  /// - Parameters:
  ///   - files: The files that came.
  ///   - folder: The folder they came into.
  ///   - missed: How many promised never came.
  package init(files: [URL], folder: URL, missed: Int) {
    self.files = files
    self.folder = folder
    self.missed = missed
  }
}
