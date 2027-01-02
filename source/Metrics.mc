import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;

// Every data source the face can show. Each returns [fraction 0..1, value text, unit text].
// Arc ids:    0 none, 1 battery, 2 heart rate, 3 steps, 4 calories, 5 active min, 6 body battery, 7 floors, 8 distance, 9 stress
// Widget ids: 0 none, 1 temperature, 2 battery, 3 heart rate, 4 steps, 5 calories, 6 body battery, 7 floors, 8 notifications, 9 stress
module Metrics {
    function clamp(v as Float) as Float {
        if (v < 0.0) { return 0.0; }
        if (v > 1.0) { return 1.0; }
        return v;
    }

    // Per-second snapshot: ActivityMonitor.getInfo(), System.getSystemStats() and
    // System.getDeviceSettings() are captured once per refresh cycle by beginRefresh();
    // every getter below reads the snapshot and the [value, unit, frac] caches.
    var _snapEpoch as Number = -1;
    var _snapInfo as ActivityMonitor.Info? = null;
    var _snapStats as System.Stats? = null;
    var _snapDs as System.DeviceSettings? = null;
    var _getCache as Array<Array> = [] as Array<Array>;
    var _widgetCache as Array<Array> = [] as Array<Array>;
    var _cachedHr as Number? = null;
    var _hrDone as Boolean = false;
    var _cachedBb as Number? = null;
    var _bbDone as Boolean = false;

    function beginRefresh() as Void {
        var epoch = Time.now().value() as Number;
        if (epoch == _snapEpoch) { return; }
        _snapEpoch = epoch;
        _snapInfo = ActivityMonitor.getInfo();
        _snapStats = System.getSystemStats();
        _snapDs = System.getDeviceSettings();
        _getCache = [] as Array<Array>;
        _widgetCache = [] as Array<Array>;
        for (var i = 0; i < 10; i++) {
            _getCache.add([] as Array);
            _widgetCache.add([] as Array);
        }
        _hrDone = false;
        _bbDone = false;
        _cachedHr = null;
        _cachedBb = null;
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

    function heartRate() as Number? {
        if (_hrDone) { return _cachedHr; }
        _hrDone = true;
        var hr = null;
        var ai = Activity.getActivityInfo();
        if (ai != null && ai.currentHeartRate != null) {
            hr = ai.currentHeartRate;
        } else if (ActivityMonitor has :getHeartRateHistory) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            var s = it.next();
            if (s != null && s.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                hr = s.heartRate;
            }
        }
        _cachedHr = hr;
        return hr;
    }

    function bodyBattery() as Number? {
        if (_bbDone) { return _cachedBb; }
        _bbDone = true;
        var bb = null;
        if ((Toybox has :SensorHistory) && (Toybox.SensorHistory has :getBodyBatteryHistory)) {
            var it = SensorHistory.getBodyBatteryHistory({ :period => 1 });
            var s = (it != null) ? it.next() : null;
            if (s != null) {
                var data = s.data;
                if (data != null) {
                    bb = data.toNumber();
                }
            }
        }
        _cachedBb = bb;
        return bb;
    }

    function charging() as Boolean {
        var st = snapStats();
        return (st has :charging) && st.charging;
    }

    function batteryPct() as Number {
        return snapStats().battery.toNumber();
    }

    function phoneConnected() as Boolean {
        var ds = snapDs();
        return (ds has :phoneConnected) ? ds.phoneConnected : true;
    }

    function is24Hour() as Boolean {
        return snapDs().is24Hour;
    }

    function get(id as Number) as Array {
        if (id >= 1 && id <= 9) {
            beginRefresh();
            var hit = _getCache[id];
            if (hit.size() > 0) { return hit; }
            var computed = computeGet(id);
            _getCache[id] = computed;
            return computed;
        }
        return computeGet(id);
    }

    function formatCompact(v as Number) as String {
        if (v >= 10000 || v <= -10000) {
            return (v / 1000).toString() + "K";
        }
        return v.toString();
    }

