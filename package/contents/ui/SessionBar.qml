/*
 * SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.sessions as Sessions
import org.kde.coreaddons 1.0 as KCoreAddons
import org.kde.plasma.plasma5support as Plasma5Support
import './Components'

// User, lock and shutdown, in the bottom left corner as in the Windows 10 start menu.
Item {
    id: root
    signal toggle
    // Icon name to icon file, from the search index.
    property var iconPaths: ({})
    implicitHeight: row.implicitHeight
    implicitWidth: row.implicitWidth

    Sessions.SessionManagement {
        id: sm
    }

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: source => disconnectSource(source)
    }

    // Upstream started a new session here (switch user). Logging in as the
    // same user again then starts a second Plasma session, which fights the
    // first over the per-user services and hangs the desktop.
    function openAccountSettings() {
        executable.connectSource("systemsettings kcm_users")
        root.toggle()
    }

    KCoreAddons.KUser {
        id: userInfo
    }

    RowLayout {
        id: row
        spacing: Kirigami.Units.mediumSpacing

        Rectangle {
            visible:plasmoid.configuration.displayUserInfo

            activeFocusOnTab: true

            color: mouseArea.containsMouse || activeFocus? Kirigami.Theme.highlightColor :Kirigami.Theme.backgroundColor
            Layout.preferredWidth: userIcon.width + userLabel.width + Kirigami.Units.mediumSpacing * 4
            Layout.preferredHeight: userIcon.height + Kirigami.Units.mediumSpacing * 2
            radius: height


            // A round picture, or initials without one. Not Kirigami's Avatar:
            // its "user" icon placeholder searched the icon theme on disk
            // while the menu's first frame was prepared.
            Rectangle {
                id: userIcon

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Kirigami.Units.mediumSpacing
                height: Kirigami.Units.gridUnit * 2
                width: height
                radius: height / 2
                color: Kirigami.Theme.alternateBackgroundColor

                Text {
                    anchors.centerIn: parent
                    visible: picture.status !== Image.Ready
                    text: (plasmoid.configuration.userInfoStyle == 0 ? userInfo.fullName : userInfo.loginName)
                        .split(" ").filter(word => word !== "").slice(0, 2).map(word => word[0].toUpperCase()).join("")
                    color: Kirigami.Theme.textColor
                    font.pixelSize: userIcon.height * 0.4
                }

                // Rounded by ShadowedTexture reading the image directly: a
                // layer would render it offscreen on the first open.
                Image {
                    id: picture
                    anchors.fill: parent
                    visible: false
                    source: userInfo.faceIconUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
                }
                Kirigami.ShadowedTexture {
                    anchors.fill: parent
                    visible: picture.status === Image.Ready
                    radius: userIcon.radius
                    color: "transparent"
                    source: picture
                }
            }
            Label {
                id: userLabel
                text: userInfo.fullName
                anchors.left: userIcon.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Kirigami.Units.mediumSpacing

                color: mouseArea.containsMouse ? Kirigami.Theme.highlightedTextColor :Kirigami.Theme.textColor
            }

            MouseArea {
                id: mouseArea
                hoverEnabled: true
                anchors.fill: parent
                onClicked: root.openAccountSettings()
            }

            Keys.onReturnPressed: root.openAccountSettings()
        }
        ToolbarButton {
            id: lockIcon
            visible:plasmoid.configuration.showLockButton
            source: "lock"
            iconPaths: root.iconPaths
            hint: "Lock Screen"
            onActivated: {
                sm.lock();
                root.toggle();
            }
        }
        ToolbarButton {
            id: shutdownIcon
            visible:plasmoid.configuration.showLogoutButton
            hint: "Shutdown / Restart"
            source: "system-shutdown"
            iconPaths: root.iconPaths
            onActivated: {
                sm.requestLogoutPrompt();
                root.toggle();
            }
        }
    }
}
