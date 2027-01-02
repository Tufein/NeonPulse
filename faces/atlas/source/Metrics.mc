import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

// Offline metric lookups for Atlas modular grid cells.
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

    // Cell ids: 0 none, 1 date, 2 battery, 3 steps, 4 heart rate, 5 calories, 6 body battery, 7 floors, 8 distance, 9 temp, 10 notifications, 11 stress
    // Returns [label, bigValue, frac 0..1 or -1.0 when non-bar]
    function cell(id as Number) as Array {
        var info = snapInfo();
        if (id == 1) {
            var g = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
            return [g.day_of_week.toString().toUpper(), (g.day + " " + g.month).toUpper(), -1.0];
        } else if (id == 2) {
            var st = snapStats();
            var pct = st.battery.toNumber();
            var isChg = (st has :charging) && st.charging;
            return [isChg ? "CHARGING" : "BATTERY", pct + "%", clamp(st.battery / 100.0)];
        } else if (id == 3) {
            var goal = (info.stepGoal != null && (info.stepGoal as Number) > 0) ? (info.stepGoal as Number) : 10000;
            var v = (info.steps != null) ? (info.steps as Number) : 0;
            return ["STEPS", formatCompact(v), clamp(v.toFloat() / goal.toFloat())];
        } else if (id == 4) {
            var hr = heartRate();
            var frac = (hr != null) ? clamp((hr - 40.0) / 150.0) : 0.0;
            return ["HR BPM", (hr != null) ? hr.toString() : "--", frac];
        } else if (id == 5) {
            var v = (info.calories != null) ? (info.calories as Number) : 0;
            return ["KCAL", formatCompact(v), clamp(v.toFloat() / 2500.0)];
        } else if (id == 6) {
            var bb = bodyBattery();
            return ["BODY", (bb != null) ? bb.toString() : "--", (bb != null) ? clamp(bb / 100.0) : 0.0];
        } else if (id == 7) {
            var goal = (info.floorsClimbedGoal != null && (info.floorsClimbedGoal as Number) > 0) ? (info.floorsClimbedGoal as Number) : 10;
            var v = (info.floorsClimbed != null) ? (info.floorsClimbed as Number) : 0;
            return ["FLOORS", formatCompact(v), clamp(v.toFloat() / goal.toFloat())];
        } else if (id == 8) {
            var cm = (info.distance != null) ? (info.distance as Number).toFloat() : 0.0;
            if (snapDs().distanceUnits == System.UNIT_STATUTE) {
                var mi = cm / 160934.4;
                return ["DIST MI", mi.format("%.1f"), clamp(mi / 6.2)];
            }
            var km = cm / 100000.0;
            return ["DIST KM", km.format("%.1f"), clamp(km / 10.0)];
        } else if (id == 9) {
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
            return ["TEMP", t, -1.0];
        } else if (id == 10) {
            var n = snapDs().notificationCount;
            return ["ALERTS", formatCompact((n != null ? n : 0)), -1.0];
        } else if (id == 11) {
            var s = (info has :stressScore) ? info.stressScore : null;
            return ["STRESS", (s != null) ? formatCompact(s as Number) : "--", (s != null) ? clamp(s / 100.0) : 0.0];
        }
        return ["", "", -1.0];
    }
}
