import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

// Offline metric lookups for Solstice.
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

    // Daylight fraction 0..1 using real sunrise/sunset when available, else 06:00-20:00.
    function daylightFraction() as Float {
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
                            return clamp((now.value() - rise.value()).toFloat() / span.toFloat());
                        }
                    }
                }
            }
        }
        var dayStart = 6.0 * 3600.0;
        var dayEnd = 20.0 * 3600.0;
        return clamp((nowSec - dayStart) / (dayEnd - dayStart));
    }

    function formatCompact(v as Number) as String {
        if (v >= 10000 || v <= -10000) {
            return (v / 1000).toString() + "K";
        }
        return v.toString();
    }

    // Footer stat ids: 0 none, 1 battery, 2 steps, 3 heart rate, 4 calories, 5 body battery, 6 floors, 7 distance
    function stat(id as Number) as Array<String> {
        var info = snapInfo();
        if (id == 1) {
            var st = snapStats();
            var isChg = (st has :charging) && st.charging;
            return [st.battery.toNumber() + "%", isChg ? "CHG" : "BATT"];
        } else if (id == 2) {
            var v = (info.steps != null) ? info.steps as Number : 0;
            return [formatCompact(v), "STEPS"];
        } else if (id == 3) {
            var hr = heartRate();
            return [(hr != null) ? hr.toString() : "--", "BPM"];
        } else if (id == 4) {
            var v = (info.calories != null) ? info.calories as Number : 0;
            return [formatCompact(v), "KCAL"];
        } else if (id == 5) {
            var bb = bodyBattery();
            return [(bb != null) ? bb.toString() : "--", "BODY"];
        } else if (id == 6) {
            var v = (info.floorsClimbed != null) ? info.floorsClimbed as Number : 0;
            return [formatCompact(v), "FLR"];
        } else if (id == 7) {
            var cm = (info.distance != null) ? (info.distance as Number).toFloat() : 0.0;
            if (snapDs().distanceUnits == System.UNIT_STATUTE) {
                return [(cm / 160934.4).format("%.1f"), "MI"];
            }
            return [(cm / 100000.0).format("%.1f"), "KM"];
        }
        return ["", ""];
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
}
