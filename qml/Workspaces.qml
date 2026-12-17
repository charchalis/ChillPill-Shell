import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

RowLayout {
    Layout.fillWidth: false
    spacing: 5 * Config.paddingScale

    Repeater {
        model: Math.max(
            Config.maxWorkspaces,
            Hyprland.workspaces.values.reduce(
                (max, w) => Math.max(max, w.id), 0
            )
        )

        delegate: RowLayout {
            required property int index

            spacing: 5 * Config.paddingScale

            // Divider between workspace 3 and 4
            Text {
		    visible: index === 3
		    text: "-"
		    color: Theme.fgMuted
		    font.pixelSize: 12 * Config.pillScale
		    Layout.alignment: Qt.AlignVCenter
		}

            Rectangle {
                id: wsButton

                property var ws: Hyprland.workspaces.values.find(
                    w => w.id === index + 1
                )

                property bool isActive:
                    Hyprland.focusedWorkspace?.id === index + 1

                Layout.preferredWidth:
                    isActive ? 25 * Config.pillScale : 8 * Config.pillScale
                Layout.preferredHeight: 8 * Config.pillScale

                radius: height / 2

                color: isActive
                    ? Theme.wsActiveBg
                    : (ws ? Theme.wsInactiveBg : Theme.fgMuted)

                Behavior on Layout.preferredWidth {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on color {
                    ColorAnimation { duration: 120 }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onWheel: (wheel) => shellRoot.handleVolumeWheel(wheel)

                    onClicked: Hyprland.dispatch(
                        "hl.dsp.focus({ workspace = " + (index + 1) + "})"
                    )
                }
            }
        }
    }
}
