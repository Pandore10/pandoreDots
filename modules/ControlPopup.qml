import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects

PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: root.showingPopup

    WlrLayershell.keyboardFocus: root.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property Item anchorItem: null
    property int topOffset: 32

    property bool isOpen: false
    property string currentTab: "applications"
    property int animationDuration: 300

    property var mediaModule: null
    property string wallpaperDir: Quickshell.env("HOME") + "/Wallpapers"
    property var wallpapers: []
    property string currentWallpaper: ""
    property string searchQuery: ""

    readonly property bool showingPopup: root.isOpen || revealProgress > 0.01
    property real revealProgress: root.isOpen ? 1.0 : 0.0

    property var usageCounts: ({})
    readonly property string usageFilePath: Quickshell.env("XDG_STATE_HOME") ? Quickshell.env("XDG_STATE_HOME") + "/quickshell/app_usage.json" : Quickshell.env("HOME") + "/.local/state/quickshell/app_usage.json"
    readonly property var filteredApps: {
        const rawEntries = DesktopEntries.applications && DesktopEntries.applications.values ? DesktopEntries.applications.values : [];
        const query = root.searchQuery.trim().toLowerCase();
        const list = [];

        for (let i = 0; i < rawEntries.length; i++) {
            const entry = rawEntries[i];
            if (!entry || !entry.name) continue;
            if (query.length > 0) {
                const nameMatch = entry.name.toLowerCase().includes(query);
                const genericMatch = entry.genericName && entry.genericName.toLowerCase().includes(query);
                const kwMatch = Array.isArray(entry.keywords) && entry.keywords.some(k => String(k).toLowerCase().includes(query));

                if (!nameMatch && !genericMatch && !kwMatch) continue;
            }

            const key = entry.id || entry.name;
            const count = root.usageCounts && root.usageCounts[key] ? Number(root.usageCounts[key]) : 0;
            list.push({ entry: entry, count: count});
        }

        list.sort((a, b) => {
            if (b.count !== a.count) return b.count - a.count;
            return a.entry.name.localeCompare(b.entry.name);
        });

        return list;
    }
    
    Behavior on revealProgress {
        NumberAnimation {
            duration: root.animationDuration
            easing.type: Easing.OutCubic
        }
    }

    function loadUsageCounts() {
        try {
            const txt = String(usageFile.text() || "").trim();
            
            if (txt.length > 0) {
                const parsed = JSON.parse(txt);
                
                if (parsed && typeof parsed === "object") {
                    root.usageCounts = parsed;
                }
            }
        } catch (e) {
            root.usageCounts = {};
        }
    }

    function launchApp(item) {
        if (!item || !item.entry) return;
        const entry = item.entry;
        const key = item.entry.id || item.entry.name;
        const nextCounts = Object.assign({}, root.usageCounts);
        nextCounts[key] = (Number(nextCounts[key]) || 0) + 1;
        root.usageCounts = nextCounts;

        usageFile.setText(JSON.stringify(nextCounts, null, 2));
        
        if (entry.runInTerminal) {
            const term = Quickshell.env("TERMINAL") || "kitty";
            const execCmd = Array.isArray(entry.command) && entry.command.length > 0 ? entry.command.join(" ") : (entry.execString || entry.name);
            launchAppProc.command = [term, "-e", "sh", "-c", execCmd];
            launchAppProc.running = true; 
        } else {
            entry.execute();
        }

        root.isOpen = false;
    }

    onIsOpenChanged: {
        if (root.isOpen) {
            root.searchQuery = "";
            searchInput.text = "";

            if (root.currentTab === "applications") {
                focusSearchTimer.restart();
            } else {
                searchInput.focus = false;
                popup.forceActiveFocus();

                if (root.currentTab === "wallpapers" && root.wallpapers.length === 0) {
                    root.refreshWallpapers();
                }
            }
        } else {
            focusSearchTimer.stop();
            searchInput.focus = false;
            popup.focus = false;
        }
    }

    onCurrentTabChanged: {
        if (root.isOpen && root.currentTab === "applications") {
            searchInput.forceActiveFocus();
        }

        if (root.currentTab === "wallpapers" && root.wallpapers.length === 0) {
            root.refreshWallpapers();
        }
    }

    onVisibleChanged: {
        if (root.visible && root.isOpen && root.currentTab === "applications") {
            focusSearchTimer.restart();
        }
    }

    function refreshWallpapers() {
        if (!listWallpapersProc.running) {
            root.wallpapers = [];
            listWallpapersProc.running = true;
        }
    }

    function applyWallpaper(path) {
        if (!path || setWallpaperProc.running) return;

        root.currentWallpaper = path;
        setWallpaperProc.command = ["awww", "img", path, "--transition-type", "grow", "--transition-duration", "0.6"];
        setWallpaperProc.running = true;
    }

    Process {
        id: listWallpapersProc
        
        running: false
        command: ["sh", "-c", "find \"$1\" -maxdepth 2 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) | sort", "sh", root.wallpaperDir]
        stdout: SplitParser {
            onRead: data => {
                const p = String(data || "").trim();

                if (p.length > 0) {
                    const arr = root.wallpapers.slice();
                    arr.push(p);
                    root.wallpapers = arr;
                }
            }
        }
    }

    Process {
        id: setWallpaperProc
        running: false
    }

    Process {
        id: launchAppProc
        running: false
    }

    Timer {
        id: focusSearchTimer

        interval: 40
        repeat: false
        onTriggered: {
            if (root.isOpen && root.currentTab === "applications" && searchInput.enabled) {
                searchInput.forceActiveFocus();
            }
        }
    }

    FileView {
        id: usageFile

        path: root.usageFilePath
        atomicWrites: true
        onLoaded: root.loadUsageCounts()
        onLoadFailed: root.usageCounts = ({})
    }

    MouseArea {
        id: backdropArea
        anchors.fill: parent
        enabled: root.isOpen
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: root.isOpen = false;
    }

    Rectangle {
        id: popup

        anchors.top: parent.top
        anchors.topMargin: root.topOffset
        anchors.horizontalCenter: parent.horizontalCenter

        width: 720
        height: 420
        radius: 10
        color: "#000000"
        border.width: 1
        border.color: "#22ffffff"
        
        opacity: root.revealProgress
        focus: root.isOpen

        transform: Translate {
            y:  (1.0 - root.revealProgress) * -10
        }
        
        Keys.onEscapePressed: event => {
            if (root.isOpen) {
                root.isOpen = false;
                event.accepted = true;
            }
        }

        MouseArea {
            anchors.fill: parent
            z: 0
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: mouse => {
                mouse.accepted = true
                popup.forceActiveFocus();
            }
        }

        RowLayout {
            z: 1
            anchors.fill: parent
            anchors.margins: 12
            spacing: 12

            ColumnLayout {
                id: optionsColumn

                Layout.minimumWidth: 150
                Layout.preferredWidth: 150
                Layout.maximumWidth: 150
                Layout.fillHeight: true
                spacing: 6
                
                Repeater {
                    model: [
                        { id: "applications", label: "Applications" },
                        { id: "wallpapers", label: "Wallpapers" },
                        { id: "settings", label: "Settings" }
                    ]

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool active: root.currentTab === modelData.id

                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        radius: 8
                        color: active ? "#2b303c" : (tabMouse.containsMouse ? "#1a1d24" : "transparent")
                        border.width: active ? 1 : 0
                        border.color: "#38ffffff"

                        Behavior on color {
                            ColorAnimation { duration: 150 }
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: active ? "#ffffff" : "#b8beca"
                            font.pixelSize: 13
                            font.bold: active
                        }

                        MouseArea {
                            id: tabMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.currentTab = modelData.id
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }

            Rectangle {
                Layout.fillHeight: true
                width: 1
                color: "#1affffff"
            }

            StackLayout {
                id: tabStack

                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: root.currentTab === "applications" ? 0 : (root.currentTab === "wallpapers" ? 1 : 2)

                //Applications
                ColumnLayout {
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 8
                        color: "#151820"
                        border.width: 1
                        border.color: searchInput.activeFocus ? "#66ffffff" : "#22ffffff"

                        TextInput {
                            id: searchInput

                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            verticalAlignment: TextInput.AlignVCenter
                            color: "#ffffff"
                            font.pixelSize: 13
                            clip: true
                            
                            focus: root.isOpen && root.currentTab === "applications"
                            activeFocusOnTab: true

                            onTextChanged: root.searchQuery = text
                            onAccepted: {
                                if (root.filteredApps.length > 0) {
                                    root.launchApp(root.filteredApps[0]);
                                }
                            }

                            Text  {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                text: "Buscar aplicativo..."
                                color: "#6e7687"
                                font.pixelSize: 13
                                visible: searchInput.text.length === 0
                            }
                        }
                    }

                    Flickable {
                        id: appsFlick

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        contentWidth: width
                        contentHeight: appsGrid.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Grid {
                            id: appsGrid

                            width: appsFlick.width
                            columns: 5
                            columnSpacing: 8
                            rowSpacing: 8

                            Repeater {
                                model: root.filteredApps

                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property string iconSource: {
                                        if (!modelData || !modelData.entry || !modelData.entry.icon) return "";
                                        const raw = (Quickshell.iconPath(modelData.entry.icon, true) || "").trim();
                                        if (!raw) return "";
                                        if (raw.startsWith("file://") || raw.startsWith("image://")) return raw;
                                        if (raw.startsWith("/")) return "file://" + raw;
                                        return "";
                                    }

                                    width: (appsGrid.width -  appsGrid.columnSpacing * 4) / 5
                                    height: 72
                                    radius: 8
                                    color: appTileMouse.containsMouse ? "#232834" : "#151820"
                                    border.width: appTileMouse.containsMouse ? 1 : 0;
                                    border.color: "#33ffffff"

                                    Behavior on color {
                                        ColorAnimation { duration: 140 }
                                    }

                                    Column {
                                        anchors.centerIn: parent
                                        anchors.leftMargin: 6
                                        anchors.rightMargin: 6
                                        spacing: 4
                                        width: parent.width - 12

                                        Image {
                                            width: 26
                                            height: 26
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            source: iconSource
                                            visible: status === Image.Ready
                                            sourceSize.width: 32
                                            sourceSize.height: 32
                                            smooth: true
                                        }

                                        Rectangle {
                                            width: 26
                                            height: 26
                                            radius: 7
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            color: "#2d3342"
                                            visible: !iconSource || appTileMouse.containsMouse && false ? false : (parent.children[0].status !== Image.Ready)

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData && modelData.entry && modelData.entry.name ? modelData.entry.name.charAt(0).toUpperCase() : "?"
                                                color: "#ffffff"
                                                font.pixelSize: 12
                                                font.bold: true
                                            } 
                                        }

                                        Text {
                                            width: parent.width
                                            horizontalAlignment: Text.AlignHCenter
                                            text: modelData && modelData.entry ? modelData.entry.name : ""
                                            color: "#d6dbe5"
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                        }
                                    }

                                    MouseArea {
                                        id: appTileMouse

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.launchApp(modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                Flickable {
                    id: wallFlick

                    contentWidth: wallGrid.implicitWidth
                    contentHeight: height
                    clip: true
                    flickableDirection: Flickable.HorizontalFlick
                    boundsBehavior: Flickable.StopAtBounds

                    WheelHandler {
                        onWheel: event => {
                            const delta = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y) ? event.angleDelta.x : event.angleDelta.y;
                            wallFlick.contentX = Math.max(0, Math.min(Math.max(0, wallFlick.contentWidth - wallFlick.width), wallFlick.contentX - delta));
                        }
                    }

                    Grid {
                        id: wallGrid

                        height: wallFlick.height
                        rows: 2
                        flow: Grid.TopToBottom
                        columnSpacing: 10
                        rowSpacing: 10

                        Repeater {
                            model: root.wallpapers.length > 0 ? root.wallpapers : ["", "", "", "", "", ""]
                            
                            delegate: Rectangle {
                                id: imageRoot

                                required property var modelData
                                width: height * 1.778
                                height: (wallGrid.height - wallGrid.rowSpacing) / 2
                                radius: 8
                                color: "#151820"
                                clip: true

                                readonly property bool isSelected: typeof modelData === "string" && modelData.length > 0 && root.currentWallpaper === modelData

                                MultiEffect {
                                    z: 1
                                    source: image
                                    anchors.fill: parent
                                    maskEnabled: true
                                    maskSource: mask

                                    anchors.margins: 2
                                }

                                Image {
                                    id: image
                                    
                                    source: typeof modelData === "string" && modelData.length > 0 ? "file://" + modelData : ""
                                    visible: false

                                    width: imageRoot.width
                                    height: imageRoot.height

                                    smooth: true
                                    fillMode: Image.PreserveAspectCrop
                                }

                                Item {
                                    id: mask

                                    anchors.fill: image
                                    layer.enabled: true
                                    visible: false

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 8
                                    }
                                }

                                Rectangle {
                                    z: 2
                                    
                                    anchors.fill: parent
                                    radius: 8
                                    color: imageMouseArea.containsMouse ? "#22ffffff" : "#00ffffff"
                                    border.width: imageRoot.isSelected ? 2 : 1
                                    border.color: imageRoot.isSelected ? "#ffffff" : "#22ffffff"
                                    
                                    Behavior on color {
                                        ColorAnimation {
                                            duration: 220
                                        }
                                    }

                                    Behavior on border.color {
                                        ColorAnimation {
                                            duration: 220
                                        }
                                    }
                                }

                                MouseArea {
                                    id: imageMouseArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (typeof modelData === "string" && modelData.length > 0) {
                                            root.applyWallpaper(modelData);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Flickable {
                    id: settingsFlick

                    contentWidth: width
                    contentHeight: settingsCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: settingsCol

                        width: settingsFlick.width
                        spacing: 12

                        Text {
                            text: "Mídia (MediaStatus)"
                            color: "#ffffff"
                            font.pixelSize: 13
                            font.bold: true
                        }

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Limite de caracteres (maxDisplayLength)"
                                color: "#b8beca"
                                font.pixelSize: 12
                                Layout.fillWidth: true
                            }

                            SpinBox {
                                from: 10
                                to: 80
                                value: root.mediaModule ? root.mediaModule.maxDisplayLength : 32
                                onValueModified: {
                                    if (root.mediaModule) root.mediaModule.maxDisplayLength = value;
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Largura do marquee (px)"
                                color: "#b8beca"
                                font.pixelSize: 12
                                Layout.fillWidth: true
                            }

                            SpinBox {
                                from: 80
                                to: 500
                                stepSize: 10
                                value: root.mediaModule ? root.mediaModule.marqueeWidth: 220
                                onValueModified: {
                                    if (root.mediaModule) root.mediaModule.marqueeWidth = value;
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Duração do marquee (ms)"
                                color: "#b8beca"
                                font.pixelSize: 12
                                Layout.fillWidth: true
                            }

                            SpinBox {
                                from: 1500
                                to: 12000
                                stepSize: 500
                                value: root.mediaModule ? root.mediaModule.marqueeScrollDuration : 4500
                                onValueModified: {
                                    if (root.mediaModule) root.mediaModule.marqueeScrollDuration = value;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}   