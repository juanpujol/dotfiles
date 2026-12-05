import QtQuick
import Quickshell.Io

// One agent's usage record, as Omarchy's own Agents plugin writes it to
// ~/.local/state/omarchy/agents/usage/<id>.json. Read-only.
Item {
  id: root
  visible: false

  property string agentId: ""
  property string path: ""
  property var record: null

  FileView {
    id: file
    path: root.path
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.parse(text())
    onLoadFailed: root.set(null)
  }

  // The usage update replaces the file with an atomic mv; reload on a timer
  // too so a lost inotify watch can't freeze the numbers.
  function reload() { file.reload() }

  function set(value) { root.record = value }

  function parse(content) {
    var text = String(content || "")
    if (text.length > 4 * 1024 * 1024) return set(null)
    try {
      var parsed = JSON.parse(text)
      set(parsed && typeof parsed === "object" ? parsed : null)
    } catch (e) {
      set(null)
    }
  }
}
