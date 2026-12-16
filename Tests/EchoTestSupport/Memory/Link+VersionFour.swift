import EchoLink
import EchoWire
import Foundation

extension Link {
  /// One end of a link in memory, of this build, whose other end is played by hand as a version 4 build, in bytes:
  /// what this end sends reaches `received` as it was written, and what `send` puts goes to this end as it is, read by
  /// this build's own codec.
  ///
  /// - Parameters:
  ///   - local: This end's key.
  ///   - peer: The other end's key.
  /// - Returns: This end, the other end's way to send bytes and to take the next message's bytes, and a function that
  ///   ends the link for both.
  public static func facingVersionFour(
    local: KeyHash,
    peer: KeyHash
  ) -> (
    link: Link,
    send: @Sendable (Data) throws(LinkError) -> Void,
    received: @Sendable () async throws(LinkError) -> Data,
    close: @Sendable () -> Void
  ) {
    let out = MemoryPipe()
    let back = MemoryPipe()
    // The other lanes are this build's own, as nothing reaches them before the first messages.
    let rest = rawPair(viewer: local, host: peer)
    let close: @Sendable () -> Void = {
      out.close()
      back.close()
      rest.close()
    }
    let control = LaneStream<ControlMessage>(
      send: { (message: Data) async throws(LinkError) in try out.put(message) },
      receive: { (longest: Int) async throws(LinkError) -> (kind: UInt8, body: Data) in
        let message = try await back.take(cancelled: close)
        let header = message.prefix(Framing.headerSize)
        let (length, kind) = try LaneStream<ControlMessage>.unframe(header, longest: longest)
        guard message.count == Framing.headerSize + length else {
          throw .garbled
        }
        return (kind, message.dropFirst(Framing.headerSize))
      }
    )
    let link = Link(
      local: local,
      peer: peer,
      control: control,
      input: rest.viewer.input,
      video: rest.viewer.video,
      ending: Ending(),
      kept: EndedConnections.kept,
      ends: close
    )
    return (
      link,
      { (bytes: Data) throws(LinkError) in try back.put(bytes) },
      { () async throws(LinkError) -> Data in try await out.take(cancelled: close) },
      close
    )
  }
}
