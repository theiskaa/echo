#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// The mark in each of its three drawings: the leaf of Low Power Mode, and the thermometer of a warm and a hot
    /// device.
    static var savingMarks: [PreviewSample<SavingMarkState>] {
      let device = SampleDevice.current.name
      return [
        PreviewSample(name: "leaf", state: savingMark("leaf.fill", .chosen, "Low Power Mode is on")),
        PreviewSample(name: "warm", state: savingMark("thermometer.medium", .heat, "This \(device) is warm")),
        PreviewSample(name: "hot", state: savingMark("thermometer.high", .heat, "This \(device) is hot")),
      ]
    }

    static func savingMark(_ symbol: String, _ tone: SavingMarkState.Tone, _ reason: String) -> SavingMarkState {
      SavingMarkState(
        symbol: symbol,
        tone: tone,
        label: "Saving energy",
        value: reason,
        hint: "Shows what Echo saves, and turns it off."
      )
    }

    static let savingCapLine = "Studio's picture shows up to 30 frames a second."
    static var savingScreenLine: String {
      "This \(SampleDevice.current.name)'s screen may sleep sooner while Studio's screen is still."
    }
    static var savingHeatFootnote: String {
      "A warm \(SampleDevice.current.name) slows the picture even with Save Energy off, to protect it."
    }
    static var savingHotNote: String {
      "This \(SampleDevice.current.name) is hot. Studio's picture is slower until it cools."
    }
    static var savingWarmNote: String {
      "This \(SampleDevice.current.name) is warm. Studio's picture is slower until it cools."
    }

    /// The card as the mark `mark` opens it, with `lines` for its steps.
    static func savingCard(_ mark: SavingMarkState, lines: [String], isOn: Bool = true) -> SavingCardState {
      SavingCardState(
        symbol: mark.symbol,
        tone: mark.tone,
        title: mark.value,
        lines: lines,
        saveEnergy: SwitchRowState(title: "Save Energy", detail: nil, isOn: isOn),
        footnote: mark.tone == .heat ? savingHeatFootnote : "Also in Settings, under Picture.",
        close: "Close"
      )
    }

    static var savingLowPower: SavingCardState {
      savingCard(savingMarks[0].state, lines: [savingCapLine, savingScreenLine])
    }
    static let savingLowData = savingCard(
      savingMark("leaf.fill", .chosen, "Low Data Mode is on"),
      lines: [savingCapLine]
    )
    static var savingWarm: SavingCardState {
      savingCard(savingMarks[1].state, lines: [savingCapLine])
    }
    static var savingHot: SavingCardState {
      savingCard(savingMarks[2].state, lines: ["Studio's picture shows up to 15 frames a second.", savingScreenLine])
    }
    /// A warm device whose person turned Save Energy off: the picture is slower all the same.
    static var savingWarmOff: SavingCardState {
      savingCard(savingMarks[1].state, lines: [savingCapLine], isOn: false)
    }

    /// The card for each reason, and for a warm device with Save Energy off.
    static var savingCards: [PreviewSample<SavingCardState>] {
      [
        PreviewSample(name: "low-power", state: savingLowPower),
        PreviewSample(name: "low-data", state: savingLowData),
        PreviewSample(name: "warm", state: savingWarm),
        PreviewSample(name: "hot", state: savingHot),
        PreviewSample(name: "warm-off", state: savingWarmOff),
      ]
    }

    /// The card a mark opens where a sample has none of its own: the one that names the mark's reason.
    static func savingCard(for mark: SavingMarkState?) -> SavingCardState {
      savingCards.first { $0.state.title == mark?.value }?
        .state ?? savingLowPower
    }

    /// Studio's picture while the device saves: `mark` beside the bar's state, `note` at the picture's foot, and the
    /// mark's card open when `card` is given.
    static func mobileSaving(
      _ mark: SavingMarkState,
      note: String? = nil,
      card: SavingCardState? = nil
    ) -> MobileMainState {
      var chrome = mobileWatched
      chrome.note = note
      var state = mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome))
      state.bar?.saving = mark
      state.savingCard = card
      return state
    }

    /// Studio's picture with the stats over it, their last lines saying why the device saves and how much data the
    /// visit has used.
    static var mobileSavingStats: MobileMainState {
      var chrome = mobileWatched
      chrome.showsStats = true
      chrome.statsLines =
        controlling.statsLines + [
          StatsLine(label: "Saving", value: "Low Power Mode is on"), StatsLine(label: "This visit", value: "38 MB"),
        ]
      var state = mobileShowing(MobilePictureState(shape: displayShape, chrome: chrome))
      state.bar?.saving = savingMarks[0].state
      return state
    }

    /// Settings' Picture with Save Energy turned off.
    static var mobileSettingsSaveEnergyOff: MobileSettingsState {
      var settings = mobileSettings(at: [.section(.picture)])
      settings.picture.saveEnergy?.isOn = false
      settings.picture.saveEnergy?.detail = "Off"
      settings.sections[1][0].value = "Off"
      return settings
    }
  }
#endif
