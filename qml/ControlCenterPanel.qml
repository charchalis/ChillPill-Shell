import Quickshell
import Quickshell.Io
import QtQuick

// contents of the control center, instantiated by shell.qml
Item {
  id: root

  // must read the raw list content height, not notificationStack.height:
  // height is notifBox.height (contentHeight + 7) and is animated, which both
  // adds a stray 7px gap and restarts the pill's height animation every frame
  readonly property real notifBump: notificationModule.notifications.length > 0
    ? Math.min(notificationStack.listContentHeight + 40, 130) : 0
  // footer row height plus a gap above it; the 23px slack already present in the
  // control-center base height covers part of it
  readonly property real footerBump: Math.max(0, footerRow.height + 16 - 23)
  readonly property real extraHeight: notifBump + sliderColumn.extraHeight + footerBump

  Process { id: brightnessSetProc; running: false }

  // media player
  MediaPlayer {
    active: box.controlCenter
    visualizerValues: shellRoot.visualizerValues
    cavaAvailable: shellRoot.cavaAvailable
  }

  // control center buttons
  CcButtons {
    buttonWidth: box.ccButtonWidth
    buttonHeight: box.ccButtonHeight
    buttonRadius: box.ccButtonRadius
    buttonBgOff: box.ccButtonBgOff
    buttonFgOff: box.ccButtonFgOff
    controlCenterOpen: box.controlCenter
    mediaAutoOpened: shellRoot.mediaPopupShown
    hasPlayer: mprisModule.hasPlayer
    playerHeight: box.ccButtonHeight
    notificationPopup: notificationModule.active
    onWifiPanelToggleRequested: box.wifiPanelOpen = !box.wifiPanelOpen
    onBluetoothPanelToggleRequested: box.bluetoothPanelOpen = !box.bluetoothPanelOpen
  }

  CcSliders {
    id: sliderColumn
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: mprisModule.hasPlayer ? box.ccButtonHeight + 137 : 50
    anchors.leftMargin: 15
    anchors.rightMargin: 2

    sliderHeight: box.sliderHeight
    sliderRadius: box.sliderRadius
    sliderColor: box.sliderColor
    sliderHitSlop: box.sliderHitSlop
    volIcon: box.volumeModule ? box.volumeModule.icon : ""
    volMuted: box.volumeModule ? box.volumeModule.muted : false
    volPercent: box.volumeModule ? box.volumeModule.intendedVol : 0
    volMax: Config.maxVolume
    brightnessIcon: brightnessModule.icon
    brightnessPercent: brightnessModule.percent
    nightLightEnabled: nightLight.enabled
    nightLightTemperature: nightLight.temperature
    nightLightMin: nightLight.minK
    nightLightMax: nightLight.maxK

    onNightLightTemperatureChangeRequested: (kelvin) => nightLight.setTemperature(kelvin)
    onVolumeChangeRequested: (fraction) => {
      if (box.volumeModule)
        box.volumeModule.setVolume(Math.round(Math.max(0, Math.min(1, fraction)) * Config.maxVolume))
    }
    onBrightnessChangeRequested: (fraction) => {
      let pct = Math.round(Math.max(0, Math.min(1, fraction)) * 100)
      brightnessSetProc.command = ["brightnessctl", "set", pct + "%"]
      brightnessSetProc.running = false
      brightnessSetProc.running = true
    }
  }

  NotificationStack {
    id: notificationStack
    anchors.top: sliderColumn.bottom
    anchors.topMargin: 32
    anchors.left: parent.left
    anchors.right: parent.right
    notifMaxHeight: 98
    dpi: box.dpi
    controlCenterOpen: box.controlCenter
  }

  // bottom-corner shortcuts: app drawer (left) and power menu (right)
  Item {
    id: footerRow
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.leftMargin: 0
    anchors.rightMargin: 0
    anchors.bottomMargin: 0
    height: 26

    Rectangle {
      id: appDrawerBtn
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: 26
      height: 26
      radius: 13
      color: (appDrawerHover.hovered || appDrawerMouse.pressed)
        ? Theme.chipHover(box.ccButtonBgOff) : "transparent"
      Behavior on color { ColorAnimation { duration: 100 } }
      scale: appDrawerMouse.pressed ? 0.90 : 1.0
      Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }

      Text {
        anchors.centerIn: parent
        text: String.fromCodePoint(0xf15fc)
        color: appDrawerHover.hovered ? Theme.fg : box.ccButtonFgOff
        Behavior on color { ColorAnimation { duration: 100 } }
        font { family: Theme.nerdFontFamily; pixelSize: 11 }
      }
      HoverHandler { id: appDrawerHover }
      MouseArea {
        id: appDrawerMouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          box.controlCenter = false
          box.spotlight = true
        }
      }
    }

    Rectangle {
      id: powerBtn
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: 26
      height: 26
      radius: 13
      color: (powerHover.hovered || powerMouse.pressed)
        ? Theme.chipHover(box.ccButtonBgOff) : "transparent"
      Behavior on color { ColorAnimation { duration: 100 } }
      scale: powerMouse.pressed ? 0.90 : 1.0
      Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }

      Text {
        anchors.centerIn: parent
        text: String.fromCodePoint(0xf011)
        color: powerHover.hovered ? Theme.fg : box.ccButtonFgOff
        Behavior on color { ColorAnimation { duration: 100 } }
        font { family: Theme.nerdFontFamily; pixelSize: 11 }
      }
      HoverHandler { id: powerHover }
      MouseArea {
        id: powerMouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          box.powerMenuInitialAction = ""
          box.controlCenter = false
          box.powerMenu = true
        }
      }
    }
  }
}
