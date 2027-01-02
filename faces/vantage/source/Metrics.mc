import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

// Offline metric lookups with API 4.2.0-safe `has` guards for Vantage.
module Metrics {
    // Per-second snapshot: getInfo/getSystemStats/getDeviceSettings captured once per cycle.
    var _snapEpoch as Number = -1;
    var _snapInfo as ActivityMonitor.Info? = null;
    var _snapStats as System.Stats? = null;
    var _snapDs as System.DeviceSettings? = null;

    function beginRefresh() as Void {
        var epoch = Time.now().value() as Number;
        if (epoch == _snapEpoch) { return; }
        _snapEpoch = epoch;
        _snapInfo = ActivityMonitor.getInfo();
        _snapStats = System.getSystemStats();
        _snapDs = System.getDeviceSettings();
    }

    function snapInfo() as ActivityMonitor.Info {
        if (_snapInfo == null) { beginRefresh(); }
        return _snapInfo as ActivityMonitor.Info;
    }

    function snapStats() as System.Stats {
        if (_snapStats == null) { beginRefresh(); }
        return _snapStats as System.Stats;
    }

    function snapDs() as System.DeviceSettings {
        if (_snapDs == null) { beginRefresh(); }
        return _snapDs as System.DeviceSettings;
    }

    const TZ_OFFSET_MIN = [
        -720, -660, -600, -540, -480, -420, -360, -300,
        -240, -180, -120, -60, 0, 60, 120, 180,
        240, 300, 330, 360, 420, 480, 540, 600,
        660, 720
    ];
    const TZ_NAMES = ["UTC", "NYC", "LON", "AMS", "DXB", "TYO", "SYD", "SFO", "SIN", "HKG", "DEL", "HOME"];
    const MONTH_DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];

    function clamp(v as Float) as Float {
        if (v < 0.0) { return 0.0; }
        if (v > 1.0) { return 1.0; }
        return v;
    }

    function heartRate() as Number? {
        var ai = Activity.getActivityInfo();
        if (ai != null && ai.currentHeartRate != null) {
            return ai.currentHeartRate;
        }
        if (ActivityMonitor has :getHeartRateHistory) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            var s = (it != null) ? it.next() : null;
            if (s != null && s.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                return s.heartRate;
            }
        }
        return null;
    }

    function bodyBattery() as Number? {
        if ((Toybox has :SensorHistory) && (Toybox.SensorHistory has :getBodyBatteryHistory)) {
            var it = SensorHistory.getBodyBatteryHistory({ :period => 1 });
            var s = (it != null) ? it.next() : null;
            if (s != null && s.data != null) {
                return (s.data as Numeric).toNumber();
            }
        }
        return null;
    }

    function activeMinutes() as Number? {
        var info = snapInfo();
        if (info has :activeMinutesDay) {
            var am = info.activeMinutesDay;
            if (am != null && am.total != null) {
                return am.total as Number;
            }
        }
        return null;
    }

    function temperatureRaw() as Float? {
        if ((Toybox has :Weather) && (Weather has :getCurrentConditions)) {
            var c = Weather.getCurrentConditions();
            if (c != null && c.temperature != null) {
                var deg = (c.temperature as Numeric).toFloat();
                if (snapDs().temperatureUnits == System.UNIT_STATUTE) {
                    deg = deg * 9.0 / 5.0 + 32.0;
                }
                return deg;
            }
        }
        return null;
    }

    function temperatureStr() as String {
        var t = temperatureRaw();
        if (t == null) { return "--"; }
        return t.toNumber().toString() + "°";
    }

    function altitudeMeters() as Float? {
        var ai = Activity.getActivityInfo();
        if (ai != null && ai.altitude != null) {
            return (ai.altitude as Numeric).toFloat();
        }
        if ((Toybox has :SensorHistory) && (Toybox.SensorHistory has :getElevationHistory)) {
            var it = SensorHistory.getElevationHistory({ :period => 1 });
            var s = (it != null) ? it.next() : null;
            if (s != null && s.data != null) {
                return (s.data as Numeric).toFloat();
            }
        }
        return null;
    }

    function headingRad() as Float? {
        var ai = Activity.getActivityInfo();
        if (ai != null && (ai has :currentHeading) && ai.currentHeading != null) {
            return (ai.currentHeading as Numeric).toFloat();
        }
        return null;
    }

    function batteryPct() as Number {
        return snapStats().battery.toNumber();
    }

    function charging() as Boolean {
        var st = snapStats();
        return (st has :charging) && st.charging;
    }

    function lowBattery() as Boolean {
        var st = snapStats();
        return !((st has :charging) && st.charging) && st.battery <= 20;
    }

    function phoneDisconnected() as Boolean {
        var ds = snapDs();
        return (ds has :phoneConnected) && !ds.phoneConnected;
    }

    function stepsFrac(goalOverride as Number) as Float {
        var info = snapInfo();
        var goal = goalOverride;
        if (goal <= 0) {
            goal = (info.stepGoal != null && (info.stepGoal as Number) > 0) ? (info.stepGoal as Number) : 10000;
        }
        var v = (info.steps != null) ? (info.steps as Number) : 0;
        return clamp(v.toFloat() / goal.toFloat());
    }

    function distanceStr() as String {
        var info = snapInfo();
        var cm = (info.distance != null) ? (info.distance as Number).toFloat() : 0.0;
        if (snapDs().distanceUnits == System.UNIT_STATUTE) {
            return (cm / 160934.4).format("%.1f") + " MI";
        }
        return (cm / 100000.0).format("%.1f") + " KM";
    }

    function formatStepsShort(v as Number) as String {
        if (v >= 10000) {
            return (v / 1000.0).format("%.0f") + "K";
        } else if (v >= 1000) {
            return (v / 1000.0).format("%.1f") + "K";
        }
        return v.toString();
    }

    function formatCompact(v as Number) as String {
        if (v >= 10000 || v <= -10000) {
            return (v / 1000).toString() + "K";
        }
        return v.toString();
    }

    // Standard field ids:
    // 0 none, 1 battery, 2 steps, 3 heart rate, 4 calories, 5 active minutes,
    // 6 body battery, 7 floors, 8 distance, 9 temperature, 10 notifications, 11 stress, 12 altitude
    function field(id as Number) as Array<String> {
        var info = snapInfo();
        if (id == 1) {
            var pct = batteryPct();
            return [pct.toString() + "%", charging() ? "CHG" : "BAT"];
        } else if (id == 2) {
            var v = (info.steps != null) ? (info.steps as Number) : 0;
            return [formatStepsShort(v), "STEPS"];
        } else if (id == 3) {
            var hr = heartRate();
            return [(hr != null) ? hr.toString() : "--", "BPM"];
        } else if (id == 4) {
            var v = (info.calories != null) ? (info.calories as Number) : 0;
            return [formatCompact(v), "KCAL"];
        } else if (id == 5) {
            var am = activeMinutes();
            return [(am != null) ? formatCompact(am as Number) : "--", "ACT"];
        } else if (id == 6) {
            var bb = bodyBattery();
            return [(bb != null) ? bb.toString() : "--", "BODY"];
        } else if (id == 7) {
            var v = (info.floorsClimbed != null) ? (info.floorsClimbed as Number) : 0;
            return [formatCompact(v), "FLR"];
        } else if (id == 8) {
            var cm = (info.distance != null) ? (info.distance as Number).toFloat() : 0.0;
            if (snapDs().distanceUnits == System.UNIT_STATUTE) {
                return [(cm / 160934.4).format("%.1f"), "MI"];
            }
            return [(cm / 100000.0).format("%.1f"), "KM"];
        } else if (id == 9) {
            return [temperatureStr(), "TEMP"];
        } else if (id == 10) {
            var n = snapDs().notificationCount;
            return [formatCompact((n != null) ? n : 0), "MSG"];
        } else if (id == 11) {
            var s = (info has :stressScore) ? info.stressScore : null;
            return [(s != null) ? formatCompact(s as Number) : "--", "STR"];
        } else if (id == 12) {
            var alt = altitudeMeters();
            if (alt == null) { return ["--", "ALT"]; }
            if (snapDs().distanceUnits == System.UNIT_STATUTE) {
                var ft = alt * 3.28084;
                if (ft >= 10000.0 || ft <= -10000.0) {
                    return [(ft / 1000.0).toNumber().toString() + "kft", "ALT"];
                }
                return [ft.toNumber().toString() + "ft", "ALT"];
            }
            if (alt >= 10000.0 || alt <= -10000.0) {
                return [(alt / 1000.0).toNumber().toString() + "km", "ALT"];
            }
            return [alt.toNumber().toString() + "m", "ALT"];
        }
        return ["", ""];
    }

    // Ring metric ids: 0 steps, 1 battery, 2 calories, 3 active min, 4 body battery, 5 floors, 6 distance
    function ringFrac(id as Number, calGoal as Number) as Float {
        var info = snapInfo();
        if (id == 0) {
            return stepsFrac(0);
        } else if (id == 1) {
            return clamp(snapStats().battery / 100.0);
        } else if (id == 2) {
            var c = (info.calories != null) ? (info.calories as Number) : 0;
            var g = (calGoal > 0) ? calGoal : 2400;
            return clamp(c.toFloat() / g.toFloat());
        } else if (id == 3) {
            var am = activeMinutes();
            return (am != null) ? clamp(am.toFloat() / 60.0) : 0.0;
        } else if (id == 4) {
            var bb = bodyBattery();
            return (bb != null) ? clamp(bb.toFloat() / 100.0) : 0.0;
        } else if (id == 5) {
            var fl = (info.floorsClimbed != null) ? (info.floorsClimbed as Number) : 0;
            var fg = (info.floorsClimbedGoal != null && (info.floorsClimbedGoal as Number) > 0) ? (info.floorsClimbedGoal as Number) : 10;
            return clamp(fl.toFloat() / fg.toFloat());
        } else if (id == 6) {
            var cm = (info.distance != null) ? (info.distance as Number).toFloat() : 0.0;
            return clamp(cm / 1000000.0);
        }
        return 0.0;
    }

    function hrFrac(hrMax as Number) as Float {
        var hr = heartRate();
        if (hr == null) { return 0.0; }
        var mx = hrMax.toFloat();
        if (mx < 120.0) { mx = 120.0; }
        if (mx > 220.0) { mx = 220.0; }
        return clamp((hr - 40.0) / (mx - 40.0));
    }

    function hrZone(hr as Number?, hrMax as Number) as Number {
        if (hr == null) { return 0; }
        var mx = hrMax.toFloat();
        if (mx < 120.0) { mx = 120.0; }
        var pct = hr.toFloat() / mx;
        if (pct < 0.60) { return 1; }
        if (pct < 0.70) { return 2; }
        if (pct < 0.80) { return 3; }
        if (pct < 0.90) { return 4; }
        return 5;
    }

    function dateLabel(fmt as Number) as String {
        if (fmt == 2) {
            var n = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            return (n.day as Number).format("%02d") + "." + (n.month as Number).format("%02d");
        }
        var i = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        if (fmt == 1) {
            return (i.day + " " + i.month).toUpper();
        }
        return (i.day_of_week + " " + i.day + " " + i.month).toUpper();
    }

    function dayOfYear() as Number {
        var n = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var yr = n.year as Number;
        var mo = n.month as Number;
        var dy = n.day as Number;
        var leap = ((yr % 4 == 0) && (yr % 100 != 0)) || (yr % 400 == 0);
        var total = dy;
        for (var i = 0; i < mo - 1 && i < 12; i++) {
            total += MONTH_DAYS[i] as Number;
            if (i == 1 && leap) { total += 1; }
        }
        return total;
    }

    function daylightInfo(is24 as Boolean) as Array {
        var now = Time.now();
        var ct = System.getClockTime();
        var nowSec = (ct.hour * 3600 + ct.min * 60 + ct.sec).toFloat();
        if ((Toybox has :Weather) && (Weather has :getCurrentConditions) && (Weather has :getSunrise) && (Weather has :getSunset)) {
            var cc = Weather.getCurrentConditions();
            if (cc != null) {
                var loc = cc.observationLocationPosition;
                if (loc != null) {
                    var rise = Weather.getSunrise(loc, now);
                    var set = Weather.getSunset(loc, now);
                if (rise != null && set != null) {
                    var span = set.value() - rise.value();
                    if (span > 0) {
                        var ri = Gregorian.info(rise, Time.FORMAT_SHORT);
                        var si = Gregorian.info(set, Time.FORMAT_SHORT);
                        var frac = clamp((now.value() - rise.value()).toFloat() / span.toFloat());
                        return [frac, fmtClock(ri.hour as Number, ri.min as Number, is24), fmtClock(si.hour as Number, si.min as Number, is24)];
                    }
                    }
                }
            }
        }
        var fallbackFrac = clamp((nowSec - 21600.0) / 50400.0);
        return [fallbackFrac, is24 ? "06:00" : "6:00", is24 ? "20:00" : "8:00"];
    }

    function fmtClock(h as Number, m as Number, is24 as Boolean) as String {
        if (!is24) {
            h = h % 12;
            if (h == 0) { h = 12; }
            return h.format("%d") + ":" + m.format("%02d");
        }
        return h.format("%02d") + ":" + m.format("%02d");
    }

    // Returns [phase 0..1 (0=new, 0.5=full), illumPct 0..100, label]
    function moonPhase() as Array {
        var ref = Gregorian.moment({ :year => 2000, :month => 1, :day => 6, :hour => 18, :minute => 14, :second => 0 });
        var diffSec = Time.now().value() - ref.value();
        var days = diffSec.toDouble() / 86400.0d;
        var cycles = days / 29.530588853d;
        var whole = Math.floor(cycles);
        var phase = (cycles - whole).toFloat();
        if (phase < 0.0) { phase += 1.0; }
        var illum = ((1.0 - Math.cos(phase * 6.283185307179586)) * 50.0).toNumber();
        if (illum < 0) { illum = 0; }
        if (illum > 100) { illum = 100; }
        var name = "NEW MOON";
        if (phase < 0.03 || phase > 0.97) { name = "NEW MOON"; }
        else if (phase < 0.22) { name = "WAX CRESC"; }
        else if (phase < 0.28) { name = "FIRST QTR"; }
        else if (phase < 0.47) { name = "WAX GIBB"; }
        else if (phase < 0.53) { name = "FULL MOON"; }
        else if (phase < 0.72) { name = "WAN GIBB"; }
        else if (phase < 0.78) { name = "LAST QTR"; }
        else { name = "WAN CRESC"; }
        return [phase, illum, name];
    }

    function dualTimeInfo(offIdx as Number, lblIdx as Number, is24 as Boolean) as Array {
        if (offIdx < 0 || offIdx >= TZ_OFFSET_MIN.size()) { offIdx = 12; }
        if (lblIdx < 0 || lblIdx >= TZ_NAMES.size()) { lblIdx = 0; }
        var offMin = TZ_OFFSET_MIN[offIdx] as Number;
        var shifted = Time.now().add(new Time.Duration(offMin * 60));
        var info = Gregorian.utcInfo(shifted, Time.FORMAT_SHORT);
        var h = info.hour as Number;
        var m = info.min as Number;
        var sign = (offMin >= 0) ? "+" : "";
        var absH = offMin / 60;
        var remM = offMin % 60;
        if (remM < 0) { remM = -remM; }
        var gmt = (remM == 0) ? ("UTC" + sign + absH.toString()) : ("UTC" + sign + absH.toString() + ":" + remM.format("%02d"));
        var suffix = "";
        if (!is24) {
            suffix = (h >= 12) ? " PM" : " AM";
        }
        var hrFrac = (h.toFloat() + m.toFloat() / 60.0) / 24.0;
        return [fmtClock(h, m, is24) + suffix, TZ_NAMES[lblIdx] as String, gmt, hrFrac, info.day as Number];
    }

    // Populates out[0..n-1] normalized 0..1 curve points from weather forecast or elevation history.
    // Returns true if live sensor/weather history was available, false when fallback curve is populated.
    function fillCurve(out as Array<Float>, source as Number) as Boolean {
        var n = out.size();
        var gotLive = false;
        var minV = 999999.0;
        var maxV = -999999.0;
        var count = 0;

        if (source == 1 && (Toybox has :SensorHistory) && (Toybox.SensorHistory has :getElevationHistory)) {
            var it = SensorHistory.getElevationHistory({ :period => n, :order => SensorHistory.ORDER_OLDEST_FIRST });
            if (it != null) {
                var s = it.next();
                while (s != null && count < n) {
                    if (s.data != null) {
                        var v = (s.data as Numeric).toFloat();
                        out[count] = v;
                        if (v < minV) { minV = v; }
                        if (v > maxV) { maxV = v; }
                        count++;
                    }
                    s = it.next();
                }
                if (count >= 4) { gotLive = true; }
            }
        } else if ((Toybox has :Weather) && (Weather has :getHourlyForecast)) {
            var fc = Weather.getHourlyForecast();
            if (fc != null && fc.size() >= 4) {
                for (var i = 0; i < fc.size() && count < n; i++) {
                    var item = fc[i];
                    if (item != null && item.temperature != null) {
                        var v = (item.temperature as Numeric).toFloat();
                        out[count] = v;
                        if (v < minV) { minV = v; }
                        if (v > maxV) { maxV = v; }
                        count++;
                    }
                }
                if (count >= 4) { gotLive = true; }
            }
        }

        if (gotLive) {
            var span = maxV - minV;
            if (span < 1.0) { span = 1.0; }
            for (var i = 0; i < count; i++) {
                out[i] = clamp((out[i] - minV) / span);
            }
            if (count < n && count > 0) {
                var last = out[count - 1];
                for (var i = count; i < n; i++) { out[i] = last; }
            }
            return true;
        }

        // Smooth daylight-aligned wave fallback
        for (var i = 0; i < n; i++) {
            var t = i.toFloat() / (n - 1).toFloat();
            out[i] = 0.5 + 0.36 * Math.sin((t - 0.15) * 6.2831853).toFloat();
        }
        return false;
    }
}
