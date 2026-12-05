import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Pace.js" as Pace

// CodexBar-style pace for Omarchy: a small usage meter per agent with a tick
// where an even burn would be now (green = in reserve, red = in deficit), and
// a popup with every limit window. Reads the records Omarchy's Agents plugin
// already keeps; it never signs in or asks a provider anything itself.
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

  // The theme's own green and red, read from its colors.toml.
  property color reserveColor: "#8fbf6f"
  property color deficitColor: Commons.Color.urgent
  readonly property color foreground: root.bar ? root.bar.barForeground : Commons.Color.foreground
  readonly property bool darkTheme: (foreground.r + foreground.g + foreground.b) / 3 > 0.5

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

  function logo(id) {
    if (id === "claude") return Qt.resolvedUrl("assets/claude.svg")
    if (id === "codex") return Qt.resolvedUrl(root.darkTheme ? "assets/codex.svg" : "assets/codex-light.svg")
    return "file://" + root.omarchyAssets + id + ".svg"
  }

  function percent(value) {
    return Commons.I18n.formatNumber(Math.round(value * 100))
  }

  function paceText(p) {
    if (!p.available) return ""
    var d = Pace.deltaPercent(p)
    var state = d > 0 ? strings.t("deficit").arg(Commons.I18n.formatNumber(d))
              : d < 0 ? strings.t("reserve").arg(Commons.I18n.formatNumber(-d))
              : strings.t("onPace")
    var outlook = p.lasts ? strings.t("lasts") : strings.t("runsOut").arg(Pace.duration(p.runsOutMs))
    return state + " · " + outlook
  }

  function tooltip() {
    return root.rows.map(function(row) {
      if (!row.primary) return row.name
      var p = row.primary.pace
      var line = row.name + " " + Pace.shortLabel(row.primary.label) + ": " + strings.t("left").arg(root.percent(1 - p.used))
      var pace = root.paceText(p)
      return pace ? line + " · " + pace : line
    }).map(root.escapeMarkup).join("\n")
  }

  // The bar's tooltip may render rich text; record fields are data, not markup.
  function escapeMarkup(text) {
    return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
  }

  visible: rows.length > 0
  implicitWidth: visible ? cells.implicitWidth + Style.space(14) : 0
  implicitHeight: root.vertical ? cells.implicitHeight + Style.space(14) : barSize

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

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

  FileView {
    id: themeColors
    path: Commons.Color.currentThemePath + "/colors.toml"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      var toml = String(themeColors.text())
      var green = /^\s*green\s*=\s*"(#[0-9a-fA-F]{6})"/m.exec(toml)
      var red = /^\s*red\s*=\s*"(#[0-9a-fA-F]{6})"/m.exec(toml)
      root.reserveColor = green ? green[1] : "#8fbf6f"
      root.deficitColor = red ? red[1] : Commons.Color.urgent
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
    columnSpacing: Style.space(10)
    rowSpacing: Style.space(8)

    Repeater {
      model: root.rows

      Grid {
        required property var modelData
        columns: root.vertical ? 1 : 2
        columnSpacing: Style.space(5)
        rowSpacing: Style.space(3)
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        Image {
          source: root.logo(modelData.id)
          sourceSize.width: Style.font.body + 2
          sourceSize.height: Style.font.body + 2
          width: sourceSize.width
          height: sourceSize.height
          fillMode: Image.PreserveAspectFit
          smooth: true
        }

        PaceMeter {
          width: root.vertical ? Math.round(root.barSize * 0.6) : Style.space(36)
          used: modelData.primary ? modelData.primary.pace.used : 0
          expected: modelData.primary && modelData.primary.pace.available ? modelData.primary.pace.expected : -1
          delta: modelData.primary ? modelData.primary.pace.delta : 0
          fillColor: root.foreground
          trackColor: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.22)
          reserveColor: root.reserveColor
          deficitColor: root.deficitColor
          thickness: Style.space(4)
          opacity: modelData.stale ? 0.55 : 1
        }
      }
    }
  }

  MouseArea {
    id: mouse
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


  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(340))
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
          width: column.width
          spacing: Style.space(10)

          Item {
            width: parent.width
            implicitHeight: Math.max(nameText.implicitHeight, planText.implicitHeight)

            Image {
              id: headerLogo
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              source: root.logo(provider.modelData.id)
              sourceSize.width: Style.font.title + 2
              sourceSize.height: Style.font.title + 2
              width: sourceSize.width
              height: sourceSize.height
              fillMode: Image.PreserveAspectFit
              smooth: true
            }
            Text {
              id: nameText
              anchors.left: headerLogo.right
              anchors.leftMargin: Style.space(8)
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: provider.modelData.name
              color: Commons.Color.popups.text
              font.family: Style.font.family
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }
            Text {
              id: planText
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: provider.modelData.plan
              color: Commons.Color.popups.text
              opacity: 0.6
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
          }

          Repeater {
            model: provider.modelData.limits

            Column {
              id: limitRow
              required property var modelData
              readonly property var p: modelData.pace
              width: provider.width
              spacing: Style.space(5)

              Item {
                width: parent.width
                implicitHeight: Math.max(limitTitle.implicitHeight, resetText.implicitHeight)

                Text {
                  id: limitTitle
                  anchors.left: parent.left
                  anchors.right: resetText.left
                  anchors.rightMargin: Style.space(8)
                  textFormat: Text.PlainText
                  text: Pace.shortLabel(limitRow.modelData.label) + " · " + strings.t("left").arg(root.percent(1 - limitRow.p.used))
                  color: Commons.Color.popups.text
                  font.family: Style.font.family
                  font.pixelSize: Style.font.body
                  font.bold: true
                  elide: Text.ElideRight
                }
                Text {
                  id: resetText
                  anchors.right: parent.right
                  textFormat: Text.PlainText
                  text: limitRow.p.timeLeftMs > 0 ? strings.t("resetsIn").arg(Pace.duration(limitRow.p.timeLeftMs)) : ""
                  color: Commons.Color.popups.text
                  opacity: 0.6
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                }
              }

              PaceMeter {
                width: parent.width
                used: limitRow.p.used
                expected: limitRow.p.available ? limitRow.p.expected : -1
                delta: limitRow.p.delta
                fillColor: Commons.Color.popups.text
                trackColor: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.18)
                reserveColor: root.reserveColor
                deficitColor: root.deficitColor
                thickness: Style.space(6)
              }

              Text {
                visible: text !== ""
                width: parent.width
                textFormat: Text.PlainText
                text: root.paceText(limitRow.p)
                color: !limitRow.p.available ? Commons.Color.popups.text
                     : Pace.deltaPercent(limitRow.p) > 0 ? root.deficitColor : root.reserveColor
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                wrapMode: Text.WordWrap
              }
            }
          }

          Text {
            width: parent.width
            textFormat: Text.PlainText
            text: provider.modelData.stale ? strings.t("stale")
                : provider.modelData.fetchedAt > 0 ? strings.t("updated").arg(Pace.duration(root.now - provider.modelData.fetchedAt))
                : ""
            visible: text !== ""
            color: Commons.Color.popups.text
            opacity: 0.5
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }
        }
      }
    }
  }
}
