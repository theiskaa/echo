/// Why a device saves while it shows a Mac, the strongest first: it is hot, it is warm, its Low Power Mode is on, or
/// its network's Low Data Mode is.
package enum SavingReason: Equatable, Sendable {
  /// The device is hot: the system reads its heat as critical.
  case hot
  /// The device is warm: the system reads its heat as serious.
  case warm
  /// Low Power Mode is on.
  case lowPowerMode
  /// Low Data Mode is on for the network the device is on.
  case lowDataMode
}
