extension Here {
  /// Whether files that failed on their way from the device are held to go again, on their card's Send Again: on an
  /// iPhone or iPad, where finding them again takes a picker; on a Mac they are dragged again from where they are.
  var sendsAgain: Bool {
    switch self {
    case .iPhone, .iPad: true
    case .mac: false
    }
  }
}
