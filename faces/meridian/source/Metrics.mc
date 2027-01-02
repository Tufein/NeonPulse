import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

// Offline metric lookups for Meridian.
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

    function charging() as Boolean {
        var st = snapStats();
        return (st has :charging) && st.charging;
    }

    function formatCompact(v as Number) as String {
        if (v >= 10000 || v <= -10000) {
            return (v / 1000).toString() + "K";
        }
        return v.toString();
    }

    function stepsPair() as Array {
        var info = snapInfo();
        var goal = (info.stepGoal != null && (info.stepGoal as Number) > 0) ? (info.stepGoal as Number) : 10000;
        var v = (info.steps != null) ? (info.steps as Number) : 0;
        var txt = (v >= 10000) ? ((v / 1000.0).format("%.0f") + "K")
            : ((v >= 1000) ? ((v / 1000.0).format("%.1f") + "K") : v.toString());
        return [clamp(v.toFloat() / goal.toFloat()), txt, "STEPS"];
    }

    function batteryPair() as Array {
        var st = snapStats();
        var pct = st.battery.toNumber();
        var isChg = (st has :charging) && st.charging;
        return [clamp(st.battery / 100.0), pct + "%", isChg ? "CHG" : "BAT"];
    }

    function hrPair(hrMax as Number) as Array {
        var hr = heartRate();
        if (hr == null) { return [0.0, "--", "BPM"]; }
        var mx = hrMax.toFloat();
        if (mx < 120.0) { mx = 120.0; }
        if (mx > 220.0) { mx = 220.0; }
        return [clamp((hr - 40.0) / (mx - 40.0)), hr.toString(), "BPM"];
    }

    // Chip ids: 0 none, 1 heart rate, 2 calories, 3 body battery, 4 floors, 5 distance, 6 temp, 7 notifications, 8 stress
    function chip(id as Number) as Array<String> {
        var info = snapInfo();
        if (id == 1) {
            var hr = heartRate();
            return [(hr != null) ? hr.toString() : "--", "BPM"];
        } else if (id == 2) {
            var v = (info.calories != null) ? (info.calories as Number) : 0;
            return [formatCompact(v), "KCAL"];
        } else if (id == 3) {
            var bb = bodyBattery();
            return [(bb != null) ? bb.toString() : "--", "BODY"];
        } else if (id == 4) {
            var v = (info.floorsClimbed != null) ? (info.floorsClimbed as Number) : 0;
            return [formatCompact(v), "FLR"];
        } else if (id == 5) {
            var cm = (info.distance != null) ? (info.distance as Number).toFloat() : 0.0;
            if (snapDs().distanceUnits == System.UNIT_STATUTE) {
                return [(cm / 160934.4).format("%.1f"), "MI"];
            }
            return [(cm / 100000.0).format("%.1f"), "KM"];
        } else if (id == 6) {
            var t = "--";
            if ((Toybox has :Weather) && (Weather has :getCurrentConditions)) {
                var c = Weather.getCurrentConditions();
                if (c != null && c.temperature != null) {
                    var deg = (c.temperature as Numeric).toFloat();
                    if (snapDs().temperatureUnits == System.UNIT_STATUTE) {
                        deg = deg * 9.0 / 5.0 + 32.0;
                    }
                    t = deg.toNumber().toString() + "°";
                }
            }
            return [t, "TEMP"];
        } else if (id == 7) {
            var n = snapDs().notificationCount;
            return [formatCompact((n != null ? n : 0)), "NOTIF"];
        } else if (id == 8) {
            var s = (info has :stressScore) ? info.stressScore : null;
            return [(s != null) ? formatCompact(s as Number) : "--", "STR"];
        }
        return ["", ""];
    }

    function dateLabel(fmt as Number) as String {
        if (fmt == 2) {
            var n = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            return (n.day as Number).format("%02d") + " / " + (n.month as Number).format("%02d");
        }
        var i = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        if (fmt == 1) {
            return (i.day + " " + i.month).toUpper();
        }
        return (i.day_of_week + "  " + i.day + " " + i.month).toUpper();
    }
}
