import Foundation

nonisolated extension UpdateTransport {
  // The feed is a few hundred bytes: half a minute covers a slow link, and a quiet check that can't reach it ends.
  private static let feedLimit: TimeInterval = 30
  // The image is about 4 MB: ten minutes still finishes it on a link of 60 kilobits a second.
  private static let imageLimit: TimeInterval = 600

  /// The network, through one session for the feed and one for the image, each made once.
  static func live() -> Self {
    let feeds = session(limit: feedLimit)
    let images = session(limit: imageLimit)
    return Self(
      fetch: { url, limit in
        try await feeds.data(from: url, delegate: TaskWatch(limit: limit))
      },
      download: { url, limit, received in
        try await images.download(from: url, delegate: TaskWatch(limit: limit, received: received))
      }
    )
  }

  private static func session(limit: TimeInterval) -> URLSession {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.timeoutIntervalForResource = limit
    return URLSession(configuration: configuration)
  }
}
