/*
 * SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
 * SPDX-License-Identifier: LGPL-2.1-or-later
 */

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.components 1.0 as KirigamiComponents
import org.kde.plasma.private.sessions as Sessions
import org.kde.coreaddons 1.0 as KCoreAddons
import './Components'

// User, lock and shutdown, in the bottom left corner as in the Windows 10 start menu.
Item {
    id: root
    signal toggle
    implicitHeight: row.implicitHeight
    implicitWidth: row.implicitWidth

    Sessions.SessionManagement {
        id: sm
    }

    Sessions.SessionsModel {
        id: sessionsModel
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


            KirigamiComponents.Avatar {
                id: userIcon

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Kirigami.Units.mediumSpacing
                height: Kirigami.Units.gridUnit * 2
                width: height

                name: plasmoid.configuration.userInfoStyle == 0 ? userInfo.fullName : userInfo.loginName
                source: userInfo.faceIconUrl.toString()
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
                onClicked: sessionsModel.startNewSession(sessionsModel.shouldLock)
            }

            Keys.onReturnPressed: sessionsModel.startNewSession(sessionsModel.shouldLock)
        }
        ToolbarButton {
            id: lockIcon
            visible:plasmoid.configuration.showLockButton
            source: "lock"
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
            onActivated: {
                sm.requestLogoutPrompt();
                root.toggle();
            }
        }
    }
}
