"""A window files are dragged out of, and dropped on. What becomes of them goes to the file named first, and it drags
what is named after it."""
import sys

import gi

gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, GLib, Gtk

says, files = open(sys.argv[1], "a", buffering=1), sys.argv[2:]
GLib.set_prgname("echo-drags")
window, box = Gtk.Window(), Gtk.EventBox()
window.add(box)
box.drag_source_set(Gdk.ModifierType.BUTTON1_MASK, [], Gdk.DragAction.COPY)
box.drag_source_add_uri_targets()
box.connect("drag-data-get", lambda _box, _drag, data, _kind, _time: data.set_uris([f"file://{file}" for file in files]))
box.connect("drag-end", lambda _box, drag: says.write(f"ended {drag.get_selected_action().value_nicks}\n"))
box.drag_dest_set(Gtk.DestDefaults.ALL, [], Gdk.DragAction.COPY)
box.drag_dest_add_uri_targets()
box.connect("drag-data-received", lambda _box, _drag, _x, _y, data, _kind, _time: says.write(f"took {data.get_uris()}\n"))
window.show_all()
Gtk.main()
