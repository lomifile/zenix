import QtQuick
import Quickshell
import Quickshell.Io

import qs.services

import "../sysstats.js" as Stats

Item {
  id: root

  property bool running: ZenixConfig.notch.enabled
  readonly property int samples: 60
  readonly property int interval: 2000

  property int cpu: 0
  property var cpuHistory: []
  property var mem: null
  property var memHistory: []
  property var net: ({ rx: 0, tx: 0 })
  property var rxHistory: []
  property var txHistory: []

  property var lastCpu: null
  property var lastNet: null
  property real lastNetAt: 0

  function sample() {
    statFile.reload()
    memFile.reload()
    netFile.reload()
  }

  Timer {
    interval: root.interval
    repeat: true
    triggeredOnStart: true
    running: root.running
    onTriggered: root.sample()
  }

  FileView {
    id: statFile
    path: "/proc/stat"
    printErrors: false
    onLoaded: {
      var cur = Stats.parseCpu(text())
      if (!cur) return
      if (root.lastCpu) {
        root.cpu = Stats.cpuPercent(root.lastCpu, cur)
        root.cpuHistory = Stats.pushSample(root.cpuHistory, root.cpu, root.samples)
      }
      root.lastCpu = cur
    }
  }

  FileView {
    id: memFile
    path: "/proc/meminfo"
    printErrors: false
    onLoaded: {
      var m = Stats.parseMem(text())
      if (!m) return
      root.mem = m
      root.memHistory = Stats.pushSample(root.memHistory, m.percent, root.samples)
    }
  }

  FileView {
    id: netFile
    path: "/proc/net/dev"
    printErrors: false
    onLoaded: {
      var cur = Stats.parseNetDev(text())
      var now = Date.now()
      if (root.lastNet) {
        root.net = Stats.rate(root.lastNet, cur, (now - root.lastNetAt) / 1000)
        root.rxHistory = Stats.pushSample(root.rxHistory, root.net.rx, root.samples)
        root.txHistory = Stats.pushSample(root.txHistory, root.net.tx, root.samples)
      }
      root.lastNet = cur
      root.lastNetAt = now
    }
  }
}
