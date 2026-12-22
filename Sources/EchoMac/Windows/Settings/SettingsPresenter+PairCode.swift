import EchoFront
import EchoLink
import EchoUI
import Foundation

/// The sheet that pairs an iPhone or iPad, and Sharing's row that opens it.
extension SettingsPresenter {
  /// Sharing's row.
  ///
  /// - Parameter isEnabled: Whether a code can be asked for now: not while an update hands sharing over, nor without
  ///   this Mac's key.
  /// - Returns: The row.
  static func pairCodeRow(isEnabled: Bool) -> PairCodeRowState {
    PairCodeRowState(
      symbol: "qrcode",
      title: SettingLabelWords.pairIPhoneOrIPad,
      detail: PairCodeWords.rowDetail,
      show: PairCodeWords.showCode,
      isEnabled: isEnabled
    )
  }

  /// The sheet.
  ///
  /// - Parameters:
  ///   - session: What the sheet keeps while it is up; nil when it isn't.
  ///   - sharing: Whether this Mac is shared.
  ///   - problem: What went wrong with sharing, if anything.
  ///   - reopening: What Echo says while it is about to open again; nil while it isn't.
  ///   - request: The Mac asking now, if any.
  ///   - choice: The choices it is answered with, of which the sheet asks Sound, and Unlock where it is offered.
  ///   - left: The time left to answer it.
  ///   - locale: How that time is written.
  /// - Returns: What the sheet draws, or nil when it isn't up.
  static func pairCode(
    _ session: PairCodeSession?,
    sharing: Bool,
    problem: Problem?,
    reopening: String? = nil,
    request: PairingRequest?,
    choice: PromptChoice = PromptChoice(),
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
      cantScanTitle: PairCodeWords.cantScanTitle,
      cantScan: PairCodeWords.cantScan,
      close: PairCodeWords.close,
      request: nil
    )
    if let scan = AllowRule.scanned(request) {
      let countdown = ApprovalPresenter.countdown(left: left, locale: locale)
      let name = ApprovalPresenter.shown(scan.name)
      state.request = PairAllowState(
        symbol: MacIcon.shown(scan.device, named: scan.name).symbol,
        title: PairCodeWords.allow(name),
        message: PairCodeWords.scanned(name, device: scan.device),
        countdown: countdown.text,
        urgent: countdown.urgent,
        hear: ApprovalPresenter.hear(choice),
        unlock: choice.offersUnlock ? ApprovalPresenter.unlock(choice) : nil,
        choicesNote: PairCodeWords.changeLater,
        deny: ApprovalWords.deny,
        allow: ApprovalWords.allow
      )
    } else if let reopening {
      state.tile = .preparing
      state.line = reopening
    } else if let missing = withoutCode(session, sharing: sharing, problem: problem) {
      state.line = missing.text
      state.action = missing.action
    } else if let code = session.code, session.leftOut {
      state.tile = .code(code)
      state.note = session.hasRoute ? nil : PairCodeWords.tailscaleOff
    } else {
      state.tile = .preparing
      state.line = PairCodeWords.preparing
    }
    return state
  }

  // Why no code shows, with the one step that brings one back; nil while one shows or is on its way. Of what went
  // wrong, only what keeps this Mac from sharing is said here.
  private static func withoutCode(_ session: PairCodeSession, sharing: Bool, problem: Problem?) -> WarningRowState? {
    guard sharing else {
      return switch problem {
      case .link(.cantListen), .link(.overfull):
        shareProblem(problem)
      default:
        WarningRowState(
          text: PairCodeWords.sharingOff,
          action: RowAction(title: PairCodeWords.turnOn, event: .share(true))
        )
      }
    }
    let again = RowAction(title: SettingsWords.tryAgain, event: .showPairCode)
    return switch session.trouble {
    case .inPicture: WarningRowState(text: PairCodeWords.inPicture, action: again)
    case .nowhere: WarningRowState(text: PairCodeWords.nowhere, action: again)
    case .full: shareProblem(.link(.overfull))
    case nil where session.stopped:
      WarningRowState(
        text: PairCodeWords.stopped,
        action: RowAction(title: PairCodeWords.showNew, event: .showPairCode)
      )
    case nil: nil
    }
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
