.pragma library

// Prayer time calculation and reminder rules. No QML here, so it can be tested with Node.
// The calculation is a port of the salah 0.7.6 crate (MIT, https://github.com/insha/salah),
// itself based on Meeus, "Astronomical Algorithms".

var PRAYERS = ["fajr", "dhuhr", "asr", "maghrib", "isha"];
var MINUTE = 60000;
var GRACE = 5 * MINUTE;

// fajr and isha are sun angles below the horizon; interval is minutes after sunset
var METHODS = {
    muslim_world_league: { fajr: 18, isha: 17, adjust: { dhuhr: 1 } },
    egyptian: { fajr: 19.5, isha: 17.5, adjust: { dhuhr: 1 } },
    karachi: { fajr: 18, isha: 18, adjust: { dhuhr: 1 } },
    umm_al_qura: { fajr: 18.5, isha: 0, interval: 90 },
    dubai: { fajr: 18.2, isha: 18.2, adjust: { sunrise: -3, dhuhr: 3, asr: 3, maghrib: 3 } },
    moonsighting_committee: { fajr: 18, isha: 18, adjust: { dhuhr: 5, maghrib: 3 }, seasonal: true },
    north_america: { fajr: 15, isha: 15, adjust: { dhuhr: 1 } },
    kuwait: { fajr: 18, isha: 17.5 },
    qatar: { fajr: 18, isha: 0, interval: 90 },
    singapore: { fajr: 20, isha: 18, adjust: { dhuhr: 1 }, roundUp: true },
    // salah stores a 4.5 degree maghrib angle for Tehran but never applies it
    tehran: { fajr: 17.7, isha: 14 },
    turkey: { fajr: 18, isha: 17, adjust: { sunrise: -7, dhuhr: 5, asr: 4, maghrib: 7 } }
};

function rad(d) { return (d * Math.PI) / 180; }
function deg(r) { return (r * 180) / Math.PI; }
function scale(v, max) { return v - max * Math.floor(v / max); }
function unwind(d) { return scale(d, 360); }
function quadrant(d) { return d >= -180 && d <= 180 ? d : d - 360 * Math.round(d / 360); }

function solarCoordinates(dayMs) {
    var date = new Date(dayMs);
    var year = date.getUTCFullYear();
    var month = date.getUTCMonth() + 1;
    var y = month > 2 ? year : year - 1;
    var m = month > 2 ? month : month + 12;
    var a = Math.trunc(y / 100);
    var julianDay = Math.trunc(365.25 * (y + 4716)) + Math.trunc(30.6001 * (m + 1))
        + date.getUTCDate() + (2 - a + Math.trunc(a / 4)) - 1524.5;
    var t = (julianDay - 2451545) / 36525;

    var meanLongitude = unwind(280.4664567 + 36000.76983 * t + 0.0003032 * t * t);
    var lunarLongitude = unwind(218.3165 + 481267.8813 * t);
    var node = unwind(125.04452 - 1934.136261 * t + 0.0020708 * t * t + Math.pow(t, 3) / 450000);
    var anomaly = rad(unwind(357.52911 + 35999.05029 * t - 0.0001537 * t * t));
    var center = (1.914602 - 0.004817 * t - 0.000014 * t * t) * Math.sin(anomaly)
        + (0.019993 - 0.000101 * t) * Math.sin(2 * anomaly)
        + 0.000289 * Math.sin(3 * anomaly);
    var apparentLongitude = rad(unwind(meanLongitude + center - 0.00569
        - 0.00478 * Math.sin(rad(125.04 - 1934.136 * t))));

    var julian = t * 36525 + 2451545;
    var siderealTime = unwind(280.46061837 + 360.98564736629 * (julian - 2451545)
        + 0.000387933 * t * t - Math.pow(t, 3) / 38710000);
    var nutationLongitude = (-17.2 / 3600) * Math.sin(rad(node))
        - (1.32 / 3600) * Math.sin(2 * rad(meanLongitude))
        - (0.23 / 3600) * Math.sin(2 * rad(lunarLongitude))
        + (0.21 / 3600) * Math.sin(2 * rad(node));
    var nutationObliquity = (9.2 / 3600) * Math.cos(rad(node))
        + (0.57 / 3600) * Math.cos(2 * rad(meanLongitude))
        + (0.10 / 3600) * Math.cos(2 * rad(lunarLongitude))
        - (0.09 / 3600) * Math.cos(2 * rad(node));
    var meanObliquity = 23.439291 - 0.013004167 * t - 0.0000001639 * t * t + 0.0000005036 * Math.pow(t, 3);
    var obliquity = rad(meanObliquity + 0.00256 * Math.cos(rad(125.04 - 1934.136 * t)));

    return {
        declination: deg(Math.asin(Math.sin(obliquity) * Math.sin(apparentLongitude))),
        ascension: unwind(deg(Math.atan2(Math.cos(obliquity) * Math.sin(apparentLongitude), Math.cos(apparentLongitude)))),
        sidereal: siderealTime + ((nutationLongitude * 3600) * Math.cos(rad(meanObliquity + nutationObliquity))) / 3600
    };
}

