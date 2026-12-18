extension SharingPageState {
  /// This Mac as the row heading the page draws it: its icon, its name, what its name is for, and Edit….
  var summary: DeviceSummary {
    DeviceSummary(name: name, symbol: symbol, status: nameDetail, isLive: nil, edit: edit)
  }
}
