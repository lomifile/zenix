import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Item {
  id: root

  property string layout: ""
  property string layoutName: ""
  property int revision: 0

  readonly property string windowTitle: Hyprland.activeToplevel ? (Hyprland.activeToplevel.title || "") : ""
  readonly property string windowClass: {
    var top = Hyprland.activeToplevel
    var ipc = top ? top.lastIpcObject : null
    return ipc && ipc.class ? ipc.class : ""
  }

  function workspaces() {
    revision
    var list = Hyprland.workspaces.values
    var out = []
    for (var i = 0; i < list.length; i++) {
      var ipc = list[i].lastIpcObject || ({})
      out.push({ id: list[i].id, name: list[i].name, windows: list[i].toplevels ? list[i].toplevels.values.length : (ipc.windows || 0) })
    }
    return out
  }

  function focusWorkspace(id) {
    Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + id + " })"])
  }

  function nextLayout() {
    Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])
  }

  function refreshLayout() {
    layoutProcess.running = true
  }

  Process {
    id: layoutProcess
    running: true
    command: ["hyprctl", "-j", "devices"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var keyboards = JSON.parse(text).keyboards || []
          var main = keyboards.filter(function(k) { return k.main })[0] || keyboards[0]
          if (!main) return
          var codes = String(main.layout || "").split(",")
          var index = main.active_layout_index || 0
          root.layout = (codes[index] || codes[0] || "").toUpperCase()
          root.layoutName = main.active_keymap || ""
        } catch (e) {
        }
      }
    }
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      switch (event.name) {
      case "activelayout":
        root.refreshLayout()
        break
      case "openwindow":
      case "closewindow":
      case "movewindow":
      case "movewindowv2":
      case "createworkspace":
      case "createworkspacev2":
      case "destroyworkspace":
      case "destroyworkspacev2":
      case "workspace":
      case "workspacev2":
        debounce.restart()
        break
      }
    }
  }

  Component.onCompleted: debounce.restart()

  Timer {
    id: debounce
    interval: 60
    onTriggered: {
      Hyprland.refreshWorkspaces()
      Hyprland.refreshToplevels()
      root.revision += 1
    }
  }
}