function interpolate(value, previous, next, factor) {
    var a = value - previous;
    var b = next - value;
    return value + (factor / 2) * (a + b + factor * (b - a));
}

function interpolateAngle(value, previous, next, factor) {
    var a = unwind(value - previous);
    var b = unwind(next - value);
    return value + (factor / 2) * (a + b + factor * (b - a));
}

// Hours after UTC midnight to a timestamp, at whole minutes; null when the sun never gets there
function atHour(dayMs, hours) {
    if (!isFinite(hours) || hours === 0) return null;
    var hour = Math.floor(hours);
    var minutes = Math.floor((hours - hour) * 60);
    var seconds = Math.floor((hours - (hour + minutes / 60)) * 3600);
    return dayMs + hour * 3600000 + Math.round(minutes + seconds / 60) * MINUTE;
}

function solarDay(dayMs, latitude, longitude) {
    var today = solarCoordinates(dayMs);
    var previous = solarCoordinates(dayMs - 86400000);
    var next = solarCoordinates(dayMs + 86400000);
    var west = -longitude;
    var approx = scale((today.ascension + west - today.sidereal) / 360, 1);

    function ascensionAt(m) {
        return unwind(interpolateAngle(today.ascension, previous.ascension, next.ascension, m));
    }

    function hourAngle(angle, afterTransit) {
        var latitudeRad = rad(latitude);
        var cosine = (Math.sin(rad(angle)) - Math.sin(latitudeRad) * Math.sin(rad(today.declination)))
            / (Math.cos(latitudeRad) * Math.cos(rad(today.declination)));
        var offset = deg(Math.acos(cosine)) / 360;
        var m = afterTransit ? approx + offset : approx - offset;
        var theta = unwind(today.sidereal + 360.985647 * m);
        var declination = rad(interpolate(today.declination, previous.declination, next.declination, m));
        var h = rad(theta - west - ascensionAt(m));
        var altitude = deg(Math.asin(Math.sin(latitudeRad) * Math.sin(declination)
            + Math.cos(latitudeRad) * Math.cos(declination) * Math.cos(h)));
        var correction = (altitude - angle) / (360 * Math.cos(declination) * Math.cos(latitudeRad) * Math.sin(h));
        return atHour(dayMs, (m + correction) * 24);
    }

    var theta = unwind(today.sidereal + 360.985647 * approx);
    var delta = quadrant(theta - west - ascensionAt(approx));
    return {
        transit: atHour(dayMs, (approx + delta / -360) * 24),
        sunrise: hourAngle(-50 / 60, false),
        sunset: hourAngle(-50 / 60, true),
        declination: today.declination,
        hourAngle: hourAngle
    };
}

function seasonDay(dayMs, latitude) {
    var year = new Date(dayMs).getUTCFullYear();
    var leap = year % 4 === 0 && (year % 100 !== 0 || year % 400 === 0);
    var length = leap ? 366 : 365;
    var day = (dayMs - Date.UTC(year, 0, 1)) / 86400000 + 1;
    var offset = latitude >= 0 ? 10 : -(leap ? 173 : 172);
    return (day + offset + length) % length;
}

// Twilight length in minutes used by the Moonsighting Committee at this time of year
function seasonalMinutes(dayMs, latitude, coefficients) {
    var lat = Math.abs(latitude);
    var v = coefficients.map(function (c) { return 75 + (c / 55) * lat; });
    var d = seasonDay(dayMs, latitude);
    if (d < 91) return v[0] + (v[1] - v[0]) / 91 * d;
    if (d < 137) return v[1] + (v[2] - v[1]) / 46 * (d - 91);
    if (d < 183) return v[2] + (v[3] - v[2]) / 46 * (d - 137);
    if (d < 229) return v[3] + (v[2] - v[3]) / 46 * (d - 183);
    if (d < 275) return v[2] + (v[1] - v[2]) / 46 * (d - 229);
    return v[1] + (v[0] - v[1]) / 91 * (d - 275);
}

function roundNearest(ms) {
    return Math.round(ms / MINUTE) * MINUTE;
}

