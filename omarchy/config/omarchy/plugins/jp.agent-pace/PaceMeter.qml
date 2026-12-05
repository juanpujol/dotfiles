import QtQuick
import qs.Commons
import qs.Commons as Commons

// Omarchy's Agents meter (same track, fill, thickness and tick), plus one
// tick where an even burn would be now. The tick takes the theme's accent
// while usage is behind that pace (in reserve) and its urgent colour while
// ahead (in deficit). Nothing here picks a colour of its own.
Item {
  id: meter

  property real used: 0
  property real expected: -1 // < 0: no pace tick
  property real delta: 0
  property color foreground: Commons.Color.foreground
  property color urgent: Commons.Color.urgent
  property color accent: Commons.Color.accent
  property real thickness: Math.max(Style.space(4), Math.round(Style.spacing.controlHeight * 0.14))

  readonly property bool hasTick: expected >= 0
  readonly property bool alarming: used >= 0.9
  readonly property color paceColor: delta > 0.005 ? urgent : accent

  implicitHeight: thickness

  function clamp(v) { return Math.min(1, Math.max(0, v)) }

  Rectangle {
    id: track
    anchors.fill: parent
    radius: height / 2
    color: Style.selectedFillFor(meter.foreground, meter.accent)
  }

  Rectangle {
    anchors.left: track.left
    anchors.verticalCenter: track.verticalCenter
    height: track.height
    radius: track.radius
    width: track.width * meter.clamp(meter.used)
    color: meter.alarming ? meter.urgent : meter.foreground

    Behavior on width {
      NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic }
    }
  }

  Rectangle {
    visible: meter.hasTick
    width: Math.max(2, Math.round(meter.thickness * 0.5))
    height: meter.thickness * 2.5
    radius: width / 2
    anchors.verticalCenter: track.verticalCenter
    // Explicit x doesn't mirror, so measure from the end the fill grows from.
    readonly property real along: Math.min(track.width - width, Math.max(0, track.width * meter.clamp(meter.expected) - width / 2))
    x: LayoutMirroring.enabled ? track.width - width - along : along
    color: meter.paceColor
  }
}
