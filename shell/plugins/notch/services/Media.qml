import QtQuick
import Quickshell
import Quickshell.Services.Mpris

import qs.services

import "../activity.js" as Activity

Item {
  id: root

  property bool tracking: false

  readonly property var players: Mpris.players.values
  readonly property var player: {
    var list = []
    for (var i = 0; i < players.length; i++)
      list.push({ identity: players[i].identity, desktopEntry: players[i].desktopEntry, isPlaying: players[i].isPlaying })
    var index = Activity.selectPlayer(list, ZenixConfig.notch.media.preferredPlayers)
    return index < 0 ? null : players[index]
  }

  readonly property bool present: player !== null
  readonly property bool playing: present && player.isPlaying
  readonly property string title: present ? (player.trackTitle || player.identity || "") : ""
  readonly property string artist: present ? (player.trackArtist || "") : ""
  readonly property string artUrl: present ? (player.trackArtUrl || "") : ""
  readonly property real length: present && player.lengthSupported ? player.length : 0
  readonly property real position: present && player.positionSupported ? player.position : 0
  readonly property bool canSeek: present && player.canSeek && length > 0

  function toggle() {
    if (present && player.canTogglePlaying) player.togglePlaying()
  }

  function next() {
    if (present && player.canGoNext) player.next()
  }

  function previous() {
    if (present && player.canGoPrevious) player.previous()
  }

  function seek(fraction) {
    if (canSeek) player.position = Math.max(0, Math.min(1, fraction)) * length
  }

  function clock(seconds) {
    var s = Math.max(0, Math.floor(seconds))
    var m = Math.floor(s / 60)
    var rest = s % 60
    return m + ":" + (rest < 10 ? "0" : "") + rest
  }

  Timer {
    interval: 1000
    repeat: true
    running: root.playing && root.tracking
    onTriggered: if (root.player) root.player.positionChanged()
  }
}
