import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "js/shiftclock.mjs" as ShiftClock
import "js/reminders.mjs" as Reminders
import "js/panelheader.mjs" as PanelHeader
import "js/i18n.mjs" as I18n
import "js/daytimeline.mjs" as DayTimeline

// Popup panel toggled from the bar icon: login state, shift status and
// clocking in/out (page "main"); on right-click a small menu (page "menu")
// leading to the settings (page "settings", SettingsForm.qml). Clocking
// out means the end of day (js/shiftclock.mjs).
Panel {
    id: root
    moduleName: "kosh.calamari-tracker"
    manageIpc: false

    property var anchorItem: null
    property var hostWidget: null
    property var service: null
    readonly property string authState: service ? service.authState : "unknown"
    readonly property bool loggingIn: service ? service.loggingIn === true : false
    readonly property var view: service ? service.barView : null
    // The service's translator, English while there is no service yet.
    readonly property var t: service ? service.t : I18n.t
    readonly property var stampAction: authState === "ok" && view !== null ? ShiftClock.stampAction(view) : null
    readonly property var breakAction: authState === "ok" && view !== null ? ShiftClock.breakAction(view) : null
    readonly property var endOfDayAction: authState === "ok" && view !== null ? ShiftClock.endOfDayAction(view) : null
    // After the final warning: the countdown to the auto-close.
    readonly property string countdown: service ? Reminders.countdownText(service.decision, service.now, service.t) : ""

    // The header block (js/panelheader.mjs): the duration as the page's
    // largest number, the line placing it, the core-time progress and the day
    // line. Null while no login stands, when the shift says nothing worth a
    // header.
    readonly property var headerModel: authState === "ok" && service !== null && view !== null ? PanelHeader.headerView({
        view: view,
        state: service.shiftState,
        now: service.now,
        day: service.dayInfo,
        config: service.config,
        t: service.t
    }) : null
    readonly property var progress: headerModel ? headerModel.progress : null
    readonly property var timeline: headerModel ? headerModel.timeline : null

    // A button's text, with "…" while its own action runs.
    // During the countdown clocking out says so instead.
    function actionText(action) {
        var busy = root.service !== null && root.service.stampingAction === action
        var label = action === "clock-out" && root.countdown !== "" ? root.t("stamp.clockOutNow") : ShiftClock.stampLabel(action, root.t)
        return label + (busy ? " …" : "")
    }

    function loginText() {
        if (root.loggingIn)
            return root.t("login.inBrowser")
        if (root.authState === "ok")
            return root.service.userName ? root.t("login.asUser", {
                name: root.service.userName
            }) : root.t("login.signedIn")
        if (root.authState === "required")
            return root.t("login.required")
        if (root.authState === "error")
            return root.t("login.unreachable")
        return root.t("login.connecting")
    }

    property string page: "main"

    // Armed for exactly one write to `page` — the one below it — and cleared
    // again straight after. The width binding re-evaluates while that
    // assignment runs, so statement order is what decides whether the step is
    // a movement.
    property bool widthMoves: false

    function showPage(name) {
        // `opened` is still false when the bar widget opens the panel onto a
        // page, because it calls this before open(). That is the contract this
        // reads: a panel not yet on screen arrives at its width without moving.
        root.widthMoves = root.opened
        root.page = name
        root.widthMoves = false
        if (name === "settings")
            settingsForm.load()
    }

    // Closing leaves `page` alone: the card stays on screen for the host's
    // fade, and a reset here would show another page for all of it. Whoever
    // opens the panel names the page first (Widget.qml).
    onOpenedChanged: {
        if (root.opened && root.page === "main" && root.service)
            root.service.poll()
    }
    readonly property var barIdentity: hostWidget || root

    function switchPanel(direction) {
        if (root.bar && typeof root.bar.switchPanelFrom === "function")
            return root.bar.switchPanelFrom(root.barIdentity, direction)
        return false
    }

    KeyboardPanel {
        id: panel
        anchorItem: root.anchorItem
        owner: root.barIdentity
        bar: root.bar
        open: root.opened
        focusTarget: keyCatcher
        contentWidth: panel.fittedContentWidth(Style.space(root.page === "settings" ? 420 : 320))
        contentHeight: panel.fittedContentHeight(content.implicitHeight)

        // The card carries this sideways as it goes: the host keeps the card
        // centred under the bar icon, so its origin is derived from the width
        // and follows it frame for frame. Nothing holds back a size change out
        // of the content, because the width has no way of hearing about one —
        // it reads `page` and the screen and nothing else. 140 ms is the card's
        // own fade (Ui/KeyboardPanel.qml).
        Behavior on contentWidth {
            enabled: root.widthMoves
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        PanelKeyCatcher {
            id: keyCatcher
            anchors.fill: parent
            onCloseRequested: root.close()
            onTabRequested: function (direction) {
                root.switchPanel(direction)
            }

            Column {
                id: content
                width: parent.width

                ActionButton {
                    visible: root.page === "menu"
                    label: root.t("panel.settings")
                    iconText: "󰒓"
                    primary: true
                    onClicked: root.showPage("settings")
                }

                SettingsForm {
                    id: settingsForm
                    visible: root.page === "settings"
                    width: parent.width
                    service: root.service
                    onDone: root.close()
                }

                Column {
                    id: mainPage
                    visible: root.page === "main"
                    width: parent.width
                    spacing: Style.space(8)

                    // The page's anchor: the running duration as the largest
                    // number, the line placing it, the progress through today's
                    // core time, and the day as one line. The "Calamari Tracker"
                    // title used to sit here; the number is the better anchor,
                    // and dropping the title pays for the remaining-time line.
                    Column {
                        visible: root.headerModel !== null
                        width: parent.width
                        spacing: Style.space(4)

                        Text {
                            visible: text !== ""
                            color: Commons.Color.foreground
                            font.family: Style.font.family
                            font.pixelSize: Style.fontPx(1.5)
                            font.bold: true
                            text: root.headerModel ? root.headerModel.duration : ""
                        }

                        Text {
                            width: parent.width
                            wrapMode: Text.Wrap
                            color: Qt.darker(Commons.Color.foreground, 1.4)
                            font.family: Style.font.family
                            font.pixelSize: Style.font.bodySmall
                            text: root.headerModel ? root.headerModel.caption : ""
                        }

                        // Progress through the core time: absent on a day
                        // without one and before it starts, so there is never
                        // an empty bar. Two rectangles, the shell's own way
                        // with a read-only meter (Ui has no such component).
                        Rectangle {
                            visible: root.progress !== null
                            width: parent.width
                            height: Style.space(4)
                            radius: height / 2
                            color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.15)

                            Rectangle {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                height: parent.height
                                radius: parent.radius
                                color: Commons.Color.accent
                                width: parent.width * (root.progress ? root.progress.fraction : 0)

                                Behavior on width {
                                    NumberAnimation {
                                        duration: 320
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                        }

                        Text {
                            width: parent.width
                            visible: root.progress !== null
                            wrapMode: Text.Wrap
                            color: Qt.darker(Commons.Color.foreground, 1.4)
                            font.family: Style.font.family
                            font.pixelSize: Style.font.caption
                            text: root.progress ? root.progress.text : ""
                        }

                        // The day as one lying line (js/daytimeline.mjs): the
                        // shifts filled, the running break left out, a mark for
                        // "now", the span's ends written underneath. Deliberately
                        // without a background track behind the filled parts — a
                        // faintly filled full line reads as a loading bar instead
                        // of a measurement.
                        Column {
                            visible: root.timeline !== null
                            width: parent.width
                            spacing: Style.space(2)

                            Item {
                                width: parent.width
                                height: Style.space(10)

                                Repeater {
                                    model: root.timeline ? root.timeline.segments : []

                                    Rectangle {
                                        required property var modelData
                                        readonly property var place: DayTimeline.placeSegment(modelData, parent.width, Style.space(2))
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: place.x
                                        width: place.width
                                        height: Style.space(6)
                                        radius: Style.space(2)
                                        color: modelData.running ? Commons.Color.accent : Qt.darker(Commons.Color.foreground, 1.2)
                                    }
                                }

                                // "Now": taller than the segments, so its ends show
                                // even where it crosses one. Gone once it would sit
                                // outside the line, rather than lying at its edge.
                                Rectangle {
                                    readonly property var place: DayTimeline.placeMark(root.timeline && root.timeline.nowFraction !== null ? root.timeline.nowFraction : 0, parent.width, Style.space(1))
                                    visible: root.timeline !== null && root.timeline.nowFraction !== null
                                    x: place.x
                                    width: place.width
                                    height: parent.height
                                    color: Commons.Color.foreground

                                    Behavior on x {
                                        NumberAnimation {
                                            duration: 320
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }

                                // The exact times on hover; clicks go through to the
                                // page underneath.
                                MouseArea {
                                    id: dayLineHover
                                    anchors.fill: parent
                                    acceptedButtons: Qt.NoButton
                                    hoverEnabled: true

                                    PanelToolTip {
                                        visible: dayLineHover.containsMouse
                                        text: root.timeline ? root.timeline.tooltip : ""
                                    }
                                }
                            }

                            Item {
                                width: parent.width
                                height: spanStart.implicitHeight

                                Text {
                                    id: spanStart
                                    anchors.left: parent.left
                                    color: Qt.darker(Commons.Color.foreground, 1.4)
                                    font.family: Style.font.family
                                    font.pixelSize: Style.font.caption
                                    text: root.timeline ? root.timeline.startText : ""
                                }

                                Text {
                                    anchors.right: parent.right
                                    color: Qt.darker(Commons.Color.foreground, 1.4)
                                    font.family: Style.font.family
                                    font.pixelSize: Style.font.caption
                                    text: root.timeline ? root.timeline.endText : ""
                                }
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        wrapMode: Text.Wrap
                        color: Commons.Color.foreground
                        font.family: Style.font.family
                        font.pixelSize: Style.font.body
                        text: root.loginText()
                    }

                    Text {
                        width: parent.width
                        visible: root.countdown !== ""
                        wrapMode: Text.Wrap
                        color: Commons.Color.urgent
                        font.family: Style.font.family
                        font.pixelSize: Style.font.body
                        font.bold: true
                        text: root.countdown
                    }

                    ActionButton {
                        visible: root.service !== null && root.service.decision.canExtend === true
                        label: Reminders.extendLabel(root.service ? root.service.config : null, root.t)
                        onClicked: root.service.postpone()
                    }

                    Text {
                        width: parent.width
                        visible: text !== "" && root.authState === "ok"
                        wrapMode: Text.Wrap
                        color: Commons.Color.foreground
                        font.family: Style.font.family
                        font.pixelSize: Style.font.body
                        text: root.service ? ShiftClock.workedText(root.service.shiftState, root.service.now, root.t) : ""
                    }

                    ActionButton {
                        visible: root.stampAction !== null
                        enabled: root.service !== null && !root.service.busy
                        label: root.actionText(root.stampAction)
                        primary: true
                        onClicked: root.service.stamp(root.stampAction)
                    }

                    ActionButton {
                        visible: root.breakAction !== null
                        enabled: root.service !== null && !root.service.busy
                        label: root.actionText(root.breakAction)
                        onClicked: root.service.stamp(root.breakAction)
                    }

                    ActionButton {
                        visible: root.endOfDayAction !== null
                        enabled: root.service !== null && !root.service.busy
                        label: root.actionText(root.endOfDayAction)
                        tooltipText: "Die Schicht endet beim Beginn der Pause (ist er Calamari nicht bekannt: jetzt)"
                        onClicked: root.service.stamp(root.endOfDayAction)
                    }

                    ActionButton {
                        visible: root.service !== null && root.authState === "ok"
                        readonly property bool dayOff: root.service !== null && root.service.dayOff
                        label: dayOff ? root.t("panel.dayOffUndo") : root.t("panel.dayOff")
                        tooltipText: "Keine Stempel-Erinnerungen bis morgen"
                        selected: dayOff
                        onClicked: root.service.setDayOff(!dayOff)
                    }

                    Text {
                        width: parent.width
                        visible: root.service !== null && root.service.stampError !== ""
                        wrapMode: Text.Wrap
                        color: Commons.Color.urgent
                        font.family: Style.font.family
                        font.pixelSize: Style.font.body
                        text: root.service ? root.service.stampError : ""
                    }

                    Text {
                        width: parent.width
                        visible: root.service !== null && root.service.errorMessage !== "" && !root.loggingIn
                        wrapMode: Text.Wrap
                        color: Commons.Color.urgent
                        font.family: Style.font.family
                        font.pixelSize: Style.font.body
                        text: root.service ? root.service.errorMessage : ""
                    }

                    ActionButton {
                        visible: root.service !== null && root.authState !== "ok" && !root.loggingIn
                        label: "Neu anmelden"
                        primary: true
                        onClicked: root.service.login()
                    }
                }
            }
        }
    }
}
