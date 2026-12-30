import QtQuick
import qs.sdk
import "prayer.js" as Prayer

// State shared by the bar modules of every screen, and the reminders
PluginMain {
    id: root

    property double now: Date.now()

    readonly property var place: plugin ? plugin.location : null
    readonly property bool hasLocation: place !== null && isFinite(Number(place.latitude)) && isFinite(Number(place.longitude))
        && !(Number(place.latitude) === 0 && Number(place.longitude) === 0)
    readonly property string city: hasLocation && place.city ? place.city : ""
    readonly property string method: plugin ? plugin.setting("method", "muslim_world_league") : "muslim_world_league"
    readonly property string madhab: plugin ? plugin.setting("madhab", "shafi") : "shafi"

    // Recalculated once a day, or when the location or a setting changes
    // Noon today as a timestamp: it only changes when the date does.
    // (Date.parse of toDateString() is NaN in the QML engine.)
    readonly property double day: new Date(now).setHours(12, 0, 0, 0)
    readonly property var times: hasLocation
        ? Prayer.timeline(day, Number(place.latitude), Number(place.longitude), method, madhab)
        : []
    readonly property var next: Prayer.nextPrayer(times, now)
    readonly property var current: Prayer.currentPrayer(times, now)

    function name(id) {
        return plugin.t(id, id.charAt(0).toUpperCase() + id.slice(1));
    }

    function clock(at) {
        return Qt.formatTime(new Date(at), plugin.setting("clock24", true) ? "HH:mm" : "h:mm AP");
    }

    function timeLeft(at) {
        const parts = Prayer.countdown(now, at);
        return (parts.hours > 0 ? plugin.t("hours", "{h}h {m}m") : plugin.t("minutes", "{m}m"))
            .replace("{h}", parts.hours).replace("{m}", parts.minutes);
    }

    function remind() {
        if (!plugin || !plugin.setting("reminders", true))
            return;
        const offset = plugin.setting("offset", 10);
        const sent = plugin.setting("sent", []);
        const due = Prayer.dueReminders(times, now, offset, sent);
        if (due.length === 0)
            return;
        for (const prayer of due) {
            const minutes = Math.ceil((prayer.at - now) / 60000);
            const body = minutes > 0
                ? plugin.t("notify_before", "{prayer} in {minutes} minutes, at {time}")
                : plugin.t("notify_now", "It is time for {prayer} ({time})");
            plugin.notify(
                plugin.t("notify_title", "{prayer} prayer").replace("{prayer}", name(prayer.id)),
                body.replace("{prayer}", name(prayer.id)).replace("{minutes}", minutes).replace("{time}", clock(prayer.at)),
                { icon: "appointment-soon" });
        }
        plugin.setSetting("sent", sent.concat(due.map(Prayer.reminderKey)).slice(-10));
    }

    onTimesChanged: Qt.callLater(remind)

    Ipc {
        function status(): string {
            if (!root.hasLocation)
                return "no location";
            if (root.next === null)
                return "no times";
            return root.next.id + " " + root.clock(root.next.at) + " (" + root.timeLeft(root.next.at) + ")";
        }
    }

    // One wake-up per minute, just after it starts
    Timer {
        id: tick
        interval: 60050 - (Date.now() % 60000)
        running: true
        onTriggered: {
            root.now = Date.now();
            root.remind();
            interval = 60050 - (Date.now() % 60000);
            restart();
        }
    }
}
