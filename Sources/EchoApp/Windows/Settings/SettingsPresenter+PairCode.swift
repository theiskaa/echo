import EchoFront
import EchoLink
import EchoUI
import Foundation

/// The sheet that pairs an iPhone or iPad, and Sharing's row that opens it.
extension SettingsPresenter {
  /// Sharing's row.
  static let pairCodeRow = PairCodeRowState(
    symbol: "qrcode",
    title: SettingLabelWords.pairIPhoneOrIPad,
    detail: PairCodeWords.rowDetail,
    show: PairCodeWords.showCode
  )

  /// The device that scanned this Mac's code and waits for Allow, which the sheet asks about: a request with no code
  /// to compare. One with a code is the prompt's.
  ///
  /// - Parameter request: The Mac asking, if any.
  /// - Returns: The request, or nil when the sheet has none to ask about.
  static func scan(_ request: PairingRequest?) -> PairingRequest? {
    request?.code == nil ? request : nil
  }

  /// The sheet.
  ///
  /// - Parameters:
  ///   - session: What the sheet keeps while it is up; nil when it isn't.
  ///   - sharing: Whether this Mac is shared.
  ///   - request: The Mac asking now, if any.
  ///   - left: The time left to answer it.
  ///   - locale: How that time is written.
  /// - Returns: What the sheet draws, or nil when it isn't up.
  static func pairCode(
    _ session: PairCodeSession?,
    sharing: Bool,
    request: PairingRequest?,
    left: Duration,
    locale: Locale = .current
  ) -> PairCodeState? {
    guard let session else {
      return nil
    }
    var state = PairCodeState(
      title: SettingLabelWords.pairIPhoneOrIPad,
      tile: .empty,
      codeLabel: PairCodeWords.codeLabel,
      line: PairCodeWords.scan,
      note: nil,
      action: nil,
      cantScan: PairCodeWords.cantScan,
      done: PairCodeWords.done,
      request: nil
    )
    let again = RowAction(title: PairCodeWords.showAgain, event: .showPairCode)
    if let scan = scan(request) {
      let countdown = ApprovalPresenter.countdown(left: left, locale: locale)
      let name = ApprovalPresenter.shown(scan.name)
      state.request = PairAllowState(
        title: PairCodeWords.allow(name),
        message: PairCodeWords.scanned(name, device: scan.device),
        countdown: countdown.text,
        urgent: countdown.urgent,
        deny: ApprovalWords.deny,
        allow: ApprovalWords.allow
      )
    } else if !sharing {
      state.line = PairCodeWords.sharingOff
      state.action = RowAction(title: PairCodeWords.turnOn, event: .share(true))
    } else if let trouble = session.trouble {
      state.line =
        switch trouble {
        case .inPicture: PairCodeWords.inPicture
        case .nowhere: PairCodeWords.nowhere
        case .full: LinkError.overfull.description
        }
      state.action = again
    } else if session.stopped {
      state.line = PairCodeWords.stopped
      state.action = again
    } else if let code = session.code, session.leftOut {
      state.tile = .code(code)
      state.note = session.hasRoute ? nil : PairCodeWords.tailscaleOff
    } else {
      state.tile = .preparing
    }
    return state
  }

  /// Settings as drawn, with the time left to answer the device that scanned the code written again: each second
  /// while it waits only that changes, so nothing else is made again.
  ///
  /// - Parameters:
  ///   - state: Settings as drawn.
  ///   - left: The time left to answer.
  ///   - locale: How that time is written.
  /// - Returns: What Settings draws now.
  static func counted(_ state: SettingsState, left: Duration, locale: Locale = .current) -> SettingsState {
    guard state.pairCode?.request != nil else {
      return state
    }
    let countdown = ApprovalPresenter.countdown(left: left, locale: locale)
    var counted = state
    counted.pairCode?.request?.countdown = countdown.text
    counted.pairCode?.request?.urgent = countdown.urgent
    return counted
  }
}
