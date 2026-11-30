import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

import qs.services

Item {
  id: root

  property var hud: ({ kind: "volume", value: 0, muted: false, until: 0 })

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
  readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

  property bool volumeArmed: false
  property string backlight: ""
  property int maxBrightness: 0
  property int brightness: -1

  function show(kind, value, muted) {
    hud = { kind: kind, value: Math.max(0, Math.min(1, value)), muted: muted === true, until: Date.now() + ZenixConfig.notch.hud.timeout }
  }

  function nudgeVolume(sign) {
    Quickshell.execDetached(["wpctl", "set-volume", "-l", "1", "@DEFAULT_AUDIO_SINK@", sign > 0 ? "5%+" : "5%-"])
  }

  function setVolume(value) {
    if (sink && sink.audio) sink.audio.volume = Math.max(0, Math.min(1, value))
  }

  function toggleMute() {
    if (sink && sink.audio) sink.audio.muted = !sink.audio.muted
  }

  PwObjectTracker {
    objects: root.sink ? [root.sink] : []
  }

  onSinkChanged: {
    volumeArmed = false
    armTimer.restart()
  }

  Timer {
    id: armTimer
    interval: 600
    running: true
    onTriggered: root.volumeArmed = true
  }

  onVolumeChanged: if (volumeArmed) show("volume", volume, muted)
  onMutedChanged: if (volumeArmed) show("volume", volume, muted)

  Process {
    running: true
    command: ["sh", "-c", "for d in /sys/class/backlight/*; do [ -r \"$d/brightness\" ] && echo \"$d\" && break; done"]
    stdout: StdioCollector {
      onStreamFinished: root.backlight = text.trim()
    }
  }

  FileView {
    id: maxFile
    path: root.backlight.length > 0 ? root.backlight + "/max_brightness" : ""
    printErrors: false
    onLoaded: root.maxBrightness = parseInt(text(), 10) || 0
  }

  FileView {
    id: brightnessFile
    path: root.backlight.length > 0 ? root.backlight + "/brightness" : ""
    printErrors: false
    onLoaded: {
      var value = parseInt(text(), 10)
      if (isNaN(value)) return
      var previous = root.brightness
      root.brightness = value
      if (previous >= 0 && previous !== value && root.maxBrightness > 0)
        root.show("brightness", value / root.maxBrightness, false)
    }
  }

  Timer {
    interval: 250
    repeat: true
    running: root.backlight.length > 0 && ZenixConfig.notch.enabled && ZenixConfig.notch.features.hud
    onTriggered: brightnessFile.reload()
  }
}
