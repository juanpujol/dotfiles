import QtQuick
import Quickshell
import qs.Commons

// An agent's logo, taken from Omarchy's own Agents plugin so every agent it knows has one. On a light surface
// it tries the agent's <id>-light.svg first (a dark mark), then falls back to <id>.svg, as the Agents panel does.
Image {
  id: mark

  property string agentId: ""
  property color surface: "black"
  property real size: Style.font.body

  readonly property string assets: "file://" + (Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy")
    + "/shell/plugins/agents/assets/"
  readonly property var candidates: {
    var list = []
    if (Util.luminance(surface) >= 0.5) list.push(assets + agentId + "-light.svg")
    list.push(assets + agentId + ".svg")
    return list
  }
  property int candidateIndex: 0
  onCandidatesChanged: candidateIndex = 0

  source: agentId !== "" && candidateIndex < candidates.length ? candidates[candidateIndex] : ""
  onStatusChanged: if (status === Image.Error && candidateIndex < candidates.length - 1) candidateIndex++

  sourceSize.width: size * 2
  sourceSize.height: size * 2
  width: size
  height: size
  fillMode: Image.PreserveAspectFit
  smooth: true
  mipmap: true
}
