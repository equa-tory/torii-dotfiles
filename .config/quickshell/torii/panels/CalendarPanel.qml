import qs
import qs.widgets
import qs.services
import Quickshell
import QtQuick

// Month calendar, Monday first. Arrows move the day, Page Up/Down the month, Home goes to today.
// Events come from torii-calendar (local .ics files, kept in step with iCloud when it is connected): a dot under a day,
// the selected day's events under the grid. "a" adds one: "14:30 Dentist" (a time is optional), Enter saves.
// Tab walks into the day's events (Up/Down choose, "d" or Delete removes the chosen one, Tab or Esc leaves).
Item {
    id: root

    property var evs: ({})
    property bool adding: false
    property int evSel: -1               // chosen event of the day, -1 = moving over the days
    property date today: new Date()
    property date cursor: new Date(today.getFullYear(), today.getMonth(), today.getDate())

    readonly property real cellW: 46
    readonly property real cellH: 34
    readonly property date first: new Date(cursor.getFullYear(), cursor.getMonth(), 1)
    readonly property int lead: (first.getDay() + 6) % 7                 // blanks before the 1st, Monday first
    readonly property int days: new Date(cursor.getFullYear(), cursor.getMonth() + 1, 0).getDate()
    readonly property int weeks: Math.ceil((lead + days) / 7)

    implicitWidth: 7 * cellW + 36
    readonly property string selKey: key(cursor.getFullYear(), cursor.getMonth(), cursor.getDate())
    readonly property var selEvents: evs[selKey] || []
    readonly property int listRows: Math.min(5, selEvents.length) + 1
    implicitHeight: 78 + weeks * cellH + 14 + 12 + listRows * 24

    opacity: 0
    focus: true
    Component.onCompleted: { opacity = 1; forceActiveFocus(); loadMonth(); }
    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Behavior on implicitHeight { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    function go(days) { cursor = new Date(cursor.getFullYear(), cursor.getMonth(), cursor.getDate() + days); }
    function month(d) {
        const day = Math.min(cursor.getDate(), new Date(cursor.getFullYear(), cursor.getMonth() + d + 1, 0).getDate());
        cursor = new Date(cursor.getFullYear(), cursor.getMonth() + d, day);
    }
    function key(y, m, d) { return y + "-" + String(m + 1).padStart(2, "0") + "-" + String(d).padStart(2, "0"); }

    Keys.onLeftPressed: go(-1)
    Keys.onRightPressed: go(1)
    Keys.onUpPressed: { if (evSel >= 0) evSel = Math.max(0, evSel - 1); else go(-7); }
    Keys.onDownPressed: { if (evSel >= 0) evSel = Math.min(Math.min(5, selEvents.length) - 1, evSel + 1); else go(7); }
    Keys.onPressed: event => {
        if (event.text === "a" || event.text === "+") { adding = true; evSel = -1; event.accepted = true; }
        else if (event.key === Qt.Key_Tab) { evSel = evSel >= 0 || selEvents.length === 0 ? -1 : 0; event.accepted = true; }
        else if ((event.key === Qt.Key_Delete || event.text === "d") && evSel >= 0) { removeSelected(); event.accepted = true; }
        else if (event.key === Qt.Key_PageUp) { month(-1); event.accepted = true; }
        else if (event.key === Qt.Key_PageDown) { month(1); event.accepted = true; }
        else if (event.key === Qt.Key_Home) { cursor = new Date(today.getFullYear(), today.getMonth(), today.getDate()); event.accepted = true; }
    }
    Keys.onEscapePressed: { if (evSel >= 0) evSel = -1; else Panels.close(); }
    onCursorChanged: evSel = -1

    readonly property string bin: Config.home + "/.config/torii/bin/torii-calendar"
    readonly property string ym: cursor.getFullYear() + "-" + String(cursor.getMonth() + 1).padStart(2, "0")
    // set the command and run it in one go: the binding to `ym` may not have caught up when the change signal fires
    function loadMonth() { fm.command = [root.bin, "month", root.ym]; fm.refresh(); }
    onYmChanged: loadMonth()
    JsonFetch {
        id: fm
        onDataChanged: if (data && data.days) root.evs = data.days
    }
    Timer { id: later; interval: 900; onTriggered: root.loadMonth() }

    function removeSelected() {
        const e = selEvents[evSel];
        if (!e || !e.file) return;
        Quickshell.execDetached([bin, "delete", e.file]);
        // gone from the list at once; the next fetch confirms
        const copy = Object.assign({}, evs);
        copy[selKey] = selEvents.filter((x, i) => i !== evSel);
        evs = copy;
        evSel = Math.min(evSel, copy[selKey].length - 1);
        later.restart();
    }

    function addEvent(text) {
        const m = text.trim().match(/^(\d{1,2}:\d{2})\s+(.+)$/);
        const args = m ? [m[2], root.selKey, m[1].padStart(5, "0")] : [text.trim(), root.selKey];
        if (args[0] === "") return;
        Quickshell.execDetached([bin, "add"].concat(args));
        later.restart();
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => root.month(wheel.angleDelta.y > 0 ? -1 : 1)
    }

    Item {
        id: head
        x: 18; y: 2
        width: parent.width - 36
        height: 34
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.locale().monthName(root.cursor.getMonth()) + " " + root.cursor.getFullYear()
            font.pixelSize: Config.font.size + 3
        }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 4
            Repeater {
                model: [{ g: "‹", d: -1 }, { g: "›", d: 1 }]
                Rectangle {
                    width: 28; height: 26; radius: 8
                    color: ma.containsMouse ? Theme.surface2 : "transparent"
                    Label { anchors.centerIn: parent; text: modelData.g; color: Theme.fgDim; font.pixelSize: Config.font.size + 4 }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.month(modelData.d) }
                }
            }
        }
    }

    Row {
        x: 18; y: 40
        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Label {
                width: root.cellW
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: index >= 5 ? Theme.muted : Theme.subtle
                font.pixelSize: Config.font.size - 2
            }
        }
    }

    Grid {
        x: 18; y: 66
        columns: 7
        Repeater {
            model: root.weeks * 7
            Item {
                readonly property int day: index - root.lead + 1
                readonly property bool inMonth: day >= 1 && day <= root.days
                readonly property bool isToday: inMonth && root.today.getFullYear() === root.cursor.getFullYear()
                    && root.today.getMonth() === root.cursor.getMonth() && root.today.getDate() === day
                readonly property bool sel: inMonth && day === root.cursor.getDate()
                width: root.cellW
                height: root.cellH

                Rectangle {
                    anchors.centerIn: parent
                    width: 32; height: 28; radius: 9
                    visible: parent.inMonth
                    color: parent.sel ? Theme.surface2 : "transparent"
                    border.width: parent.isToday ? 1.5 : 0
                    border.color: Theme.accent
                }
                Label {
                    anchors.centerIn: parent
                    visible: parent.inMonth
                    text: parent.day
                    color: parent.isToday ? Theme.accent : (index % 7 >= 5 ? Theme.fgDim : Theme.fg)
                }
                Rectangle {
                    visible: parent.inMonth && (root.evs[root.key(root.cursor.getFullYear(), root.cursor.getMonth(), parent.day)] || []).length > 0
                    width: 4; height: 4; radius: 2
                    color: Theme.accent
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: parent.inMonth
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cursor = new Date(root.cursor.getFullYear(), root.cursor.getMonth(), parent.day)
                }
            }
        }
    }

    // the selected day's events, then the add row
    Column {
        x: 18
        y: 66 + root.weeks * root.cellH + 12
        width: parent.width - 36
        spacing: 4
        Repeater {
            model: root.selEvents.slice(0, 5)
            Row {
                id: eventRow
                width: parent.width
                spacing: 10
                Rectangle { visible: index === root.evSel; width: 3; height: 14; radius: 1.5; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                Label {
                    id: eventTime
                    width: Math.max(48, implicitWidth)
                    text: modelData.allDay ? "all day" : modelData.start + (modelData.end ? "-" + modelData.end : "")
                    color: Theme.accent
                    font.pixelSize: Config.font.size - 1
                }
                Label { width: eventRow.width - eventTime.width - eventRow.spacing - (index === root.evSel ? 13 : 0); text: modelData.title; elide: Text.ElideRight; font.pixelSize: Config.font.size - 1 }
            }
        }
        Item {
            width: parent.width
            height: 20
            Label {
                visible: !root.adding
                text: root.evSel >= 0 ? "d: delete this event  ·  Esc: back"
                    : root.selEvents.length === 0 ? "Nothing planned  ·  a: add" : "a: add  ·  Tab: choose / delete"
                color: Theme.muted
                font.pixelSize: Config.font.size - 2
            }
            TextInput {
                id: addInput
                anchors.fill: parent
                visible: root.adding
                color: Theme.fg
                selectionColor: Theme.accent
                font.pixelSize: Config.font.size - 1
                clip: true
                onVisibleChanged: if (visible) { text = ""; forceActiveFocus(); }
                Keys.onReturnPressed: { root.addEvent(text); root.adding = false; root.forceActiveFocus(); }
                Keys.onEscapePressed: { root.adding = false; root.forceActiveFocus(); }
                Label { visible: addInput.text === ""; text: "14:30 Dentist"; color: Theme.muted; font: addInput.font }
            }
        }
    }
}
