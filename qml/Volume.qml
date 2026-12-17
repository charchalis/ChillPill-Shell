import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

RowLayout {
  id: root
  signal volumeChanged

  property bool selfWrite: false

  Timer {
    id: selfWriteGuard
    interval: 200
    onTriggered: {
      root.selfWrite = false
      if (root.ready && root.intendedVol !== root.vol)
        root.intendedVol = root.vol
    }
  }

  function setVolume(pct) {
    selfWrite = true
    selfWriteGuard.restart()
    intendedVol = pct
    if (ready)
      sink.audio.volume = pct / 100
  }

  function adjustVolume(delta) {
    const next = Math.max(0, Math.min(Config.maxVolume, Math.round(intendedVol + delta)))
    if (delta > 0 && muted && ready)
      sink.audio.muted = false
    setVolume(next)
  }

  onVolChanged: {
    if (ready && !selfWrite && intendedVol !== vol)
      intendedVol = vol
    root.volumeChanged()
  }

  onMutedChanged: root.volumeChanged()
  onIntendedVolChanged: root.volumeChanged()

  property string fg: Theme.fg
  property string mutedColor: Theme.mutedFg

  property var sink: Pipewire.defaultAudioSink
  readonly property bool ready: sink && sink.ready
  readonly property bool muted: ready && sink.audio.muted
  readonly property int vol: ready ? Math.round(sink.audio.volume * 100) : 0
  property int intendedVol: vol

  readonly property var sinkProps: ready ? sink.properties : ({})

  property string activePort: ""

  readonly property string outputType: {
    const name = ready ? (sink.name + " " + sink.description).toLowerCase() : ""
    const port = activePort.toLowerCase()

    if (name.includes("bluetooth") || name.includes("bluez"))
      return "bluetooth"

    if (name.includes("hdmi") || name.includes("displayport"))
      return "hdmi"

    if (port.includes("headphone") || port.includes("headset"))
      return "headphones"

    if (name.includes("headphone") || name.includes("headset"))
      return "headphones"

    return "speakers"
  }

  readonly property bool isHeadphone: outputType === "headphones"

  spacing: 4 * Config.paddingScale

  function checkPort() {
    if (!ready) return

    portCheck.command = [
      "bash", "-c",
      "pactl list sinks | awk -v RS='' '/Name: " +
      sink.name +
      "/' | grep -oP 'Active Port: \\K.*'"
    ]
    portCheck.running = true
  }

  Process {
    id: portCheck
    stdout: SplitParser {
      onRead: data => root.activePort = data.trim()
    }
  }

  Process {
    running: true
    command: ["pactl", "subscribe"]

    stdout: SplitParser {
      onRead: data => {
        if (data.indexOf("on sink") !== -1)
          root.checkPort()
      }
    }
  }

  Component.onCompleted: checkPort()
  onSinkChanged: checkPort()

  readonly property string icon: {
    const r = ready
    const m = muted
    const v = intendedVol
    const type = outputType

    if (type === "bluetooth")
      return "\uf293"

    if (type === "hdmi")
      return "\uf108"

    if (type === "headphones")
      return m || v === 0 ? "\uf025" : "\uee58"

    if (!r || m || v === 0)
      return String.fromCodePoint(0xf0581)

    if (v < 40)
      return String.fromCodePoint(0xf0580)

    return String.fromCodePoint(0xf057e)
  }

  function toggleMute() {
    if (ready)
      sink.audio.muted = !sink.audio.muted
  }

  Text {
    text: root.icon

    color: {
      if (root.muted || root.vol === 0)
        return root.mutedColor
      return root.fg
    }

    font.family: Theme.nerdFontFamily
    font.pixelSize: 10 * Config.pillScale
  }

  MouseArea {
    id: audioMuted
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggleMute()
    onWheel: (wheel) => shellRoot.handleVolumeWheel(wheel)
    hoverEnabled: true
  }

  Text {
    text: {
      if (!root.ready) return "-"
      if (root.muted) return "0%"
      return root.intendedVol + "%"
    }

    color: root.fg

    font {
      pixelSize: 10 * Config.pillScale
      family: Theme.fontFamily
      weight: 500
    }
  }

  PwObjectTracker {
    objects: [root.sink]
  }
}