    function computeGet(id as Number) as Array {
        var info = snapInfo();
        if (id == 1) {
            var st = snapStats();
            return [clamp(st.battery / 100.0), st.battery.toNumber() + "%", st.charging ? "CHARGING" : "BATTERY"];
        } else if (id == 2) {
            var hr = heartRate();
            if (hr == null) { return [0.0, "--", "BPM"]; }
            var mx = Cfg.num("HrMax", 190).toFloat();
            return [clamp((hr - 40) / (mx - 40)), hr.toString(), "BPM"];
        } else if (id == 3) {
            var stepGoal = info.stepGoal;
            var goal = (stepGoal != null && stepGoal > 0) ? stepGoal : 10000;
            var steps = info.steps;
            var v = (steps != null) ? steps : 0;
            return [clamp(v.toFloat() / goal), formatCompact(v as Number), "STEPS"];
        } else if (id == 4) {
            var calories = info.calories;
            var v = (calories != null) ? calories : 0;
            return [clamp(v.toFloat() / Cfg.num("CalorieGoal", 2500)), formatCompact(v as Number), "KCAL"];
        } else if (id == 5) {
            var am = info.activeMinutesDay;
            var v = (am != null) ? am.total : 0;
            return [clamp(v.toFloat() / 30.0), formatCompact(v as Number), "MIN"];
        } else if (id == 6) {
            var bb = bodyBattery();
            if (bb == null) { return [0.0, "--", "BODY"]; }
            return [clamp(bb / 100.0), bb.toString(), "BODY"];
        } else if (id == 7) {
            var floorsGoal = info.floorsClimbedGoal;
            var goal = (floorsGoal != null && floorsGoal > 0) ? floorsGoal : 10;
            var floors = info.floorsClimbed;
            var v = (floors != null) ? floors : 0;
            return [clamp(v.toFloat() / goal), formatCompact(v as Number), "FLOORS"];
        } else if (id == 8) {
            var distance = info.distance;
            var cm = (distance != null) ? distance.toFloat() : 0.0;
            var goal = Cfg.num("DistGoal", 10).toFloat();
            if (snapDs().distanceUnits == System.UNIT_STATUTE) {
                var mi = cm / 160934.4;
                return [clamp(mi / goal), mi.format("%.1f"), "MI"];
            }
            var km = cm / 100000.0;
            return [clamp(km / goal), km.format("%.1f"), "KM"];
        } else if (id == 9) {
            var s = info.stressScore;
            if (s == null) { return [0.0, "--", "STRESS"]; }
            return [clamp(s / 100.0), s.toString(), "STRESS"];
        }
        return [0.0, "", ""];
    }

    // Arc metric that backs each widget (for its progress ring); 0 = no ring progress.
    const WIDGET_SOURCE = [0, 0, 1, 2, 3, 4, 6, 7, 0, 9];
    const WIDGET_LABEL = ["", "TEMP", "BATT", "BPM", "STEPS", "KCAL", "BODY", "FLOORS", "ALERTS", "STRESS"];

    // Returns [value text, label text, ring fraction 0..1 or -1 for a plain ring].
    function widget(id as Number) as Array {
        if (id <= 0 || id >= WIDGET_SOURCE.size()) { return ["", "", -1.0]; }
        beginRefresh();
        var hit = _widgetCache[id];
        if (hit.size() > 0) { return hit; }
        var computed = computeWidget(id);
        _widgetCache[id] = computed;
        return computed;
    }

    function computeWidget(id as Number) as Array {
        if (id == 1) {
            var t = "--";
            if (Toybox has :Weather) {
                var c = Weather.getCurrentConditions();
                if (c != null) {
                    var temp = c.temperature;
                    if (temp != null) {
                        var deg = temp.toFloat();
                        if (snapDs().temperatureUnits == System.UNIT_STATUTE) {
                            deg = deg * 9.0 / 5.0 + 32.0;
                        }
                        t = deg.toNumber().toString() + "°";
                    }
                }
            }
            return [t, WIDGET_LABEL[id], -1.0];
        } else if (id == 8) {
            var n = snapDs().notificationCount;
            return [formatCompact((n != null ? n : 0)), WIDGET_LABEL[id], -1.0];
        }
        var m = get(WIDGET_SOURCE[id] as Number);
        return [m[1], WIDGET_LABEL[id], m[0]];
    }
}
