import EchoLink
import EchoWire

/// One list of a tailnet's Macs a front end kept, and the key of the Mac that told it.
struct TailnetHeard: Equatable {
  let key: KeyHash
  let macs: [TailnetMac]
}
