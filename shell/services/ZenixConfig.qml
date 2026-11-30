pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "config.js" as Config

Singleton {
  id: root

  readonly property string home: Quickshell.env("HOME")
  readonly property string shellDir: String(Qt.resolvedUrl(".."))
    .replace(/^file:\/\//, "")
    .replace(/\/$/, "")
  readonly property string localPath: home + "/.config/zenix/config.json"
  property string repoPath: ""

  property var repoData: ({})
  property var localData: ({})
  property bool repoLoaded: false
  property bool localLoaded: false
  property bool localMissing: false

  readonly property bool loaded: repoLoaded && localLoaded
  readonly property var data: Config.deepMerge(repoData, localData)
  readonly property var notch: Config.notchSettings(data)
  readonly property int waybarHeight: {
    var bar = data.waybar
    var height = bar ? Number(bar.height) : NaN
    return isNaN(height) || height <= 0 ? 32 : Math.round(height)
  }

  Process {
    running: true
    command: ["realpath", "-e", root.shellDir + "/../zenix.json"]
    stdout: StdioCollector {
      onStreamFinished: {
        var path = text.trim()
        if (path.length > 0) root.repoPath = path
        else root.repoLoaded = true
      }
    }
    onExited: function(code) {
      if (code !== 0) root.repoLoaded = true
    }
  }

  FileView {
    id: repoFile
    path: root.repoPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      root.repoData = Config.parseOr(text(), root.repoData)
      root.repoLoaded = true
    }
    onLoadFailed: root.repoLoaded = true
  }

  FileView {
    id: localFile
    path: root.localPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      root.localMissing = false
      root.localData = Config.parseOr(text(), root.localData)
      root.localLoaded = true
    }
    onLoadFailed: {
      root.localMissing = true
      root.localData = ({})
      root.localLoaded = true
    }
  }

  Timer {
    interval: 2000
    repeat: true
    running: root.localMissing
    onTriggered: localFile.reload()
  }
}