// Times of one calendar day as timestamps in ms, or null when they cannot be calculated
function compute(year, month, day, latitude, longitude, methodName, madhab) {
    if (!isFinite(latitude) || !isFinite(longitude) || Math.abs(latitude) > 90 || Math.abs(longitude) > 180)
        return null;
    var method = METHODS[methodName] || METHODS.muslim_world_league;
    var dayMs = Date.UTC(year, month - 1, day);
    var sun = solarDay(dayMs, latitude, longitude);
    var tomorrow = solarDay(dayMs + 86400000, latitude, longitude);
    if (sun.transit === null || sun.sunrise === null || sun.sunset === null || tomorrow.sunrise === null)
        return null;
    var night = (tomorrow.sunrise - sun.sunset) / 1000;

    var shadow = madhab === "hanafi" ? 2 : 1;
    var noonDistance = Math.tan(rad(Math.abs(latitude - sun.declination)));
    var asr = sun.hourAngle(deg(Math.atan(1 / (shadow + noonDistance))), true);
    var fajr = sun.hourAngle(-method.fajr, false);
    var isha = method.interval ? sun.sunset + method.interval * MINUTE : sun.hourAngle(-method.isha, true);
    if (asr === null || fajr === null || isha === null) return null;

    var safeFajr;
    if (method.seasonal) {
        if (latitude >= 55) fajr = sun.sunrise - Math.trunc(night / 7) * 1000;
        safeFajr = sun.sunrise - Math.round(seasonalMinutes(dayMs, latitude, [28.65, 19.44, 32.74, 48.10]) * 60) * 1000;
    } else {
        safeFajr = sun.sunrise - Math.trunc(night / 2) * 1000;
    }

    if (!method.interval) {
        var safeIsha;
        if (method.seasonal) {
            if (latitude >= 55) isha = sun.sunset + Math.trunc(night / 7) * 1000;
            safeIsha = roundNearest(sun.sunset
                + Math.round(seasonalMinutes(dayMs, latitude, [25.60, 2.05, -9.21, 6.14]) * 60) * 1000);
        } else {
            safeIsha = sun.sunset + Math.trunc(night / 2) * 1000;
        }
        isha = Math.min(isha, safeIsha);
    }

    var raw = {
        fajr: Math.max(fajr, safeFajr),
        sunrise: sun.sunrise,
        dhuhr: sun.transit,
        asr: asr,
        maghrib: sun.sunset,
        isha: isha
    };
    var adjust = method.adjust || {};
    var out = {};
    for (var name in raw) {
        var ms = raw[name] + (adjust[name] || 0) * MINUTE;
        out[name] = method.roundUp ? (Math.floor(ms / MINUTE) + 1) * MINUTE : roundNearest(ms);
    }
    return out;
}

// Yesterday's Isha, today's five prayers and tomorrow's Fajr, by the local date of `now`
function timeline(now, latitude, longitude, method, madhab) {
    var list = [];
    var wanted = [[-1, ["isha"]], [0, PRAYERS], [1, ["fajr"]]];
    for (var i = 0; i < wanted.length; i++) {
        var date = new Date(now);
        date.setHours(12, 0, 0, 0);
        date.setDate(date.getDate() + wanted[i][0]);
        var times = compute(date.getFullYear(), date.getMonth() + 1, date.getDate(), latitude, longitude, method, madhab);
        if (times === null) return [];
        for (var j = 0; j < wanted[i][1].length; j++) {
            var id = wanted[i][1][j];
            var entry = { id: id, at: times[id], day: wanted[i][0] };
            if (id === "fajr")
                entry.sunrise = times.sunrise;
            list.push(entry);
        }
    }
    return list;
}

function nextPrayer(list, now) {
    for (var i = 0; i < list.length; i++)
        if (list[i].at > now) return list[i];
    return null;
}

function currentPrayer(list, now) {
    var found = null;
    for (var i = 0; i < list.length; i++)
        if (list[i].at <= now) found = list[i];
    return found;
}

// What is running now. Fajr ends at sunrise, long before Dhuhr starts.
function period(list, now) {
    var current = currentPrayer(list, now);
    if (current && current.sunrise !== undefined && now >= current.sunrise)
        return { id: "sunrise", at: current.sunrise };
    return current;
}

function reminderKey(prayer) {
    return prayer.id + "@" + prayer.at;
}

function dueReminders(list, now, offsetMinutes, sent) {
    return list.filter(function (p) {
        return now >= p.at - offsetMinutes * MINUTE && now <= p.at + GRACE && sent.indexOf(reminderKey(p)) === -1;
    });
}

function countdown(now, at) {
    var minutes = Math.max(0, Math.ceil((at - now) / MINUTE));
    return { hours: Math.floor(minutes / 60), minutes: minutes % 60 };
}
