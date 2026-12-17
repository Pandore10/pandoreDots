import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property color activeColor: "#ffffff"
    property color activeHoverColor: "#BBffffff"
    property color inactiveColor: "#797979"
    property color inactiveHoverColor: "#BB797979"
    property color textColor: "#797979"
    property color dimTextColor: "#000000"

    property int pillHeight: 20

    property string outputName: ""
    property var allWorkspaces: []
    property var workspaces: []

    implicitHeight: row.implicitHeight
    implicitWidth: row.implicitWidth

    onOutputNameChanged: rebuildFilteredWorkspaces()

    function rebuildFilteredWorkspaces() {
        const list = Array.isArray(root.allWorkspaces) ? root.allWorkspaces : [];

        const filtered = root.outputName ? list.filter(ws => ws.output === root.outputName) : list;
        const sorted = filtered.slice().sort((a, b) => {
            const ka = a.idx !== undefined ? a.idx : (a.id ?? 0);
            const kb = b.idx !== undefined ? b.idx : (b.id ?? 0);
            return ka - kb;
        });

        root.workspaces = sorted;
        syncModel(sorted);
    }

    function focusWorkspace(workspace) {
        if (!workspace) return;

        const target = workspace.idx !== undefined ? workspace.idx : workspace.id;
        if (target === undefined) return;

        Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(target)]);
    }

    function applyWorkspacesList(list) {
        if (!Array.isArray(list)) return;
        
        root.allWorkspaces = list.slice();
        rebuildFilteredWorkspaces();
    }

    function handleEventLine(line) {
        const trimmed = line.trim();

        if (!trimmed) return;

        let ev;
        try {
            ev = JSON.parse(trimmed);
        } catch (e) {
            return;
        }

        if (ev.WorkspacesChanged && ev.WorkspacesChanged.workspaces) {
            applyWorkspacesList(ev.WorkspacesChanged.workspaces);
        } else if (ev.WorkspaceActivated) {
            const { id, focused } = ev.WorkspaceActivated;
            const activatedWs = root.allWorkspaces.find(w => w.id === id);
            const targetOutput = activatedWs ? activatedWs.output : undefined;

            root.allWorkspaces = root.allWorkspaces.map(ws => {
                const isTarget = ws.id === id;
                const sameOutput = targetOutput !== undefined && ws.output === targetOutput;

                return Object.assign({}, ws, {
                    is_active: sameOutput ? isTarget : (isTarget ? true : ws.is_active),
                    is_focused: focused ? isTarget : ws.is_focused
                });
            });

            rebuildFilteredWorkspaces();
        }
    }

    // Snapshot inicial para popular imediatamente
    Process {
        id: initialFetch
        command: ["niri", "msg", "--json", "workspaces"]
        running: true

        stdout: SplitParser {
            id: initialParser
            property string buffer: ""
            onRead: data => buffer += data
        }

        onExited: (code, status) => {
            if (code === 0 && initialParser.buffer.trim()) {
                try {
                    applyWorkspacesList(JSON.parse(initialParser.buffer));
                } catch (e) {}
            }
        }
    }

    // Stream continuo de eventos do niri
    Process {
        id: eventStream
        command: ["niri", "msg", "--json", "event-stream"]
        running: true

        stdout: SplitParser {
            onRead: data => root.handleEventLine(data)
        }
    }

    ListModel {
        id: workspacesModel
    }

    function syncModel(sortedList) {

        while (workspacesModel.count > sortedList.length) {
            workspacesModel.remove(workspacesModel.count - 1);
        }

        for (let i = 0; i < sortedList.length; i++) {
            const ws = sortedList[i];
            const itemData = {
                wsId: ws.id,
                wsIdx: ws.idx !== undefined ? ws.idx : -1,
                wsName: ws.name ? String(ws.name) : "",
                isFocused: Boolean(ws.is_focused),
                isActive: Boolean(ws.is_active)
            };

            if (i < workspacesModel.count) {
                workspacesModel.set(i, itemData);
            } else {
                workspacesModel.append(itemData);
            }
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: workspacesModel

            delegate: Rectangle {
                id: workspacePill

                // Em ListModel, as roles (isFocused, isActive, wsId, wsIdx) viram propriedades diretas do delegate
                readonly property bool focusedState: Boolean(model.isFocused)
                readonly property bool activeState: Boolean(model.isActive)
                readonly property bool hovered: workspacePillMouseArea.containsMouse

                implicitHeight: root.pillHeight
                Layout.preferredHeight: root.pillHeight
                Layout.preferredWidth: focusedState ? 10 : 8
                implicitWidth: Layout.preferredWidth
                radius: height / 2

                color: focusedState ? hovered ? root.activeHoverColor : root.activeColor : hovered ? root.inactiveHoverColor : root.inactiveColor

                Behavior on Layout.preferredWidth {
                    NumberAnimation {
                        duration: 220
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: 220
                        easing.type: Easing.OutCubic
                    }
                }

                MouseArea {
                    id: workspacePillMouseArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const target = model.wsIdx >= 0 ? model.wsIdx : model.wsId;
                        if (target !== undefined && target >= 0) {
                            Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(target)]);
                        }
                    }
                }
            }
        }
    }
}