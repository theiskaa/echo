extension MacDevicesState {
  /// The rows under the Macs' heading: the Macs, then the notice. The first is one and the same to the list whatever it
  /// says, so the first Mac found takes the place of the row that looks for it, and nothing moves.
  var rows: [DeviceRow] {
    var rows = macs.map(row) + (notice.map { [row(for: $0)] } ?? [])
    if !rows.isEmpty {
      rows[0].id = "first"
    }
    return rows
  }

  private func row(_ device: MacDeviceState) -> DeviceRow {
    let mac = device.mac
    return DeviceRow(
      id: mac.id,
      symbol: mac.symbol,
      tile: device.end == .paired ? .done : .plain,
      title: mac.name,
      detail: mac.detail,
      dot: mac.dot,
      isDimmed: mac.isDimmed,
      pairs: device.end == .pair ? mac : nil,
      isPaired: device.end == .paired
    )
  }

  private func row(for notice: IntroductionLine) -> DeviceRow {
    DeviceRow(
      id: "notice",
      symbol: "wifi.exclamationmark",
      tile: macs.isEmpty && look?.isLooking == true ? .busy : .plain,
      title: notice.title,
      detail: notice.detail
    )
  }
}
