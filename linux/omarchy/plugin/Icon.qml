import QtQuick
import QtQuick.Shapes

// Echo's glyphs, drawn here: its Mac app takes them from the system's symbols, which an Omarchy doesn't have. Each
// is lines of one weight, with a part filled where the symbol has one, and a screen filled faintly.
Item {
  id: root

  property string name: ""
  // The glyph's width; its height follows from its shape.
  property real size: 15
  property color color: Look.label
  // How thick its lines are.
  property real weight: 1.3
  // How much of the colour a screen is filled with.
  property real soft: 0.3

  readonly property var glyphs: ({
    "laptop": {
      w: 150, h: 82,
      stroke: "M 18 76 V 13 Q 18 2 29 2 H 121 Q 132 2 132 13 V 76",
      softly: "M 18 76 V 13 Q 18 2 29 2 H 121 Q 132 2 132 13 V 76 Z",
      fill: "M 4 74 H 146 A 4 4 0 0 1 146 82 H 4 A 4 4 0 0 1 4 74 Z"
    },
    "desktop": {
      w: 75, h: 63,
      stroke: "M 5.5 1.5 H 69.5 Q 73.5 1.5 73.5 5.5 V 46.5 Q 73.5 50.5 69.5 50.5 H 5.5 Q 1.5 50.5 1.5 46.5 V 5.5 Q 1.5 1.5 5.5 1.5 Z",
      softly: "M 1.5 1.5 H 73.5 V 40 H 1.5 Z",
      fill: "M 1.5 40 H 73.5 V 46.5 Q 73.5 50.5 69.5 50.5 H 5.5 Q 1.5 50.5 1.5 46.5 Z M 28.5 50 H 46.5 L 47.5 60 H 27.5 Z "
        + "M 27 59.5 H 48 A 1.75 1.75 0 0 1 48 63 H 27 A 1.75 1.75 0 0 1 27 59.5 Z"
    },
    "box": {
      w: 62, h: 31,
      stroke: "M 7 1 H 55 Q 61 1 61 7 V 24 Q 61 30 55 30 H 7 Q 1 30 1 24 V 7 Q 1 1 7 1 Z M 9 17.5 V 23.5 M 14 17.5 V 23.5 M 20 20.5 H 31",
      softly: "",
      fill: "M 49.3 20.5 A 2.2 2.2 0 1 1 53.7 20.5 A 2.2 2.2 0 1 1 49.3 20.5 Z"
    },
    "phone": {
      w: 18, h: 29,
      stroke: "M 5 1 H 13 Q 17 1 17 5 V 24 Q 17 28 13 28 H 5 Q 1 28 1 24 V 5 Q 1 1 5 1 Z M 7.5 4.6 H 10.5 M 7 24.6 H 11",
      softly: "M 5 1 H 13 Q 17 1 17 5 V 24 Q 17 28 13 28 H 5 Q 1 28 1 24 V 5 Q 1 1 5 1 Z",
      fill: ""
    },
    "tablet": {
      w: 24, h: 31,
      stroke: "M 5 1 H 19 Q 23 1 23 5 V 26 Q 23 30 19 30 H 5 Q 1 30 1 26 V 5 Q 1 1 5 1 Z M 9.5 26.6 H 14.5",
      softly: "M 5 1 H 19 Q 23 1 23 5 V 26 Q 23 30 19 30 H 5 Q 1 30 1 26 V 5 Q 1 1 5 1 Z",
      fill: ""
    },
    "sidebar": {
      w: 17, h: 13,
      stroke: "M 3.75 0.75 H 13.25 Q 16.25 0.75 16.25 3.75 V 9.25 Q 16.25 12.25 13.25 12.25 H 3.75 Q 0.75 12.25 0.75 9.25 V 3.75 Q 0.75 0.75 3.75 0.75 Z "
        + "M 6.1 0.75 V 12.25 M 2.5 3.7 H 4.2 M 2.5 5.5 H 4.2 M 2.5 7.3 H 4.2",
      softly: "", fill: ""
    },
    "gear": {
      w: 16, h: 16,
      stroke: "M 6.6 2.94 L 6.84 1.1 A 7 7 0 0 1 9.16 1.1 L 9.4 2.94 A 5.25 5.25 0 0 1 10.59 3.43 L 12.06 2.3 A 7 7 0 0 1 13.7 3.94 "
        + "L 12.57 5.41 A 5.25 5.25 0 0 1 13.06 6.6 L 14.9 6.84 A 7 7 0 0 1 14.9 9.16 L 13.06 9.4 A 5.25 5.25 0 0 1 12.57 10.59 "
        + "L 13.7 12.06 A 7 7 0 0 1 12.06 13.7 L 10.59 12.57 A 5.25 5.25 0 0 1 9.4 13.06 L 9.16 14.9 A 7 7 0 0 1 6.84 14.9 "
        + "L 6.6 13.06 A 5.25 5.25 0 0 1 5.41 12.57 L 3.94 13.7 A 7 7 0 0 1 2.3 12.06 L 3.43 10.59 A 5.25 5.25 0 0 1 2.94 9.4 "
        + "L 1.1 9.16 A 7 7 0 0 1 1.1 6.84 L 2.94 6.6 A 5.25 5.25 0 0 1 3.43 5.41 L 2.3 3.94 A 7 7 0 0 1 3.94 2.3 L 5.41 3.43 "
        + "A 5.25 5.25 0 0 1 6.6 2.94 Z M 5.65 8 A 2.35 2.35 0 1 1 10.35 8 A 2.35 2.35 0 1 1 5.65 8 Z",
      softly: "", fill: ""
    },
    "pencil": {
      w: 12, h: 12,
      stroke: "", softly: "",
      fill: "M 2 10 L 4.015 9.47 L 8.541 4.944 L 7.056 3.459 L 2.53 7.985 Z M 7.551 2.964 L 9.036 4.449 L 10.026 3.459 L 8.541 1.974 Z"
    },
    "check": { w: 12, h: 12, stroke: "M 2.2 6.6 L 4.9 9.6 L 9.8 2.6", softly: "", fill: "" },
    "cross": { w: 12, h: 12, stroke: "M 2.8 2.8 L 9.2 9.2 M 9.2 2.8 L 2.8 9.2", softly: "", fill: "" },
    "minus": { w: 12, h: 12, stroke: "M 2.6 6 H 9.4", softly: "", fill: "" },
    "plus": { w: 12, h: 12, stroke: "M 2.4 6 H 9.6 M 6 2.4 V 9.6", softly: "", fill: "" },
    "mark": {
      w: 12, h: 12,
      stroke: "M 6 2.2 V 6.8", softly: "",
      fill: "M 5.05 9.6 A 0.95 0.95 0 1 1 6.95 9.6 A 0.95 0.95 0 1 1 5.05 9.6 Z"
    },
    "down": { w: 12, h: 12, stroke: "M 6 2 V 9.8 M 2.8 6.6 L 6 9.9 L 9.2 6.6", softly: "", fill: "" },
    "stop": {
      w: 12, h: 12,
      stroke: "", softly: "",
      fill: "M 3.4 1.6 H 8.6 Q 10.4 1.6 10.4 3.4 V 8.6 Q 10.4 10.4 8.6 10.4 H 3.4 Q 1.6 10.4 1.6 8.6 V 3.4 Q 1.6 1.6 3.4 1.6 Z"
    },
    "away": {
      w: 14, h: 12,
      stroke: "M 1.07 4.54 A 8.7 8.7 0 0 1 2.33 3.56 M 6.54 2.21 A 8.7 8.7 0 0 1 12.93 4.54 M 3.39 7.02 A 5.3 5.3 0 0 1 4.64 6.15", softly: "",
      fill: "M 7 11.2 L 5.19 8.89 A 2.7 2.7 0 0 1 8.81 8.89 Z M 2.13 1.03 L 11.53 11.63 L 12.27 10.97 L 2.87 0.37 Z"
    },
    "link": {
      w: 14, h: 14,
      stroke: "M 5.66 7.73 A 2.45 2.45 0 0 0 9.4 8.06 L 11.91 5.55 A 2.45 2.45 0 0 0 8.45 2.09 L 7.07 3.47 "
        + "M 8.34 6.27 A 2.45 2.45 0 0 0 4.6 5.94 L 2.09 8.45 A 2.45 2.45 0 0 0 5.55 11.91 L 6.93 10.53",
      softly: "", fill: ""
    },
    "again": {
      w: 14, h: 14,
      stroke: "M 11.4 5.1 A 5 5 0 1 1 7.6 2.75 M 6.5 0.7 L 8.7 2.75 L 6.5 4.8", softly: "", fill: ""
    },
    "return": {
      w: 13, h: 11,
      stroke: "M 6 1.3 H 10 Q 11.7 1.3 11.7 3 V 5.6 Q 11.7 7.3 10 7.3 H 1.9 M 4.5 4.6 L 1.7 7.3 L 4.5 10", softly: "", fill: ""
    },
    "lock": {
      w: 12, h: 13,
      stroke: "M 3.6 5.6 V 4 A 2.4 2.4 0 0 1 8.4 4 V 5.6", softly: "",
      fill: "M 3.2 5.6 H 8.8 Q 10.2 5.6 10.2 7 V 10.4 Q 10.2 11.8 8.8 11.8 H 3.2 Q 1.8 11.8 1.8 10.4 V 7 Q 1.8 5.6 3.2 5.6 Z"
    },
    "hand": {
      w: 12.8, h: 16.8,
      stroke: "M 1.3 3.7 V 9 M 3.65 1.7 V 9 M 6 1.2 V 9 M 8.35 2.2 V 9 M 9.7 12.3 L 11.6 7.9", softly: "",
      fill: "M 0.3 8 H 9.35 V 10.4 L 10.7 11.6 Q 9.6 16.6 4.9 16.6 Q 0.3 16.6 0.3 11.6 Z"
    },
    "people": {
      w: 16, h: 12,
      stroke: "", softly: "",
      fill: "M 3.5 3.3 A 2.4 2.4 0 1 1 8.3 3.3 A 2.4 2.4 0 1 1 3.5 3.3 Z M 1 11.4 Q 1 6.9 5.9 6.9 Q 10.8 6.9 10.8 11.4 Z "
        + "M 9.7 3.9 A 1.9 1.9 0 1 1 13.5 3.9 A 1.9 1.9 0 1 1 9.7 3.9 Z M 12 11.4 Q 12 8.5 10.3 7.4 Q 10.9 7.2 11.6 7.2 Q 15.2 7.2 15.2 11.4 Z"
    },
    "pairing": {
      w: 15, h: 15,
      stroke: "M 5.26 7.19 A 2.28 2.28 0 0 0 8.74 7.5 L 11.08 5.16 A 2.28 2.28 0 0 0 7.86 1.94 L 6.58 3.23 M 7.76 5.83 A 2.28 2.28 0 0 0 4.28 5.52 L 1.94 7.86 A 2.28 2.28 0 0 0 5.16 11.08 L 5.95 10.29",
      softly: "",
      fill: "M 7.8 11.1 A 3.3 3.3 0 1 1 14.4 11.1 A 3.3 3.3 0 1 1 7.8 11.1 Z M 10.65 9.2 H 11.55 V 10.65 H 13 V 11.55 H 11.55 V 13 H 10.65 V 11.55 H 9.2 V 10.65 H 10.65 Z"
    },
    "computers": {
      w: 20, h: 15,
      stroke: "M 7.6 10 H 2.6 Q 1 10 1 8.4 V 2.6 Q 1 1 2.6 1 H 12.4 Q 14 1 14 2.6 V 4.6 M 5.6 10 V 12.6 M 3.8 12.7 H 6.4 "
        + "M 9.6 12.4 V 7.7 Q 9.6 6.6 10.7 6.6 H 16.9 Q 18 6.6 18 7.7 V 12.4",
      softly: "M 2.6 1 H 12.4 Q 14 1 14 2.6 V 4.8 H 10 Q 7.8 4.8 7.8 7 V 10 H 2.6 Q 1 10 1 8.4 V 2.6 Q 1 1 2.6 1 Z "
        + "M 9.6 12.4 V 7.7 Q 9.6 6.6 10.7 6.6 H 16.9 Q 18 6.6 18 7.7 V 12.4 Z",
      fill: "M 8.3 12.6 H 19.3 A 0.7 0.7 0 0 1 19.3 14 H 8.3 A 0.7 0.7 0 0 1 8.3 12.6 Z"
    },
    "warning": {
      w: 14, h: 13,
      stroke: "", softly: "",
      fill: "M 5.7 1.55 Q 7 -0.55 8.3 1.55 L 13.55 10.3 Q 14.6 12.6 12.2 12.6 H 1.8 Q -0.6 12.6 0.45 10.3 Z"
    },
    // The gear as a tile has it: filled, with its middle open.
    "gearfill": {
      w: 16, h: 16,
      stroke: "", softly: "",
      fill: "M 6.6 2.94 L 6.84 1.1 A 7 7 0 0 1 9.16 1.1 L 9.4 2.94 A 5.25 5.25 0 0 1 10.59 3.43 L 12.06 2.3 A 7 7 0 0 1 13.7 3.94 "
        + "L 12.57 5.41 A 5.25 5.25 0 0 1 13.06 6.6 L 14.9 6.84 A 7 7 0 0 1 14.9 9.16 L 13.06 9.4 A 5.25 5.25 0 0 1 12.57 10.59 "
        + "L 13.7 12.06 A 7 7 0 0 1 12.06 13.7 L 10.59 12.57 A 5.25 5.25 0 0 1 9.4 13.06 L 9.16 14.9 A 7 7 0 0 1 6.84 14.9 "
        + "L 6.6 13.06 A 5.25 5.25 0 0 1 5.41 12.57 L 3.94 13.7 A 7 7 0 0 1 2.3 12.06 L 3.43 10.59 A 5.25 5.25 0 0 1 2.94 9.4 "
        + "L 1.1 9.16 A 7 7 0 0 1 1.1 6.84 L 2.94 6.6 A 5.25 5.25 0 0 1 3.43 5.41 L 2.3 3.94 A 7 7 0 0 1 3.94 2.3 L 5.41 3.43 "
        + "A 5.25 5.25 0 0 1 6.6 2.94 Z M 5.5 8 A 2.5 2.5 0 1 0 10.5 8 A 2.5 2.5 0 1 0 5.5 8 Z"
    },
    "back": { w: 8, h: 14, stroke: "M 6.4 1.4 L 1.5 7 L 6.4 12.6", softly: "", fill: "" },
    "forward": { w: 8, h: 14, stroke: "M 1.6 1.4 L 6.5 7 L 1.6 12.6", softly: "", fill: "" },
    "more": {
      w: 14, h: 4,
      stroke: "", softly: "",
      fill: "M 0.6 2 A 1.4 1.4 0 1 1 3.4 2 A 1.4 1.4 0 1 1 0.6 2 Z M 5.6 2 A 1.4 1.4 0 1 1 8.4 2 A 1.4 1.4 0 1 1 5.6 2 Z "
        + "M 10.6 2 A 1.4 1.4 0 1 1 13.4 2 A 1.4 1.4 0 1 1 10.6 2 Z"
    },
    "pointer": {
      w: 10, h: 15,
      stroke: "", softly: "",
      fill: "M 1 0.9 V 12.3 L 3.75 9.7 L 5.85 14.4 L 7.75 13.55 L 5.7 8.95 H 9.4 Z"
    },
    "sound": {
      w: 15, h: 13,
      stroke: "M 9.86 4.24 A 3.2 3.2 0 0 1 9.86 8.76 M 11.7 2.4 A 5.8 5.8 0 0 1 11.7 10.6", softly: "",
      fill: "M 1.3 4.5 H 3.5 L 6.6 1.9 Q 7.5 1.2 7.5 2.3 V 10.7 Q 7.5 11.8 6.6 11.1 L 3.5 8.5 H 1.3 Q 0.5 8.5 0.5 7.7 V 5.3 Q 0.5 4.5 1.3 4.5 Z"
    },
    "mute": {
      w: 15, h: 13,
      stroke: "M 1.4 0.9 L 13.4 12.1", softly: "",
      fill: "M 4.1 4.5 L 4.96 4.5 L 10.7 9.85 L 10.7 11 L 10.4 11.4 L 10 11.25 L 6.7 8.5 L 4.1 8.5 L 3.7 8.1 L 3.7 4.9 Z M 7.49 3.84 L 10 1.75 L 10.4 1.6 L 10.7 2 L 10.7 6.84 Z"
    },
    "unlock": {
      w: 14, h: 13,
      stroke: "M 7.8 5.6 V 3.7 A 2.3 2.3 0 0 1 12.4 3.7 V 4.9", softly: "",
      fill: "M 2.4 5.6 H 8 Q 9.4 5.6 9.4 7 V 10.4 Q 9.4 11.8 8 11.8 H 2.4 Q 1 11.8 1 10.4 V 7 Q 1 5.6 2.4 5.6 Z"
    },
    "": { w: 1, h: 1, stroke: "", softly: "", fill: "" }
  })
  readonly property var glyph: glyphs[name] || glyphs[""]
  readonly property real unit: size / glyph.w

  implicitWidth: size
  implicitHeight: size * glyph.h / glyph.w
  width: implicitWidth
  height: implicitHeight

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      scale: Qt.size(root.unit, root.unit)
      fillColor: Qt.rgba(root.color.r, root.color.g, root.color.b, root.color.a * root.soft)
      strokeColor: "transparent"
      strokeWidth: -1
      PathSvg { path: root.glyph.softly }
    }
    ShapePath {
      scale: Qt.size(root.unit, root.unit)
      fillColor: root.color
      strokeColor: "transparent"
      strokeWidth: -1
      PathSvg { path: root.glyph.fill }
    }
    ShapePath {
      scale: Qt.size(root.unit, root.unit)
      fillColor: "transparent"
      strokeColor: root.glyph.stroke === "" ? "transparent" : root.color
      strokeWidth: root.weight
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: root.glyph.stroke }
    }
  }
}
