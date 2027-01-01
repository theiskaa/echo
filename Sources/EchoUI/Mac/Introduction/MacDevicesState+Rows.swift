extension MacDevicesState {
  /// The rows under the Macs' heading, each by an identity of its own: the Macs, then the notice.
  var rows: [DeviceRow] {
    macs.map(row) + [notice.map(row)].compactMap(\.self)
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
      isMain: device.isMain,
      isPaired: device.end == .paired
    )
  }

  private func row(_ notice: Notice) -> DeviceRow {
    DeviceRow(
      id: notice.isLooking ? LookingPlace.id : "notice",
      symbol: notice.symbol,
      tile: notice.isLooking ? .busy : .plain,
      title: notice.line.title,
      detail: notice.line.detail
    )
  }
}
