import QtQuick
import Quickshell.Io

Item {
  id: root

  property bool enabled: false
  property int temperature: 4000
  readonly property int minK: 2500
  readonly property int maxK: 6500
  property int pendingTemperature: temperature

  function toggle() { setEnabled(!enabled) }

  function setEnabled(on) {
    if (on === enabled) return
    pendingTemperature = temperature
    enabled = on
    if (on) {
      sendTemperature(temperature)
    } else {
      tempTimer.stop()
      identityProc.running = false
      identityProc.running = true
    }
  }

  function setTemperature(k) {
    const v = Math.max(minK, Math.min(maxK, Math.round(k)))
    pendingTemperature = v
    if (v === temperature) return
    temperature = v
    if (enabled) tempTimer.restart()
  }

  function sendTemperature(k) {
    tempProc.command = ["hyprctl", "hyprsunset", "temperature", String(Math.round(k))]
    tempProc.running = false
    tempProc.running = true
  }

  Timer {
    id: tempTimer
    interval: 60
    repeat: false
    onTriggered: if (root.enabled) root.sendTemperature(root.pendingTemperature)
  }

  Process {
    id: tempProc
    command: ["true"]
    running: false
    onExited: (exitCode) => {
      // no healthy hyprsunset daemon (e.g. stale socket): start one and retry
      if (exitCode !== 0 && root.enabled && !daemonProc.running) {
        daemonProc.running = true
        retryTimer.restart()
      }
    }
  }

  Timer {
    id: retryTimer
    interval: 300
    repeat: false
    onTriggered: if (root.enabled) root.sendTemperature(root.pendingTemperature)
  }

  Process {
    id: daemonProc
    command: ["hyprsunset"]
    running: false
  }

  Process {
    id: identityProc
    command: ["hyprctl", "hyprsunset", "identity"]
    running: false
  }
}
