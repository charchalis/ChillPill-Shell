import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Services.Pipewire

Column {
  id: sliderColumnRoot
  spacing: 5

  property real sliderHeight: 4
  property real sliderRadius: 4
  property string sliderColor: Theme.sliderBg
  property real sliderHitSlop: 8

  property string volIcon: ""
  property bool volMuted: false
  property real volPercent: 0
  property real volMax: 100

  property string brightnessIcon: ""
  property real brightnessPercent: 0

  property bool nightLightEnabled: false
  property real nightLightTemperature: 4000
  property real nightLightMin: 2500
  property real nightLightMax: 6500

  readonly property real extraHeight: nightLightRow.visible
    ? nightLightRow.implicitHeight + spacing : 0

  signal volumeChangeRequested(real fraction)
  signal brightnessChangeRequested(real fraction)
  signal nightLightTemperatureChangeRequested(real kelvin)

  Timer {
    id: brightnessThrottle
    interval: 80
    repeat: false
  }

  function outputGlyph(node) {
    const name = ((node.name || "") + " " +
                  (node.description || "")).toLowerCase()

    if (name.includes("bluetooth") || name.includes("bluez"))
      return "\uf293"

    if (name.includes("hdmi") || name.includes("displayport"))
      return "\uf108"

    if (name.includes("headphone") || name.includes("headset"))
      return "\uf025"

    return "\uf028"
  }

  // Volume
  RowLayout {
    id: volumeRow
    width: parent.width
    spacing: 14

    Item {
      Layout.preferredWidth: 16
      Layout.preferredHeight: 20

      Text {
        id: volIconText
        anchors.fill: parent

        text: volIcon
        color: volMuted ? Theme.mutedFgSlider : Theme.fg

        font.family: Theme.nerdFontFamily
        font.pixelSize: 13

        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter

        Behavior on color {
          ColorAnimation { duration: 100 }
        }

        onTextChanged: volPulse.restart()
        scale: 1.0

        SequentialAnimation {
          id: volPulse

          NumberAnimation {
            target: volIconText
            property: "scale"
            to: 1.15
            duration: 60
          }

          NumberAnimation {
            target: volIconText
            property: "scale"
            to: 1.0
            duration: 100
          }
        }
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: outputPopup.open()
      }
    }

    Rectangle {
      Layout.fillWidth: true
      height: sliderColumnRoot.sliderHeight
      radius: sliderColumnRoot.sliderRadius
      color: Theme.bg5

      Rectangle {
        width: parent.width * Math.min(volPercent / volMax, 1.0)
        height: parent.height
        radius: sliderColumnRoot.sliderRadius
        color: sliderColumnRoot.sliderColor

        Behavior on width {
          SpringAnimation {
            spring: 15.5
            damping: 1.8
            epsilon: 0.40
          }
        }
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        anchors.topMargin: -sliderColumnRoot.sliderHitSlop
        anchors.bottomMargin: -sliderColumnRoot.sliderHitSlop

        onClicked: mouse => {
          volumeChangeRequested(
            Math.max(0, Math.min(1, mouse.x / width))
          )
        }

        onPositionChanged: mouse => {
          if (pressed) {
            volumeChangeRequested(
              Math.max(0, Math.min(1, mouse.x / width))
            )
          }
        }
      }
    }

    Text {
      id: volVal

      text: volMuted ? "muted" : Math.round(volPercent) + "%"

      color: Theme.fg
      font.family: Theme.fontFamily
      font.pixelSize: 10

      Layout.preferredWidth: 35
      horizontalAlignment: Text.AlignLeft

      onTextChanged: valPulse.restart()

      SequentialAnimation {
        id: valPulse

        NumberAnimation {
          target: volVal
          property: "scale"
          to: 0.9
          duration: 60
          easing.type: Easing.OutQuad
        }

        NumberAnimation {
          target: volVal
          property: "scale"
          to: 1.0
          duration: 120
          easing.type: Easing.OutQuad
        }
      }
    }
  }

  // Night light color temperature
  RowLayout {
    id: nightLightRow
    visible: sliderColumnRoot.nightLightEnabled
    width: parent.width
    implicitHeight: 20
    spacing: 14

    readonly property real fraction: sliderColumnRoot.nightLightMax > sliderColumnRoot.nightLightMin
      ? Math.max(0, Math.min(1,
          (sliderColumnRoot.nightLightMax - sliderColumnRoot.nightLightTemperature)
          / (sliderColumnRoot.nightLightMax - sliderColumnRoot.nightLightMin)))
      : 0

    Item {
      Layout.preferredWidth: 16
      Layout.preferredHeight: 20

      Text {
        anchors.fill: parent
        text: String.fromCodePoint(0xf186)
        color: Theme.nightLightFg
        font.family: Theme.nerdFontFamily
        font.pixelSize: 13
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
      }
    }

    Rectangle {
      Layout.fillWidth: true
      height: sliderColumnRoot.sliderHeight
      radius: sliderColumnRoot.sliderRadius
      color: Theme.bg5

      Rectangle {
        width: parent.width * nightLightRow.fraction
        height: parent.height
        radius: sliderColumnRoot.sliderRadius
        color: Theme.nightLightFg
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        anchors.topMargin: -sliderColumnRoot.sliderHitSlop
        anchors.bottomMargin: -sliderColumnRoot.sliderHitSlop

        onClicked: mouse => {
          const f = Math.max(0, Math.min(1, mouse.x / width))
          nightLightTemperatureChangeRequested(
            sliderColumnRoot.nightLightMax
            - f * (sliderColumnRoot.nightLightMax - sliderColumnRoot.nightLightMin)
          )
        }

        onPositionChanged: mouse => {
          if (pressed) {
            const f = Math.max(0, Math.min(1, mouse.x / width))
            nightLightTemperatureChangeRequested(
              sliderColumnRoot.nightLightMax
              - f * (sliderColumnRoot.nightLightMax - sliderColumnRoot.nightLightMin)
            )
          }
        }
      }
    }

    Text {
      text: Math.round(sliderColumnRoot.nightLightTemperature) + "K"
      color: Theme.fg
      font.family: Theme.fontFamily
      font.pixelSize: 10
      Layout.preferredWidth: 35
      horizontalAlignment: Text.AlignLeft
    }
  }

  // Output device popup
  Popup {
    id: outputPopup

    parent: sliderColumnRoot

    x: 0
    y: volumeRow.y - 80

    width: 250
    height: Math.min(outputList.implicitHeight + 20, 260)

    padding: 10

    modal: false
    focus: true

    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    background: Rectangle {
      color: Theme.bg
      radius: 12
      border.width: 1
      border.color: Qt.alpha(Theme.fg, 0.12)
    }

    contentItem: Flickable {
      clip: true
      contentWidth: width
      contentHeight: outputList.implicitHeight

      Column {
        id: outputList
        width: parent.width
        spacing: 2

        Text {
          text: "Audio output"
          color: Theme.fg
          font.family: Theme.fontFamily
          font.pixelSize: 12
          font.weight: Font.DemiBold

          leftPadding: 5
          bottomPadding: 6
        }

        Repeater {
          model: Pipewire.nodes

          delegate: Rectangle {
            id: outputDelegate

            required property var modelData

            readonly property bool available:
              modelData.isSink &&
              modelData.audio !== null &&
              !modelData.isStream

            readonly property bool selected:
              modelData === Pipewire.defaultAudioSink

            width: outputList.width
            height: available ? 38 : 0
            visible: available

            radius: 7

            color: selected
              ? Qt.alpha(sliderColumnRoot.sliderColor, 0.20)
              : "transparent"

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 8
              anchors.rightMargin: 8
              spacing: 10

              Text {
                text: sliderColumnRoot.outputGlyph(outputDelegate.modelData)
                color: Theme.fg

                font.family: Theme.nerdFontFamily
                font.pixelSize: 15
              }

              Text {
                Layout.fillWidth: true

                text: outputDelegate.modelData.description ||
                      outputDelegate.modelData.nickname ||
                      outputDelegate.modelData.name

                color: Theme.fg

                font.family: Theme.fontFamily
                font.pixelSize: 11

                elide: Text.ElideRight
              }

              Text {
                visible: outputDelegate.selected
                text: "\uf00c"

                color: sliderColumnRoot.sliderColor

                font.family: Theme.nerdFontFamily
                font.pixelSize: 12
              }
            }

            Button {
              anchors.fill: parent
              flat: true
              hoverEnabled: true

              background: Rectangle {
                radius: 7
                color: parent.hovered
                  ? Qt.alpha(Theme.fg, 0.12)
                  : "transparent"
              }

              onClicked: {
                switchOutput.command = [
                  "pactl",
                  "set-default-sink",
                  outputDelegate.modelData.name
                ]

                switchOutput.running = true
                outputPopup.close()
              }
            }
          }
        }
      }
    }
  }

  Process {
    id: switchOutput
    running: false
  }
}
