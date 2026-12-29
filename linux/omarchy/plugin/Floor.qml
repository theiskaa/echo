pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// The bar has Echo's widget once on each monitor, and each of them hears what Echo says. What is put over the
// screen for the person is put there once: by the widget on the monitor in use, or by the first where that
// monitor has no bar.
Singleton {
  id: floor

  property var widgets: []
  // The asking being shown, and the widget that shows it: the one chosen as it came, so the question stays where
  // it appeared however the person moves about.
  property int asking: 0
  property var holder: null

  function choose() {
    const monitor = Hyprland.focusedMonitor
    if (monitor) {
      for (const widget of widgets) {
        if (widget.screenName === monitor.name) return widget
      }
    }
    return widgets.length > 0 ? widgets[0] : null
  }

  function enter(widget) {
    widgets = widgets.concat([widget])
    if (!holder) holder = choose()
  }
  function leave(widget) {
    widgets = widgets.filter(function(other) { return other !== widget })
    if (holder === widget) holder = choose()
  }
  function claim(id) {
    if (id === asking) return
    asking = id
    holder = choose()
  }
  // A device came in, or its files were saved, at this moment: it is said by the widget on the monitor in use now,
  // unless a question is still up, which stays where it is.
  property double coming: 0
  function arrive(since, busy) {
    if (since === coming) return
    coming = since
    if (!busy || !holder) holder = choose()
  }
}
