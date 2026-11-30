import QtQuick
import Quickshell
import Quickshell.Io

import qs.services

import "../activity.js" as Activity

Item {
  id: root

  property bool wanted: false
  readonly property int bars: Math.max(1, ZenixConfig.notch.media.bars)
  property bool available: false
  property var levels: []

  readonly property string configPath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/zenix-cava.conf"
  readonly property bool running: available && wanted && ZenixConfig.notch.features.visualizer

  onRunningChanged: if (!running) levels = []

  Process {
    running: true
    command: ["sh", "-c", "command -v cava"]
    onExited: function(code) { root.available = code === 0 }
  }

  Process {
    running: root.running
    command: ["sh", "-c",
      "printf '[general]\\nbars=%s\\nframerate=30\\n[output]\\nmethod=raw\\nraw_target=/dev/stdout\\ndata_format=ascii\\nascii_max_range=1000\\nchannels=mono\\nmono_option=average\\n' \"$1\" > \"$2\" && exec cava -p \"$2\"",
      "zenix-cava", String(root.bars), root.configPath]
    stdout: SplitParser {
      onRead: function(line) { root.levels = Activity.parseCava(line, root.bars) }
    }
  }
}
