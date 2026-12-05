import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Pace.js" as Pace

// CodexBar-style pace, drawn the way Omarchy's Agents panel draws its limits:
// a meter per agent with a tick where an even burn would be now (accent = in
// reserve, urgent = in deficit), and a popup laid out like the Agents panel.
// Reads the records the Agents plugin already keeps; it never signs in or
// asks a provider anything itself.
BarWidget {
  id: root
  moduleName: "jp.agent-pace"

  readonly property var providers: {
    var list = root.setting("providers", ["claude", "codex"])
    return Array.isArray(list) ? list.filter(function(id) { return /^[a-z0-9_-]{1,32}$/.test(String(id)) }) : []
  }
  readonly property string usageDir: Quickshell.env("HOME") + "/.local/state/omarchy/agents/usage/"
  readonly property string omarchyAssets: (Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy") + "/shell/plugins/agents/assets/"

  property var records: ({})
  property real now: Date.now()
  property bool popupOpen: false
  function close() { popupOpen = false }

  // The Agents panel's own colour roles, nothing else.
  readonly property color barForeground: root.bar ? root.bar.barForeground : Commons.Color.foreground
  readonly property color foreground: root.bar ? root.bar.foreground : Commons.Color.foreground
  readonly property color urgent: root.bar ? root.bar.urgent : Commons.Color.urgent
  readonly property color dim: Qt.darker(foreground, 1.55)
  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family
  readonly property real labelColumnRatio: 0.34

  readonly property var rows: {
    var out = []
    for (var i = 0; i < root.providers.length; i++) {
      var id = root.providers[i]
      var rec = root.records[id]
      if (!rec || !Array.isArray(rec.limits) || rec.limits.length === 0) continue
      var limits = rec.limits.slice(0, 8).map(function(limit) {
        return { label: String(limit.label || limit.title || "").slice(0, 60), pace: Pace.pace(limit, root.now) }
      })
      var primary = Pace.primaryLimit(rec.limits)
      out.push({
        id: id,
        name: String(rec.name || id).slice(0, 40),
        plan: String(rec.tierLabel || "").slice(0, 40),
        stale: rec.limitsStale === true,
        fetchedAt: Number(rec.limitsFetchedAt) || 0,
        limits: limits,
        primary: primary ? { label: String(primary.label || ""), pace: Pace.pace(primary, root.now) } : null
      })
    }
    return out
  }

  function store(id, record) {
    var next = Object.assign({}, root.records)
    next[id] = record
    root.records = next
  }

  // Omarchy's convention: <id>.svg, and <id>-light.svg (a dark mark) on a
  // light surface.
  function logo(id, surface) {
    var light = Util.luminance(surface) >= 0.5
    if (id === "claude") return Qt.resolvedUrl("assets/claude.svg")
    if (id === "codex") return Qt.resolvedUrl(light ? "assets/codex-light.svg" : "assets/codex.svg")
    return "file://" + root.omarchyAssets + id + ".svg"
  }

  function percent(value) {
    return Commons.I18n.formatNumber(Math.round(value * 100))
  }

  function duration(ms) {
    var minutes = Math.max(1, Math.floor(ms / 60000))
    var hours = Math.floor(minutes / 60)
    var days = Math.floor(hours / 24)
    if (days > 0) return strings.t("daysHours").arg(Commons.I18n.formatNumber(days)).arg(Commons.I18n.formatNumber(hours % 24))
    if (hours > 0) return strings.t("hoursMinutes").arg(Commons.I18n.formatNumber(hours)).arg(Commons.I18n.formatNumber(minutes % 60))
    return strings.t("minutes").arg(Commons.I18n.formatNumber(minutes))
  }

  function paceText(p) {
    if (!p.available) return ""
    var d = Pace.deltaPercent(p)
    var state = d > 0 ? strings.t("deficit").arg(Commons.I18n.formatNumber(d))
              : d < 0 ? strings.t("reserve").arg(Commons.I18n.formatNumber(-d))
              : strings.t("onPace")
    var outlook = p.lasts ? strings.t("lasts") : strings.t("runsOut").arg(root.duration(p.runsOutMs))
    return state + " · " + outlook
  }

  // The bar tooltip may render rich text; record fields are data, not markup.
  function escapeMarkup(text) {
    return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
  }

  function tooltip() {
    return root.rows.map(function(row) {
      if (!row.primary) return row.name
      var p = row.primary.pace
      var line = strings.t("barLine").arg(row.name).arg(Pace.shortLabel(row.primary.label)).arg(root.percent(1 - p.used))
      var pace = root.paceText(p)
      return pace ? line + " · " + pace : line
    }).map(root.escapeMarkup).join("\n")
  }

  visible: rows.length > 0
  implicitWidth: visible ? (root.vertical ? root.barSize : cells.implicitWidth + 2 * Style.spaceReal(8.5)) : 0
  implicitHeight: root.vertical ? cells.implicitHeight + 2 * Style.spaceReal(6) : barSize

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // The time-left column is as wide as "00h 00m", as in the Agents panel.
  TextMetrics {
    id: valueMetrics
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
    text: "00h 00m"
  }

  Repeater {
    id: recordFiles
    model: root.providers
    delegate: UsageRecord {
      required property string modelData
      agentId: modelData
      path: root.usageDir + modelData + ".json"
      onRecordChanged: root.store(agentId, record)
    }
  }

  // Pace moves with the clock, so redraw every minute; reread the records
  // every five in case a file watch was lost to an atomic replace.
  Timer {
    interval: 60 * 1000
    running: true
    repeat: true
    property int ticks: 0
    onTriggered: {
      root.now = Date.now()
      if (++ticks % 5 !== 0) return
      for (var i = 0; i < recordFiles.count; i++) {
        var file = recordFiles.itemAt(i)
        if (file) file.reload()
      }
    }
  }

  Grid {
    id: cells
    anchors.centerIn: parent
    columns: root.vertical ? 1 : Math.max(1, root.rows.length)
    columnSpacing: Style.space(12)
    rowSpacing: Style.space(10)

    Repeater {
      model: root.rows

      Grid {
        required property var modelData
        columns: root.vertical ? 1 : 2
        columnSpacing: Style.space(6)
        rowSpacing: Style.space(4)
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        Image {
          source: root.logo(modelData.id, Commons.Color.bar.background)
          sourceSize.width: Style.font.body * 2
          sourceSize.height: Style.font.body * 2
          width: Style.font.body
          height: Style.font.body
          fillMode: Image.PreserveAspectFit
          smooth: true
          mipmap: true
        }

        PaceMeter {
          width: root.vertical ? Math.round(root.barSize * 0.6) : Style.space(36)
          used: modelData.primary ? modelData.primary.pace.used : 0
          expected: modelData.primary && modelData.primary.pace.available ? modelData.primary.pace.expected : -1
          delta: modelData.primary ? modelData.primary.pace.delta : 0
          foreground: root.barForeground
          urgent: root.urgent
          opacity: modelData.stale ? 0.45 : 1
        }
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton
    onClicked: {
      if (root.bar) root.bar.hideTooltip(root)
      root.popupOpen = !root.popupOpen
    }
    onContainsMouseChanged: {
      if (!root.bar) return
      if (containsMouse && !root.popupOpen) root.bar.showTooltip(root, root.tooltip())
      else root.bar.hideTooltip(root)
    }
  }

  // Laid out like the Agents panel: a line per agent (mark, bold name, plan
  // in caption), then a row per limit window (title at 34%, meter, time left
  // in a column sized to "00h 00m"), separators between agents.
  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(380))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(16)

      Repeater {
        model: root.rows

        Column {
          id: provider
          required property var modelData
          required property int index
          width: column.width
          spacing: Style.space(16)

          PanelSeparator {
            visible: provider.index > 0
            foreground: root.foreground
          }

          Item {
            width: parent.width
            implicitHeight: Math.max(mark.height, nameText.implicitHeight)

            Image {
              id: mark
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              source: root.logo(provider.modelData.id, Commons.Color.popups.background)
              sourceSize.width: Style.font.heading * 2
              sourceSize.height: Style.font.heading * 2
              width: Style.font.heading
              height: Style.font.heading
              fillMode: Image.PreserveAspectFit
              smooth: true
              mipmap: true
              opacity: provider.modelData.stale ? 0.45 : 1
            }
            Text {
              id: nameText
              anchors.left: mark.right
              anchors.leftMargin: Style.space(10)
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: provider.modelData.name
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              font.bold: true
            }
            Text {
              anchors.left: nameText.right
              anchors.leftMargin: Style.space(8)
              anchors.right: parent.right
              anchors.baseline: nameText.baseline
              textFormat: Text.PlainText
              text: provider.modelData.plan
              elide: Text.ElideRight
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }

          Column {
            width: parent.width
            spacing: Style.space(12)

            Repeater {
              model: provider.modelData.limits

              Column {
                id: limit
                required property var modelData
                readonly property var p: modelData.pace
                readonly property string paceLine: root.paceText(p)
                width: provider.width
                spacing: Style.space(6)

                Item {
                  width: parent.width
                  implicitHeight: Math.max(limitTitle.implicitHeight, limitValue.implicitHeight)

                  HoverHandler { id: limitHover }

                  PanelToolTip {
                    visible: limitHover.hovered
                    text: {
                      var lines = [strings.t("usedResets").arg(Pace.shortLabel(limit.modelData.label)).arg(root.percent(limit.p.used)).arg(root.duration(limit.p.timeLeftMs))]
                      if (provider.modelData.stale && provider.modelData.fetchedAt > 0)
                        lines.push(strings.t("lastUpdated").arg(root.duration(root.now - provider.modelData.fetchedAt)))
                      return lines.join("\n")
                    }
                  }

                  Text {
                    id: limitTitle
                    width: parent.width * root.labelColumnRatio
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    text: Pace.shortLabel(limit.modelData.label)
                    color: root.foreground
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.bodySmall
                    elide: Text.ElideRight
                  }

                  PaceMeter {
                    anchors.left: limitTitle.right
                    anchors.right: limitValue.left
                    anchors.rightMargin: Style.space(20)
                    anchors.verticalCenter: parent.verticalCenter
                    used: limit.p.used
                    expected: limit.p.available ? limit.p.expected : -1
                    delta: limit.p.delta
                    foreground: root.foreground
                    urgent: root.urgent
                  }

                  Text {
                    id: limitValue
                    width: Math.ceil(valueMetrics.advanceWidth)
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    horizontalAlignment: Text.AlignRight
                    text: limit.p.timeLeftMs > 0 ? root.duration(limit.p.timeLeftMs) : ""
                    color: root.dim
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.bodySmall
                  }
                }

                // Pace, under the meter it describes, in the panel's caption
                // style; urgent only when the window runs out before it resets.
                Text {
                  visible: limit.paceLine !== ""
                  width: parent.width
                  textFormat: Text.PlainText
                  text: limit.paceLine
                  color: limit.p.available && !limit.p.lasts ? root.urgent : root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  wrapMode: Text.WordWrap
                }
              }
            }
          }

          Text {
            visible: provider.modelData.stale
            width: parent.width
            textFormat: Text.PlainText
            text: strings.t("stale")
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }
        }
      }
    }
  }
}
