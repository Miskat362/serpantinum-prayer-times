import QtQuick
import "../prayer.js" as Prayer

// The same reference check inside the QML JavaScript engine the plugin really runs in.
// QML_XHR_ALLOW_FILE_READ=1 QT_QPA_PLATFORM=offscreen qml test/engine.qml
Item {
    Component.onCompleted: {
        const request = new XMLHttpRequest();
        request.open("GET", Qt.resolvedUrl("salah-fixtures.json"), false);
        request.send();
        const fixtures = JSON.parse(request.responseText);
        const names = ["fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha"];
        let failed = 0;
        for (const [method, madhab, lat, lon, y, m, d, expected] of fixtures) {
            const got = Prayer.compute(y, m, d, lat, lon, method, madhab);
            const actual = got === null ? null : names.map(n => got[n] / 1000);
            if (JSON.stringify(actual) !== JSON.stringify(expected))
                failed++;
        }
        const day = new Date().setHours(12, 0, 0, 0);
        const today = Prayer.timeline(day, 23.8103, 90.4125, "karachi", "hanafi").length;
        const parsed = Date.parse(new Date().toDateString());
        console.warn(fixtures.length + " cases, " + failed + " differ, timeline " + today + " entries, Date.parse(toDateString) = " + parsed);
        Qt.exit(failed === 0 && today === 7 ? 0 : 1);
    }
}
