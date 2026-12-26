import QtQuick
import QtCore
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: win
    visible: true
    width: 1180
    height: 740
    minimumWidth: 850
    minimumHeight: 540
    title: "Endpoints Tester"
    Settings { id: preferences; property bool night: false }
    FontLoader { id: bootstrap; source: "assets/bootstrap-icons.ttf" }
    readonly property bool dark: preferences.night
    readonly property color surface: dark ? "#1c1c1c" : "#ffffff"
    readonly property color input: dark ? "#181818" : "#fafbfd"
    readonly property color hover: dark ? "#2e2e2e" : "#edf1f7"
    readonly property color tint: dark ? "#2e2e2e" : "#e7eeff"
    readonly property color positive: dark ? "#65dcb0" : "#08795a"
    readonly property color negative: dark ? "#ff8e9d" : "#c33549"
    color: dark ? "#181818" : "#f1f4f8"
    palette.base: input
    palette.window: surface
    palette.button: surface
    palette.buttonText: ink
    palette.placeholderText: muted
    palette.highlightedText: "white"
    font.family: "Segoe UI"
    font.pixelSize: 14
    palette.text: ink
    palette.windowText: ink
    palette.highlight: "#3459ce"
    readonly property color ink: dark ? "#e5ebf5" : "#19283e"
    readonly property color muted: dark ? "#a4b4ce" : "#63738a"
    readonly property color accent: dark ? "#95b6ff" : "#3459ce"
    readonly property color line: dark ? "#2e2e2e" : "#dce3ed"
    readonly property var methods: "GET POST PUT PATCH DELETE HEAD OPTIONS QUERY TRACE CONNECT ACL BASELINE-CONTROL BIND CHECKIN CHECKOUT COPY LABEL LINK LOCK MERGE MKACTIVITY MKCALENDAR MKCOL MKREDIRECTREF MKWORKSPACE MOVE ORDERPATCH PROPFIND PROPPATCH REBIND REPORT SEARCH UNBIND UNCHECKOUT UNLINK UNLOCK UPDATE UPDATEREDIRECTREF VERSION-CONTROL".split(" ")
    property bool busy: false
    property int code: -1
    property string status: ""
    property string meta: ""
    property string raw: ""
    property string formatted: ""
    property string responseHeaders: ""
    property bool showHeaders: false
    property bool showRaw: false
    property bool editHeaders: true

    ListModel { id: history }

    function resetResult() {
        code = -1
        status = meta = raw = formatted = responseHeaders = ""
        showHeaders = showRaw = false
    }
    function submit() {
        if (busy) return
        resetResult()
        client.send(verb.text, address.text, headers.text, body.text, targetField.text, timeout.value)
    }
    Connections {
        target: client
        function onStarted() {
            busy = true
            history.insert(0, {method: verb.text, url: address.text, fields: headers.text,
                               payload: body.text, destination: targetField.text, result: 0})
            if (history.count > 40) history.remove(40)
        }
        function onCompleted(number, message, fields, data, ms, bytes) {
            if (busy) history.setProperty(0, "result", number)
            busy = false
            code = number
            status = (number ? number + " " : "") + message
            meta = ms + " мс   ·   " + bytes + " Б"
            raw = data
            formatted = client.pretty(data)
            responseHeaders = fields
        }
    }
    Shortcut { sequence: "Ctrl+Return"; onActivated: submit() }
    Shortcut { sequence: "Escape"; enabled: busy; onActivated: client.cancel() }
    Shortcut { sequence: "Ctrl+L"; onActivated: { address.forceActiveFocus(); address.selectAll() } }

    component ActionButton: Button {
        id: btn
        property string glyph
        property bool primary: false
        property bool selected: false
        implicitHeight: 34
        leftPadding: win.width < 950 ? 8 : 13
        rightPadding: win.width < 950 ? 8 : 13
        opacity: enabled ? 1 : 0.45
        readonly property color foreground: primary ? "white" : selected ? accent : muted
        contentItem: Item {
            implicitWidth: caption.implicitWidth
            implicitHeight: caption.implicitHeight
            Row {
                id: caption
                anchors.centerIn: parent
                spacing: 7
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: text.length > 0
                    text: btn.glyph
                    font.family: bootstrap.name
                    font.pixelSize: 16
                    color: btn.foreground
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: text.length > 0
                    text: btn.text
                    font.weight: Font.DemiBold
                    font.pixelSize: 14
                    color: btn.foreground
                }
            }
        }
        background: Rectangle {
            radius: 7
            color: btn.primary ? (btn.hovered ? "#2547b7" : "#3459ce")
                : btn.selected || btn.down ? tint : btn.hovered ? win.hover : "transparent"
            border.color: btn.visualFocus ? accent : "transparent"
        }
    }
    component Field: TextField {
        id: field
        implicitHeight: 42
        leftPadding: 12
        selectByMouse: true
        background: Rectangle {
            radius: 7
            color: input
            border.color: field.activeFocus ? accent : line
        }
    }
    component Card: Rectangle {
        color: surface
        radius: 12
        border.color: line
        Layout.fillWidth: true
    }
    component Editor: TextArea {
        font.family: "Consolas"
        font.pixelSize: 15
        padding: 16
        color: ink
        placeholderTextColor: muted
        wrapMode: TextEdit.Wrap
        textFormat: TextEdit.PlainText
        selectByMouse: true
        background: null
        Keys.onTabPressed: if (!readOnly) insert(cursorPosition, "    ")
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 14
        RowLayout {
            spacing: 10
            Image { source: "assets/endpoint.svg"; sourceSize.width: 38; sourceSize.height: 38 }
            Label { text: "Endpoints Tester"; font.pixelSize: 21; font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }
            ActionButton {
                glyph: "\uf64d"
                text: "Новый запрос"
                enabled: !busy
                onClicked: {
                    resetResult()
                    verb.text = "GET"
                    address.clear()
                    headers.clear()
                    body.clear()
                    targetField.clear()
                    editHeaders = true
                    address.forceActiveFocus()
                }
            }
            ActionButton {
                glyph: "\uf292"
                text: "История  " + history.count
                selected: drawer.opened
                onClicked: drawer.open()
            }
            ActionButton {
                glyph: dark ? "\uf5a1" : "\uf496"
                Accessible.name: dark ? "Светлая тема" : "Тёмная тема"
                ToolTip.visible: hovered
                ToolTip.text: Accessible.name
                onClicked: preferences.night = !dark
            }
        }
        Card {
            implicitHeight: options.implicitHeight + 28
            ColumnLayout {
                id: options
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10
                RowLayout {
                    spacing: 10
                    Field {
                        id: verb
                        Layout.preferredWidth: Math.max(136, Math.min(230, contentWidth + 56))
                        text: "GET"
                        font.bold: true
                        color: accent
                        rightPadding: 38
                        placeholderText: "Метод"
                        ActionButton {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            glyph: "\uf282"
                            width: 36
                            Accessible.name: "Методы HTTP"
                            onClicked: choices.open()
                        }
                        Popup {
                            id: choices
                            y: verb.height + 4
                            width: 230
                            height: Math.min(370, win.height - 185)
                            padding: 5
                            background: Rectangle { radius: 8; color: surface; border.color: line }
                            contentItem: ListView {
                                clip: true
                                model: methods
                                ScrollBar.vertical: ScrollBar {}
                                delegate: ItemDelegate {
                                    required property string modelData
                                    width: ListView.view.width
                                    height: 36
                                    id: methodRow
                                    highlighted: verb.text === modelData
                                    background: Rectangle {
                                        radius: 6
                                        color: methodRow.highlighted ? tint : methodRow.hovered ? win.hover : "transparent"
                                    }
                                    contentItem: RowLayout {
                                        Label {
                                            text: methodRow.modelData
                                            font.weight: Font.DemiBold
                                            color: methodRow.highlighted ? accent : ink
                                            Layout.fillWidth: true
                                        }
                                        Label {
                                            text: "\uf633"
                                            font.family: bootstrap.name
                                            visible: methodRow.highlighted
                                            color: accent
                                        }
                                    }
                                    onClicked: { verb.text = modelData; choices.close() }
                                }
                            }
                        }
                    }
                    Field {
                        id: address
                        Layout.fillWidth: true
                        text: "http://localhost:8080/api"
                        placeholderText: verb.text === "CONNECT" ? "URL прокси" : "https://example.com/api"
                        onAccepted: submit()
                    }
                    ActionButton {
                        primary: true
                        implicitHeight: 42
                        implicitWidth: 145
                        glyph: busy ? "\uf592" : "\uf6c0"
                        text: busy ? "Отменить" : "Отправить"
                        onClicked: busy ? client.cancel() : submit()
                        ToolTip.visible: hovered
                        ToolTip.text: busy ? "Esc" : "Ctrl + Enter"
                    }
                }
                Field {
                    id: targetField
                    visible: verb.text === "CONNECT"
                    Layout.fillWidth: true
                    placeholderText: "Цель туннеля, например example.com:443"
                }
            }
        }
        RowLayout {
            spacing: 14
            Layout.fillHeight: true
            Card {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    RowLayout {
                        Layout.margins: 12
                        ActionButton { text: "Заголовки"; selected: editHeaders; onClicked: editHeaders = true }
                        ActionButton { text: "Тело"; selected: !editHeaders; onClicked: editHeaders = false }
                        Item { Layout.fillWidth: true }
                        ActionButton {
                            glyph: editHeaders ? "\uf64d" : "\uf1c9"
                            text: editHeaders ? "Строка" : "Формат JSON"
                            onClicked: {
                                if (editHeaders) {
                                    headers.forceActiveFocus()
                                    headers.insert(headers.length, (headers.length ? "\n" : "") + ": ")
                                    headers.cursorPosition = headers.length - 2
                                } else body.text = client.pretty(body.text)
                            }
                        }
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: line }
                    StackLayout {
                        currentIndex: editHeaders ? 0 : 1
                        Layout.fillHeight: true
                        ScrollView {
                            clip: true
                            Editor {
                                id: headers
                                placeholderText: "Имя: значение\n\nAccept: application/json\nAuthorization: Bearer …"
                            }
                        }
                        ScrollView {
                            clip: true
                            Editor { id: body; objectName: "jsonEditor"; placeholderText: "Введите JSON или текст" }
                        }
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: line }
                    RowLayout {
                        Layout.margins: 12
                        Label { text: "Тайм-аут, с"; color: muted }
                        SpinBox {
                            id: timeout
                            from: 1; to: 300; value: 15
                            editable: true
                            implicitWidth: 112
                            implicitHeight: 34
                            leftPadding: 32
                            rightPadding: 32
                            background: Rectangle {
                                color: input
                                radius: 7
                                border.color: timeout.activeFocus ? accent : line
                            }
                            contentItem: TextInput {
                                text: timeout.displayText
                                color: ink
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                validator: timeout.validator
                                selectByMouse: true
                            }
                            component Step: Rectangle {
                                property string sign
                                property bool over
                                width: 30; height: 30; y: 2; radius: 6
                                color: over ? tint : "transparent"
                                Label {
                                    anchors.centerIn: parent
                                    font.family: bootstrap.name
                                    text: parent.sign
                                    color: accent
                                }
                            }
                            down.indicator: Step { x: 2; sign: "\uf63b"; over: timeout.down.hovered }
                            up.indicator: Step { x: timeout.width - width - 2; sign: "\uf64d"; over: timeout.up.hovered }
                        }
                        Item { Layout.fillWidth: true }
                        ActionButton { glyph: "\uf331"; text: "Очистить"; onClicked: editHeaders ? headers.clear() : body.clear() }
                    }
                }
            }
            Card {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    RowLayout {
                        Layout.margins: 12
                        ActionButton { text: "Ответ"; selected: !showHeaders; onClicked: showHeaders = false }
                        ActionButton { text: "Заголовки"; selected: showHeaders; onClicked: showHeaders = true }
                        Item { Layout.fillWidth: true }
                        ActionButton {
                            glyph: copied.running ? "\uf633" : "\uf759"
                            text: copied.running ? "Готово" : "Копировать"
                            enabled: output.length > 0
                            onClicked: { client.copy(output.text); copied.restart() }
                            Timer { id: copied; interval: 1200 }
                        }
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: line }
                    Label {
                        visible: code >= 0
                        Layout.fillWidth: true
                        padding: 15
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                        font.bold: true
                        text: status
                        color: code >= 200 && code < 300 ? positive : code >= 300 && code < 500 ? (dark ? "#ffc374" : "#aa5900") : negative
                    }
                    Item {
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        ScrollView {
                            anchors.fill: parent
                            clip: true
                            Editor {
                                id: output
                                objectName: "jsonEditor"
                                readOnly: true
                                text: showHeaders ? responseHeaders : showRaw ? raw : formatted
                                onTextChanged: cursorPosition = 0
                            }
                        }
                        Column {
                            anchors.centerIn: parent
                            visible: !output.length && code !== 0
                            spacing: 9
                            BusyIndicator { running: busy; visible: busy; anchors.horizontalCenter: parent.horizontalCenter }
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                color: muted
                                font.pixelSize: 17
                                text: busy ? "Ожидание ответа…" : code < 0 ? "Здесь появится ответ" : "Нет данных"
                            }
                            Label {
                                visible: code < 0 && !busy
                                text: "Ctrl + Enter для отправки"
                                anchors.horizontalCenter: parent.horizontalCenter
                                color: muted
                            }
                        }
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: line }
                    RowLayout {
                        Layout.margins: 12
                        Label { text: meta || "Время и размер ответа"; color: muted; Layout.fillWidth: true }
                        ActionButton {
                            glyph: showRaw ? "\uf1c9" : "\uf2c6"
                            text: showRaw ? "Формат JSON" : "Исходный вид"
                            enabled: !showHeaders && formatted !== raw
                            onClicked: showRaw = !showRaw
                        }
                    }
                }
            }
        }
        Label { color: muted; text: "Метод можно ввести вручную     ·     Ctrl + L   Адрес     ·     Ctrl + Enter   Отправить     ·     Esc   Отменить" }
    }
    Drawer {
        id: drawer
        background: Rectangle { color: surface; border.color: line }
        Overlay.modal: Rectangle { color: "#66081528" }
        edge: Qt.RightEdge
        width: 390
        height: win.height
        padding: 0
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12
            RowLayout {
                Label { text: "История"; font.pixelSize: 20; font.bold: true; Layout.fillWidth: true }
                ActionButton { glyph: "\uf331"; text: "Очистить"; enabled: !busy; onClicked: history.clear() }
                ActionButton { glyph: "\uf659"; Accessible.name: "Закрыть"; onClicked: drawer.close() }
            }
            Label { text: "Запросы хранятся до закрытия приложения"; color: muted }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: history
                spacing: 6
                ScrollBar.vertical: ScrollBar {}
                Column {
                    visible: history.count === 0
                    anchors.centerIn: parent
                    spacing: 12
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.family: bootstrap.name
                        font.pixelSize: 34
                        text: "\uf292"
                        color: accent
                    }
                    Label { text: "Запросов пока нет"; color: muted }
                }
                delegate: ItemDelegate {
                    id: entry
                    padding: 14
                    background: Rectangle {
                        color: entry.down ? tint : entry.hovered ? win.hover : input
                        radius: 9
                        border.color: line
                    }
                    width: ListView.view.width
                    enabled: !busy
                    contentItem: Column {
                        spacing: 4
                        RowLayout {
                            width: parent.width
                            Label { text: model.method; font.bold: true; color: accent; Layout.fillWidth: true; elide: Text.ElideRight }
                            Label {
                                text: model.result || "—"
                                font.bold: true
                                color: !model.result ? muted : model.result < 300 ? positive : negative
                            }
                        }
                        Label { width: parent.width; color: muted; text: model.url; textFormat: Text.PlainText; elide: Text.ElideMiddle }
                    }
                    onClicked: {
                        resetResult()
                        verb.text = model.method
                        address.text = model.url
                        body.text = model.payload
                        headers.text = model.fields
                        targetField.text = model.destination
                        drawer.close()
                    }
                }
            }
        }
    }
}
