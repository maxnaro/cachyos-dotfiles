import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland

ShellRoot {
    id: root
    property bool altHeld: false
    signal releasePeek
    signal resetPeek

    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME")
        || Quickshell.env("HOME") + "/.local/state"
    readonly property string paletteMode: modeFile.text().trim() === "light" ? "light" : "dark"
    readonly property var colors: {
        const contents = paletteFile.text();
        if (contents)
            return JSON.parse(contents)[paletteMode];
        return { background: "#2A201A", foreground: "#D3C6AA", bright: "#F2E7C9",
                 muted: "#AA9C88", accent: "#7EA69F", border: "#7D6959", onAccent: "#221A15" };
    }

    FileView {
        id: modeFile
        path: root.stateHome + "/dotfiles/theme/mode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    FileView {
        id: paletteFile
        path: Qt.resolvedUrl("palette.json")
        watchChanges: true
        onFileChanged: reload()
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom")
                return;
            switch (event.data) {
            case "dotfiles-overlay:hold":
                root.altHeld = true;
                break;
            case "dotfiles-overlay:release":
                if (root.altHeld) {
                    root.releasePeek();
                    root.altHeld = false;
                }
                break;
            case "dotfiles-overlay:reset":
                root.resetPeek();
                root.altHeld = false;
                break;
            }
        }
    }

    component Capsule: Rectangle {
        implicitWidth: childrenRect.width + 16
        implicitHeight: 34
        radius: 8
        color: root.colors.background
        border.color: root.colors.border
    }

    component Caption: Text {
        color: root.colors.foreground
        font.family: "JetBrainsMono RunCat v7, JetBrainsMono Nerd Font, monospace"
        font.pixelSize: 12
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: panel
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true }
            implicitHeight: 48
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "dotfiles-workspace-overlay"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            readonly property var monitor: Hyprland.monitorFor(screen)
            readonly property var battery: UPower.displayDevice
            readonly property int displayed: monitor?.activeWorkspace?.id ?? 0
            property int lastDisplayed: 0
            readonly property var workspaceIds: Hyprland.workspaces.values
                .filter(ws => ws.id >= 1 && ws.id <= 9 && ws.monitor?.name === panel.monitor?.name)
                .map(ws => ws.id)

            onDisplayedChanged: {
                if (displayed && lastDisplayed && displayed !== lastDisplayed)
                    peek.restart();
                lastDisplayed = displayed;
            }

            Timer { id: peek; interval: 1200 }
            Connections {
                target: root
                function onReleasePeek() { peek.restart(); }
                function onResetPeek() { peek.stop(); }
            }

            Item {
                width: parent.width
                height: parent.height
                clip: true

                Item {
                    width: parent.width
                    height: parent.height
                    y: root.altHeld || peek.running ? 6 : -48
                    Behavior on y {
                        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                    }

                    Capsule {
                        id: workspaces
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.max(0, badges.implicitWidth + 12)
                        height: 34
                        visible: panel.workspaceIds.length > 0
                        Row {
                            id: badges
                            anchors.centerIn: parent
                            spacing: 3
                            Repeater {
                                model: panel.workspaceIds
                                Rectangle {
                                    required property int modelData
                                    width: 22
                                    height: 22
                                    radius: 4
                                    color: modelData === panel.displayed ? root.colors.accent : "transparent"
                                    Caption {
                                        anchors.centerIn: parent
                                        text: parent.modelData
                                        color: parent.modelData === panel.displayed ? root.colors.onAccent : root.colors.foreground
                                    }
                                }
                            }
                        }
                    }

                    Capsule {
                        anchors.right: workspaces.left
                        anchors.rightMargin: 6
                        height: 34
                        width: charge.implicitWidth + 16
                        visible: panel.battery.ready && panel.battery.isPresent
                        Row {
                            id: charge
                            anchors.centerIn: parent
                            spacing: 5
                            Item {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 15
                                height: 8
                                Rectangle {
                                    width: 13
                                    height: 8
                                    radius: 2
                                    color: "transparent"
                                    border.color: root.colors.foreground
                                }
                                Rectangle {
                                    x: 14
                                    y: 2
                                    width: 1
                                    height: 4
                                    color: root.colors.foreground
                                }
                                Rectangle {
                                    x: 2
                                    y: 2
                                    width: Math.round(9 * panel.battery.percentage)
                                    height: 4
                                    radius: 1
                                    color: root.colors.accent
                                }
                            }
                            Caption {
                                text: (panel.battery.state === UPowerDeviceState.Charging ? "⚡ " : "")
                                    + Math.round(panel.battery.percentage * 100) + "%"
                            }
                        }
                    }

                    Capsule {
                        anchors.left: workspaces.right
                        anchors.leftMargin: 6
                        width: date.implicitWidth + 16
                        height: 34
                        Row {
                            id: date
                            anchors.centerIn: parent
                            Caption {
                                color: root.colors.bright
                                font.weight: Font.DemiBold
                                text: Qt.formatTime(clock.date, "HH:mm")
                            }
                            Caption {
                                color: root.colors.muted
                                text: Qt.formatDate(clock.date, " · ddd dd MMM")
                            }
                        }
                    }
                }
            }
        }
    }
}
