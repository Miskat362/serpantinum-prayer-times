import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";

const here = (p) => new URL(p, import.meta.url);
const context = vm.createContext({});
vm.runInContext(readFileSync(here("../prayer.js"), "utf8").replace(".pragma library", ""), context);
const P = context;
const names = ["fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha"];
const plain = (value) => JSON.parse(JSON.stringify(value));

test("matches salah for every method, madhab, place and date", () => {
    const fixtures = JSON.parse(readFileSync(here("salah-fixtures.json"), "utf8"));
    const failures = [];
    for (const [method, madhab, lat, lon, y, m, d, expected] of fixtures) {
        const got = P.compute(y, m, d, lat, lon, method, madhab);
        const actual = got === null ? null : names.map((n) => got[n] / 1000);
        if (JSON.stringify(plain(actual)) !== JSON.stringify(expected))
            failures.push({ method, madhab, lat, lon, date: `${y}-${m}-${d}`, expected, actual });
    }
    assert.deepEqual(failures.slice(0, 3), [], `${failures.length} of ${fixtures.length} differ`);
});

test("no result for a missing or impossible location", () => {
    assert.equal(P.compute(2026, 1, 1, NaN, 90, "karachi", "hanafi"), null);
    assert.equal(P.compute(2026, 1, 1, 91, 90, "karachi", "hanafi"), null);
    assert.equal(P.compute(2026, 6, 21, 80, 15, "karachi", "hanafi"), null);
});

test("moonsighting in the southern hemisphere stays near the angle based times in late December", () => {
    const a = P.compute(2026, 12, 25, -33.87, 151.21, "moonsighting_committee", "shafi");
    const b = P.compute(2026, 12, 25, -33.87, 151.21, "karachi", "shafi");
    assert.ok(Math.abs(a.fajr - b.fajr) < 30 * 60000);
});

const list = [["fajr", 1000], ["dhuhr", 2000], ["asr", 3000], ["maghrib", 4000], ["isha", 5000]].map(([id, at]) => ({ id, at: at * 60000 }));

test("next and current prayer", () => {
    const now = 2500 * 60000;
    assert.equal(P.nextPrayer(list, now).id, "asr");
    assert.equal(P.currentPrayer(list, now).id, "dhuhr");
    assert.equal(P.nextPrayer(list, 5000 * 60000), null);
    assert.equal(P.currentPrayer(list, 0), null);
});

test("a reminder is due from its offset until five minutes after the prayer, once", () => {
    const due = (minute, sent) => plain(P.dueReminders(list, minute * 60000, 10, sent)).map((x) => x.id);
    assert.deepEqual(due(1989, []), []);
    assert.deepEqual(due(1990, []), ["dhuhr"]);
    assert.deepEqual(due(2005, []), ["dhuhr"]);
    assert.deepEqual(due(2006, []), []);
    assert.deepEqual(due(1995, [P.reminderKey(list[1])]), []);
});

test("countdown parts round up to the minute", () => {
    assert.deepEqual(plain(P.countdown(0, 30000)), { hours: 0, minutes: 1 });
    assert.deepEqual(plain(P.countdown(0, 3600000)), { hours: 1, minutes: 0 });
    assert.deepEqual(plain(P.countdown(0, 3660001)), { hours: 1, minutes: 2 });
});

test("after sunrise the running period is sunrise, not Fajr", () => {
    const day = [{ id: "isha", at: 100 }, { id: "fajr", at: 1000, sunrise: 1500 }, { id: "dhuhr", at: 2000 }];
    assert.equal(P.period(day, 500).id, "isha");
    assert.equal(P.period(day, 1200).id, "fajr");
    assert.deepEqual(plain(P.period(day, 1600)), { id: "sunrise", at: 1500 });
    assert.equal(P.period(day, 2100).id, "dhuhr");
    assert.equal(P.period(day, 0), null);
});

test("the timeline carries the sunrise of each Fajr", () => {
    const list = P.timeline(Date.UTC(2026, 11, 30, 6), 23.8103, 90.4125, "karachi", "hanafi");
    for (const fajr of list.filter((p) => p.id === "fajr"))
        assert.ok(fajr.sunrise > fajr.at);
});
