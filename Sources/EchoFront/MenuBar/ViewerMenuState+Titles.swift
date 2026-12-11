extension ViewerMenuState {
  /// The control item's title: Give Back Control while controlling, else Take Control.
  package var controlTitle: String {
    controlling ? MenuBarWords.giveBack : MenuBarWords.takeControl
  }

  /// The stats item's title: Hide Stats while they show, else Show Stats.
  package var statsTitle: String {
    showsStats ? MenuBarWords.hideStats : MenuBarWords.stats
  }
}
