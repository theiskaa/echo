/// The system Echo is built for, where a token's value differs between macOS and iOS.
package enum Platform {
  /// The Mac's value on macOS, the other on iOS: an iPad, and a phone when Echo runs on one.
  package static func pick<Value>(mac: Value, mobile: Value) -> Value {
    #if os(iOS)
      mobile
    #else
      mac
    #endif
  }
}
