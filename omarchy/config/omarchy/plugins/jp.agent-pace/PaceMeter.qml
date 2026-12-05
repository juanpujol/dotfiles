import QtQuick
import qs.Commons

// A usage meter with a pace tick: the fill is what's used, the tick is where
// an even burn would be now. Green tick = in reserve, red = in deficit.
Item {
  id: meter

  property real used: 0
  property real expected: -1 // < 0: no tick
  property real delta: 0
  property color fillColor: "white"
  property color trackColor: Qt.rgba(1, 1, 1, 0.15)
  property color reserveColor: "green"
  property color deficitColor: "red"
  property real thickness: Style.space(4)
  property real tickHeight: thickness * 2.5

  readonly property bool hasTick: expected >= 0
  readonly property color paceColor: delta > 0.005 ? deficitColor : reserveColor

  implicitHeight: Math.max(thickness, hasTick ? tickHeight : 0)

  function clamp(v) { return Math.min(1, Math.max(0, v)) }

  Rectangle {
    id: track
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    height: meter.thickness
    radius: height / 2
    color: meter.trackColor
  }

  // The stretch between the fill and the tick, in the pace colour, so the
  // gap (or the overshoot) reads at a glance.
  Rectangle {
    visible: meter.hasTick && Math.abs(meter.used - meter.expected) > 0.002
    readonly property real from: Math.min(meter.used, meter.expected)
    readonly property real to: Math.max(meter.used, meter.expected)
    readonly property real along: track.width * meter.clamp(from)
    x: LayoutMirroring.enabled ? track.width - along - width : along
    width: track.width * (meter.clamp(to) - meter.clamp(from))
    anchors.verticalCenter: track.verticalCenter
    height: track.height
    color: meter.paceColor
    opacity: 0.45
  }

  Rectangle {
    readonly property real along: track.width * meter.clamp(meter.used)
    x: LayoutMirroring.enabled ? track.width - along : 0
    width: along
    anchors.verticalCenter: track.verticalCenter
    height: track.height
    radius: track.radius
    color: meter.fillColor

    Behavior on width {
      NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic }
    }
  }

  Rectangle {
    visible: meter.hasTick
    width: Math.max(2, Math.round(meter.thickness * 0.5))
    height: meter.tickHeight
    radius: width / 2
    anchors.verticalCenter: track.verticalCenter
    readonly property real along: Math.min(track.width - width, Math.max(0, track.width * meter.clamp(meter.expected) - width / 2))
    x: LayoutMirroring.enabled ? track.width - width - along : along
    color: meter.paceColor
  }
}
