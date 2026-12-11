import EchoWire

extension Invite {
  /// Where the Mac that showed the code is dialled first, and remembered: its local host name, so it is found again
  /// where its network lists it, else its address in the tailnet. Nil when the code carries neither.
  public var address: String? {
    host ?? route?.address
  }
}
