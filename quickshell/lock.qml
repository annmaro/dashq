//@ pragma Env QT_WAYLAND_DISABLE_WINDOWDECORATION=1
//@ pragma Env QSG_RENDER_LOOP=threaded
//@ pragma UseQApplication
//@ pragma AppId dev.dashq.lock

import QtQuick
import Quickshell
import "components"

ShellRoot {
    id: root

    LockScreen {
        id: lockScreen
        property bool wasLocked: false

        Component.onCompleted: {
            lock();
        }

        onLockedChanged: {
            if (locked) {
                wasLocked = true;
            } else if (wasLocked) {
                Qt.quit();
            }
        }
    }
}
