import EchoFront
import EchoUI

/// Full screen: the way in and out, what the sides bring, and when they go again.
extension MobileController {
  /// Full screen as it stands, which the window is drawn from.
  var fullScreenFacts: FullScreenFacts {
    FullScreenFacts(screen: fullScreen, choice: preferences.fullScreen)
  }

  /// Goes into full screen, or leaves it, while a visit's picture is in sight.
  func toggleFullScreen() {
    if fullScreen.isOn {
      fullScreen.leave()
    } else if stage != nil, onStage != nil {
      uncover()
      fullScreen.enter(teaches: !preferences.fullScreen.taught)
    }
  }

  /// Does what the person did with what full screen brings, or chose in Settings › Full Screen.
  ///
  /// - Parameter event: What they did.
  func answer(_ event: FullScreenEvent) {
    switch event {
    case .understood:
      fullScreen.understood()
      // Read while only watching it said how to take control, and the rest is still to say.
      preferences.fullScreen.taught = rowShows
    case .stays(let stays):
      fullScreen.stands(stays)
    case .rested:
      fullScreen.clear()
    case .brings(let side, let place):
      preferences.fullScreen.set(FullScreenBrings.allCases[place], at: side)
    case .goes(let place):
      preferences.fullScreen.goes = FullScreenGoes.allCases[place]
    case .moves(let place):
      preferences.fullScreen.moves = FullScreenMoves.allCases[place]
    case .opensFull(let opens):
      preferences.fullScreen.opensFull = opens
    case .teachAgain:
      preferences.fullScreen.taught = false
      closeSettings()
      if fullScreen.isOn {
        fullScreen.enter(teaches: true)
      }
    }
  }

  /// A finger slid a side in to its place or back out; one that brings no card of its own does what it is for as it
  /// comes in.
  ///
  /// - Parameters:
  ///   - side: Which side.
  ///   - isOut: Whether it stands now.
  func slid(_ side: StageStand.Side, isOut: Bool) {
    switch swipes[side] {
    case nil: break
    case .slides: fullScreen.slid(side, isOut: isOut)
    case .acts where !isOut: break
    case .acts:
      switch preferences.fullScreen[side] {
      case .keyboard: send(.toggleKeyboard)
      case .talk: stage?.keys(.activate(.talk))
      case .tools, .keys, .nothing: break
      }
    }
  }

  /// A finger touched the Mac: what the sides brought goes, where the person has it so and nothing of the keys is
  /// under way. The touch is the Mac's all the same.
  func touchedMac() {
    guard !fullScreen.out.isEmpty, preferences.fullScreen.goes == .touch,
      keyRow(covered: false)?.isAtRest != false
    else {
      return
    }
    fullScreen.clear()
  }

  /// Follows what the sides take and how the picture moves, for the stage, and each visit's opening, as a Mac opens in
  /// full screen where the person has it so, and full screen ends with its visit.
  ///
  /// - Returns: What is followed, which stops as the controller goes.
  func followFullScreen() -> [Following] {
    let sides = follow { [weak self] in
      self?.swipes ?? FullScreenSwipes()
    } apply: { [weak self] in
      self?.stage?.pane.swipes = $0
    }
    let moves = follow { [weak self] in
      self?.preferences.fullScreen.moves == .pointer
    } apply: { [weak self] in
      self?.stage?.pane.standsAtPointer = $0
    }
    let opening = follow { [weak self] in
      self?.visit?.shown.flatMap { $0.ended ? nil : $0.opening }
    } apply: { [weak self] in
      self?.opened($0)
    }
    return [sides, moves, opening]
  }

  private func opened(_ opening: Int?) {
    guard opening != fullScreenOpening else {
      return
    }
    fullScreenOpening = opening
    fullScreen.leave()
    if opening != nil, preferences.fullScreen.opensFull {
      fullScreen.enter(teaches: !preferences.fullScreen.taught)
    }
  }

  // What a finger slid in from each side does now.
  private var swipes: FullScreenSwipes {
    FullScreenPresenter.swipes(fullScreenFacts, controls: rowShows, talks: talks)
  }
}
