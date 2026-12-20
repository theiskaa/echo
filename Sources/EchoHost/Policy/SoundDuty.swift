import EchoWire

/// What the Mac's sound owner does next, from the newest news and what it holds, the first that is owed in this
/// order: a setup no longer admitted, or whose capture or sending failed, stops first; then an ask waiting for the
/// person here is settled once they answered, or it ended or was replaced; then a stop the viewer is owed word of is
/// told; then the newest ask not yet taken up is taken up, once the lock is read for one that asks for sound, or
/// passed over when it only carries on a press over for good; then a ready that names the setup waiting starts its
/// capture. The owner reads the news afresh after each, as anything may come while it acts.
enum SoundDuty: Equatable {
  /// What the owner serves: the ask it answers, its setup's epoch, and whether its capture started.
  struct Served: Equatable {
    /// The ask it answers.
    let request: UInt32
    /// Its setup's epoch.
    let epoch: UInt32
    /// Whether its capture started.
    let started: Bool
  }

  /// What follows an ask waiting for the person here that waits no more.
  enum Settled: Equatable {
    /// They said yes and it still stands: it is answered now.
    case consider(SoundWanted)
    /// It ended, as by a no or a lock: the viewer is told so, if it is still the newest.
    case abandon(UInt32, SoundAnswer)
  }

  /// The session is ending.
  case end
  /// Nothing more is owed until there is news.
  case wait
  /// What is served stops; then its ask is answered so, when it is still the newest.
  case stop(answer: SoundAnswer?)
  /// What is served stops, if anything is, as the press it carried was over for good, as by Stop Sound, and only an
  /// ask the viewer made before it could hear so, as a change of network makes, came after; or the ask was stopped
  /// itself before it was taken up: that ask and every one up to it are over and passed over, and the viewer is told
  /// it stopped, which stops its press.
  case stopOver(passing: UInt32)
  /// The ask waiting for the person here waits no more: the grant is told nobody is asked when they never answered,
  /// then what follows, if the ask is still the newest.
  case unask(askedNoMore: Bool, then: Settled?)
  /// The newest ask is taken up and answered.
  case take(SoundWanted)
  /// The setup waiting starts its capture.
  case begin

  /// What is owed next.
  ///
  /// - Parameters:
  ///   - news: The news as it stands now.
  ///   - served: What the owner serves; nil while nothing.
  ///   - asking: The ask waiting for the person here to answer; nil while none.
  ///   - taken: The newest ask taken up; 0 before the first.
  /// - Returns: What to do.
  static func next(_ news: SoundGuard.News, served: Served?, asking: UInt32?, taken: UInt32) -> SoundDuty {
    guard !news.ended else {
      return .end
    }
    if let served, !news.admits(served.request) || news.failed?.epoch == served.epoch {
      // A newer ask replaced it, and is answered itself, unless it only asked again for what was over; otherwise the
      // viewer hears why it stopped.
      guard let wanted = news.wanted, wanted.request == served.request else {
        if let wanted = news.wanted, news.isOver(served.request), news.carriesOn(wanted) {
          return .stopOver(passing: wanted.request)
        }
        return .stop(answer: nil)
      }
      let failed = news.failed.flatMap { $0.epoch == served.epoch ? $0.answer : nil }
      return .stop(answer: failed ?? .stopped)
    }
    if let asking, news.wanted?.request != asking || news.leave != nil || !news.stands(asking) {
      // Answered yes by the person here, it goes on; no, it is denied; ended meanwhile, as by a lock, it stops;
      // replaced, the newer ask is answered itself.
      var then: Settled?
      if let wanted = news.wanted, wanted.request == asking {
        then = news.stands(asking) ? .consider(wanted) : .abandon(asking, news.leave == false ? .denied : .stopped)
      }
      return .unask(askedNoMore: news.leave == nil, then: then)
    }
    if news.owesStop {
      // Stop Sound the viewer wasn't told of yet, however the owner was busy as it came: told now, which ends its
      // press, before anything after it is taken up; a newer ask that only carries that press on is passed over too.
      let carried = news.wanted.flatMap { $0.request > news.stoppedAt && news.carriesOn($0) ? $0.request : nil }
      return .stopOver(passing: max(news.stoppedAt, carried ?? 0))
    }
    if let wanted = news.wanted, wanted.request > taken {
      // An ask over for good before it was taken up was never answered: a newer one that only carries its press on
      // is passed over too.
      if taken < news.overThrough, news.overThrough < wanted.request, news.carriesOn(wanted) {
        return .stopOver(passing: wanted.request)
      }
      // An ask for sound waits for the lock to be read.
      return wanted.profile == nil || news.locked != nil ? .take(wanted) : .wait
    }
    if let served, !served.started, let ready = news.ready, ready.request == served.request,
      ready.epoch == served.epoch
    {
      return .begin
    }
    return .wait
  }
}
