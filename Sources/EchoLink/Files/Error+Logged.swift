import Foundation

extension Error {
  /// The error as the log says it: its domain and code, and those of the one under it, as the disk's own is; never its
  /// words, which name the file.
  var logged: String {
    let error = self as NSError
    return ([error] + error.underlyingErrors.map { $0 as NSError })
      .map { "\($0.domain) \($0.code)" }
      .joined(separator: ", ")
  }
}
