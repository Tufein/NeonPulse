import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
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

    function heartRate() as Number? {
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
        return hr;
    }

    function bodyBattery() as Number? {
        if ((Toybox has :SensorHistory) && (Toybox.SensorHistory has :getBodyBatteryHistory)) {
            var it = SensorHistory.getBodyBatteryHistory({ :period => 1 });
            var s = (it != null) ? it.next() : null;
            if (s != null) {
                var data = s.data;
                if (data != null) {
                    return data.toNumber();
                }
            }
        }
        return null;
    }

    function charging() as Boolean {
        var st = System.getSystemStats();
        return (st has :charging) && st.charging;
    }

    function get(id as Number) as Array {
        var info = ActivityMonitor.getInfo();
        if (id == 1) {
            var st = System.getSystemStats();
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
            return [clamp(v.toFloat() / goal), v.toString(), "STEPS"];
        } else if (id == 4) {
            var calories = info.calories;
            var v = (calories != null) ? calories : 0;
            return [clamp(v.toFloat() / Cfg.num("CalorieGoal", 2500)), v.toString(), "KCAL"];
        } else if (id == 5) {
            var am = info.activeMinutesDay;
            var v = (am != null) ? am.total : 0;
            return [clamp(v.toFloat() / 30.0), v.toString(), "MIN"];
        } else if (id == 6) {
            var bb = bodyBattery();
            if (bb == null) { return [0.0, "--", "BODY"]; }
            return [clamp(bb / 100.0), bb.toString(), "BODY"];
        } else if (id == 7) {
            var floorsGoal = info.floorsClimbedGoal;
            var goal = (floorsGoal != null && floorsGoal > 0) ? floorsGoal : 10;
            var floors = info.floorsClimbed;
            var v = (floors != null) ? floors : 0;
            return [clamp(v.toFloat() / goal), v.toString(), "FLOORS"];
        } else if (id == 8) {
            var distance = info.distance;
            var cm = (distance != null) ? distance.toFloat() : 0.0;
            var goal = Cfg.num("DistGoal", 10).toFloat();
            if (System.getDeviceSettings().distanceUnits == System.UNIT_STATUTE) {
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
        if (id == 1) {
            var t = "--";
            if (Toybox has :Weather) {
                var c = Weather.getCurrentConditions();
                if (c != null) {
                    var temp = c.temperature;
                    if (temp != null) {
                        var deg = temp.toFloat();
                        if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
                            deg = deg * 9.0 / 5.0 + 32.0;
                        }
                        t = deg.toNumber().toString() + "°";
                    }
                }
            }
            return [t, WIDGET_LABEL[id], -1.0];
        } else if (id == 8) {
            var n = System.getDeviceSettings().notificationCount;
            return [(n != null ? n : 0).toString(), WIDGET_LABEL[id], -1.0];
        }
        var m = get(WIDGET_SOURCE[id] as Number);
        return [m[1], WIDGET_LABEL[id], m[0]];
    }
}
