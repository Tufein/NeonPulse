import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

// Complication data formatting, unit conversion, and safe offline date/clock helpers for Kintsugi.
module ComplicationStore {
    // RC-4: per-refresh-cycle platform context, captured once by beginRefresh().
    var _ctxEpoch as Number = -1;
    var _ctxStatDist as Boolean = false;
    var _ctxStatElev as Boolean = false;
    var _ctxStatTemp as Boolean = false;
    var _ctxCharging as Boolean = false;
    var _ctxStepGoal as Number = 10000;
    var _ctxFloorsGoal as Number = 10;

    function beginRefresh() as Void {
        var epoch = Time.now().value() as Number;
        if (epoch == _ctxEpoch) { return; }
        _ctxEpoch = epoch;
        var ds = System.getDeviceSettings();
        _ctxStatDist = (ds.distanceUnits == System.UNIT_STATUTE);
        _ctxStatElev = (ds has :elevationUnits) ? (ds.elevationUnits == System.UNIT_STATUTE) : _ctxStatDist;
        _ctxStatTemp = (ds.temperatureUnits == System.UNIT_STATUTE);
        var sysStats = System.getSystemStats();
        _ctxCharging = (sysStats has :charging) && sysStats.charging;
        var info = ActivityMonitor.getInfo();
        _ctxStepGoal = (info != null && info.stepGoal != null && (info.stepGoal as Number) > 0) ? (info.stepGoal as Number) : 10000;
        _ctxFloorsGoal = (info != null && (info has :floorsClimbedGoal) && info.floorsClimbedGoal != null && (info.floorsClimbedGoal as Number) > 0)
            ? (info.floorsClimbedGoal as Number) : 10;
    }

    // Single-entry format cache keyed by (type,value,unit,labels,ranges,context).
    var _fmtCacheKey as String = "";
    var _fmtCacheResult as Array<Object> = [] as Array<Object>;

    function formatCacheKey(compType as Complications.Type?, val as Complications.Value?,
                            unit as Complications.Unit or String or Null,
                            shortLbl as String?, longLbl as String?,
                            ranges as Complications.Ranges?,
                            is24 as Boolean, calGoal as Number, hrMax as Number) as String {
        var t = (compType != null) ? (compType as Number).toString() : "null";
        var v = (val != null) ? (val as Object).toString() : "null";
        var u = (unit != null) ? (unit as Object).toString() : "null";
        var rg = "null";
        if (ranges != null && ranges.size() > 0) {
            rg = ranges.size().toString() + ":" + (ranges[0] as Object).toString() + ":" + (ranges[ranges.size() - 1] as Object).toString();
        }
        return t + "|" + v + "|" + u + "|" + (shortLbl != null ? shortLbl : "") + "|" + (longLbl != null ? longLbl : "")
            + "|" + rg + "|" + (is24 ? "24" : "12")
            + "|" + (_ctxStatDist ? "1" : "0") + "|" + (_ctxStatElev ? "1" : "0") + "|" + (_ctxStatTemp ? "1" : "0")
            + "|" + calGoal.toString() + "|" + hrMax.toString() + "|" + _ctxStepGoal.toString() + "|" + _ctxFloorsGoal.toString()
            + "|" + (_ctxCharging ? "1" : "0");
    }
    function isNum(v as Object?) as Boolean {
        return (v instanceof Number) || (v instanceof Float) || (v instanceof Long) || (v instanceof Double);
    }

    function asNumber(v as Object) as Number {
        if (v instanceof Number) { return v; }
        if (v instanceof Float) { return v.toNumber(); }
        if (v instanceof Long) { return v.toNumber(); }
        if (v instanceof Double) { return v.toNumber(); }
        return 0;
    }

    function asFloat(v as Object) as Float {
        if (v instanceof Float) { return v; }
        if (v instanceof Number) { return v.toFloat(); }
        if (v instanceof Long) { return v.toFloat(); }
        if (v instanceof Double) { return v.toFloat(); }
        return 0.0;
    }

    function formatStepsShort(v as Number) as String {
        if (v < 0) { v = 0; }
        if (v >= 10000) {
            return (v / 1000).toString() + "K";
        }
        if (v >= 1000) {
            return (v.toFloat() / 1000.0).format("%.1f") + "K";
        }
        return v.toString();
    }

    function formatCompactNumber(v as Number) as String {
        if (v >= 10000 || v <= -10000) {
            return (v / 1000).toString() + "K";
        }
        return v.toString();
    }

    function trimStr(s as String, maxLen as Number) as String {
        if (s.length() <= maxLen) { return s; }
        return s.substring(0, maxLen) as String;
    }

    function fmtClock(h as Number, m as Number, is24 as Boolean) as String {
        if (h < 0) { h = 0; }
        if (m < 0) { m = 0; }
        h = h % 24;
        m = m % 60;
        if (!is24) {
            var h12 = h % 12;
            if (h12 == 0) { h12 = 12; }
            return h12.format("%d") + ":" + m.format("%02d");
        }
        return h.format("%02d") + ":" + m.format("%02d");
    }

    function fmtSecondsOfDay(sec as Number, is24 as Boolean) as String {
        if (sec < 0) { return "--"; }
        var totalMin = (sec / 60) % 1440;
        var h = totalMin / 60;
        var m = totalMin % 60;
        return fmtClock(h, m, is24);
    }

    function fmtDurationSec(sec as Number) as String {
        if (sec < 0) { return "--"; }
        var h = sec / 3600;
        var m = (sec % 3600) / 60;
        var s = sec % 60;
        if (h > 0) {
            return h.toString() + ":" + m.format("%02d");
        }
        return m.toString() + ":" + s.format("%02d");
    }

    function fmtPaceMps(mps as Float, isStatute as Boolean) as String {
        if (mps <= 0.1) { return "--"; }
        var unitDist = isStatute ? 1609.344 : 1000.0;
        var secPerUnit = (unitDist / mps).toNumber();
        var m = secPerUnit / 60;
        var s = secPerUnit % 60;
        return m.toString() + ":" + s.format("%02d");
    }

    function weatherConditionShort(cond as Number) as String {
        if (cond == Weather.CONDITION_CLEAR || cond == Weather.CONDITION_FAIR) { return "CLEAR"; }
        if (cond == Weather.CONDITION_PARTLY_CLEAR || cond == Weather.CONDITION_MOSTLY_CLEAR) { return "M.CLR"; }
        if (cond == Weather.CONDITION_PARTLY_CLOUDY || cond == Weather.CONDITION_THIN_CLOUDS) { return "P.CLD"; }
        if (cond == Weather.CONDITION_MOSTLY_CLOUDY || cond == Weather.CONDITION_CLOUDY) { return "CLOUD"; }
        if (cond == Weather.CONDITION_LIGHT_RAIN || cond == Weather.CONDITION_DRIZZLE) { return "L.RAIN"; }
        if (cond == Weather.CONDITION_RAIN || cond == Weather.CONDITION_HEAVY_RAIN) { return "RAIN"; }
        if (cond == Weather.CONDITION_LIGHT_SHOWERS || cond == Weather.CONDITION_SCATTERED_SHOWERS || cond == Weather.CONDITION_SHOWERS || cond == Weather.CONDITION_HEAVY_SHOWERS || cond == Weather.CONDITION_CHANCE_OF_SHOWERS) { return "SHWR"; }
        if (cond == Weather.CONDITION_THUNDERSTORMS || cond == Weather.CONDITION_SCATTERED_THUNDERSTORMS || cond == Weather.CONDITION_CHANCE_OF_THUNDERSTORMS || cond == Weather.CONDITION_SQUALL) { return "STORM"; }
        if (cond == Weather.CONDITION_SNOW || cond == Weather.CONDITION_LIGHT_SNOW || cond == Weather.CONDITION_HEAVY_SNOW || cond == Weather.CONDITION_FLURRIES || cond == Weather.CONDITION_CHANCE_OF_SNOW) { return "SNOW"; }
        if (cond == Weather.CONDITION_SLEET || cond == Weather.CONDITION_FREEZING_RAIN || cond == Weather.CONDITION_HAIL || cond == Weather.CONDITION_ICE || cond == Weather.CONDITION_WINTRY_MIX || cond == Weather.CONDITION_RAIN_SNOW || cond == Weather.CONDITION_LIGHT_RAIN_SNOW || cond == Weather.CONDITION_HEAVY_RAIN_SNOW || cond == Weather.CONDITION_ICE_SNOW || cond == Weather.CONDITION_CHANCE_OF_RAIN_SNOW) { return "MIX"; }
        if (cond == Weather.CONDITION_FOG || cond == Weather.CONDITION_MIST || cond == Weather.CONDITION_HAZY || cond == Weather.CONDITION_HAZE) { return "FOG"; }
        if (cond == Weather.CONDITION_WINDY) { return "WIND"; }
        return "WTHR";
    }

    function iconForType(compType as Complications.Type?) as Number {
        if (compType == null) { return Cfg.ICON_NONE; }
        var t = compType as Number;
        if (t == Complications.COMPLICATION_TYPE_BATTERY || t == Complications.COMPLICATION_TYPE_SOLAR_INPUT) {
            return Cfg.ICON_BATT;
        }
        if (t == Complications.COMPLICATION_TYPE_STEPS || t == Complications.COMPLICATION_TYPE_WHEELCHAIR_PUSHES) {
            return Cfg.ICON_STEPS;
        }
        if (t == Complications.COMPLICATION_TYPE_HEART_RATE || t == Complications.COMPLICATION_TYPE_PULSE_OX || t == Complications.COMPLICATION_TYPE_RESPIRATION_RATE) {
            return Cfg.ICON_HR;
        }
        if (t == Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE || t == Complications.COMPLICATION_TYPE_HIGH_LOW_TEMPERATURE) {
            return Cfg.ICON_TEMP;
        }
        if (t == Complications.COMPLICATION_TYPE_BODY_BATTERY || t == Complications.COMPLICATION_TYPE_STRESS || t == Complications.COMPLICATION_TYPE_RECOVERY_TIME || t == 42) {
            return Cfg.ICON_BODY;
        }
        if (t == Complications.COMPLICATION_TYPE_CALORIES || t == Complications.COMPLICATION_TYPE_INTENSITY_MINUTES) {
            return Cfg.ICON_CAL;
        }
        if (t == Complications.COMPLICATION_TYPE_CURRENT_WEATHER ||
            t == Complications.COMPLICATION_TYPE_FORECAST_WEATHER_1DAY ||
            t == Complications.COMPLICATION_TYPE_FORECAST_WEATHER_2DAY ||
            t == Complications.COMPLICATION_TYPE_FORECAST_WEATHER_3DAY) {
            return Cfg.ICON_WEATHER;
        }
        if (t == Complications.COMPLICATION_TYPE_SUNRISE ||
            t == Complications.COMPLICATION_TYPE_SUNSET ||
            t == Complications.COMPLICATION_TYPE_DATE ||
            t == Complications.COMPLICATION_TYPE_WEEKDAY_MONTHDAY ||
            t == Complications.COMPLICATION_TYPE_CALENDAR_EVENTS) {
            return Cfg.ICON_TIME;
        }
        if (t == Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT) {
            return Cfg.ICON_MSG;
        }
        if (t == Complications.COMPLICATION_TYPE_INVALID) {
            return Cfg.ICON_TREND;
        }
        return Cfg.ICON_TREND;
    }

    function defaultLabelForType(compType as Complications.Type?) as String {
        if (compType == null) { return "DATA"; }
        var t = compType as Number;
        if (t == Complications.COMPLICATION_TYPE_BATTERY) { return "BAT"; }
        if (t == Complications.COMPLICATION_TYPE_STEPS) { return "STEPS"; }
        if (t == Complications.COMPLICATION_TYPE_CALORIES) { return "KCAL"; }
        if (t == Complications.COMPLICATION_TYPE_FLOORS_CLIMBED) { return "FLR"; }
        if (t == Complications.COMPLICATION_TYPE_INTENSITY_MINUTES) { return "ACT"; }
        if (t == Complications.COMPLICATION_TYPE_DATE) { return "DATE"; }
        if (t == Complications.COMPLICATION_TYPE_WEEKDAY_MONTHDAY) { return "DAY"; }
        if (t == Complications.COMPLICATION_TYPE_CURRENT_WEATHER) { return "WTHR"; }
        if (t == Complications.COMPLICATION_TYPE_FORECAST_WEATHER_1DAY) { return "+1D"; }
        if (t == Complications.COMPLICATION_TYPE_FORECAST_WEATHER_2DAY) { return "+2D"; }
        if (t == Complications.COMPLICATION_TYPE_FORECAST_WEATHER_3DAY) { return "+3D"; }
        if (t == Complications.COMPLICATION_TYPE_CALENDAR_EVENTS) { return "CAL"; }
        if (t == Complications.COMPLICATION_TYPE_SUNRISE) { return "RISE"; }
        if (t == Complications.COMPLICATION_TYPE_SUNSET) { return "SET"; }
        if (t == Complications.COMPLICATION_TYPE_ALTITUDE) { return "ALT"; }
        if (t == Complications.COMPLICATION_TYPE_SEA_LEVEL_PRESSURE) { return "HPA"; }
        if (t == Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT) { return "MSG"; }
        if (t == Complications.COMPLICATION_TYPE_HEART_RATE) { return "HR"; }
        if (t == Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE) { return "RUN"; }
        if (t == Complications.COMPLICATION_TYPE_WEEKLY_BIKE_DISTANCE) { return "BIKE"; }
        if (t == Complications.COMPLICATION_TYPE_RECOVERY_TIME) { return "REC"; }
        if (t == Complications.COMPLICATION_TYPE_STRESS) { return "STR"; }
        if (t == Complications.COMPLICATION_TYPE_BODY_BATTERY) { return "BODY"; }
        if (t == Complications.COMPLICATION_TYPE_VO2MAX_RUN || t == Complications.COMPLICATION_TYPE_VO2MAX_BIKE) { return "VO2"; }
        if (t == Complications.COMPLICATION_TYPE_TRAINING_STATUS) { return "TRN"; }
        if (t == Complications.COMPLICATION_TYPE_RACE_PREDICTOR_5K) { return "5K"; }
        if (t == Complications.COMPLICATION_TYPE_RACE_PREDICTOR_10K) { return "10K"; }
        if (t == Complications.COMPLICATION_TYPE_RACE_PREDICTOR_HALF_MARATHON) { return "HM"; }
        if (t == Complications.COMPLICATION_TYPE_RACE_PREDICTOR_MARATHON) { return "MAR"; }
        if (t == Complications.COMPLICATION_TYPE_RACE_PACE_PREDICTOR_5K) { return "P5K"; }
        if (t == Complications.COMPLICATION_TYPE_RACE_PACE_PREDICTOR_10K) { return "P10"; }
        if (t == Complications.COMPLICATION_TYPE_RACE_PACE_PREDICTOR_HALF_MARATHON) { return "PHM"; }
        if (t == Complications.COMPLICATION_TYPE_RACE_PACE_PREDICTOR_MARATHON) { return "PMR"; }
        if (t == Complications.COMPLICATION_TYPE_PULSE_OX) { return "SPO2"; }
        if (t == Complications.COMPLICATION_TYPE_RESPIRATION_RATE) { return "RESP"; }
        if (t == Complications.COMPLICATION_TYPE_SOLAR_INPUT) { return "SOL"; }
        if (t == Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE) { return "TEMP"; }
        if (t == Complications.COMPLICATION_TYPE_HIGH_LOW_TEMPERATURE) { return "HI/LO"; }
        if (t == Complications.COMPLICATION_TYPE_WHEELCHAIR_PUSHES) { return "PUSH"; }
        if (t == Complications.COMPLICATION_TYPE_LAST_GOLF_ROUND_SCORE) { return "GOLF"; }
        if (t == 42) { return "SLEEP"; } // COMPLICATION_TYPE_SLEEP_SCORE (API 6.0.2)
        return "APP";
    }

    function formatCustomUnitValue(numVal as Float, unit as Complications.Unit or String or Null,
                                   isStatDist as Boolean, isStatElev as Boolean, isStatTemp as Boolean) as String {
        if (unit == null) {
            return formatCompactNumber(numVal.toNumber());
        }
        if (unit instanceof String) {
            var uStr = unit as String;
            if (uStr.length() == 0) {
                return formatCompactNumber(numVal.toNumber());
            }
            var baseStr = formatCompactNumber(numVal.toNumber());
            return trimStr(baseStr + uStr, 8);
        }
        var uEnum = unit as Number;
        if (uEnum == Complications.UNIT_DISTANCE) {
            if (isStatDist) {
                return (numVal / 1609.344).format("%.1f") + "m";
            }
            return (numVal / 1000.0).format("%.1f") + "k";
        }
        if (uEnum == Complications.UNIT_ELEVATION || uEnum == Complications.UNIT_HEIGHT) {
            if (isStatElev) {
                var ft = numVal * 3.28084;
                if (ft >= 10000.0 || ft <= -10000.0) {
                    return (ft / 1000.0).toNumber().toString() + "kft";
                }
                return ft.toNumber().toString() + "ft";
            }
            if (numVal >= 10000.0 || numVal <= -10000.0) {
                return (numVal / 1000.0).toNumber().toString() + "km";
            }
            return numVal.toNumber().toString() + "m";
        }
        if (uEnum == Complications.UNIT_SPEED) {
            if (isStatDist) {
                return (numVal * 2.23694).format("%.1f");
            }
            return (numVal * 3.6).format("%.1f");
        }
        if (uEnum == Complications.UNIT_TEMPERATURE) {
            var deg = isStatTemp ? (numVal * 9.0 / 5.0 + 32.0) : numVal;
            return deg.toNumber().toString() + "°";
        }
        if (uEnum == Complications.UNIT_WEIGHT) {
            if (isStatDist) {
                return (numVal / 453.59237).format("%.0f") + "lb";
            }
            return (numVal / 1000.0).format("%.1f") + "kg";
        }
        return formatCompactNumber(numVal.toNumber());
    }

    // Formats a complication snapshot into [valueText, labelText, progressFrac (-1 if none), isLowBattAlert].
    // Works with live Complications.Complication objects and null/missing states cleanly.
    function formatParts(compType as Complications.Type?, val as Complications.Value?,
                         unit as Complications.Unit or String or Null,
                         shortLbl as String?, longLbl as String?,
                         ranges as Complications.Ranges?,
                         is24 as Boolean, isStatDist as Boolean, isStatElev as Boolean, isStatTemp as Boolean,
                         calGoal as Number, hrMax as Number, stepGoal as Number, floorsGoal as Number,
                         isCharging as Boolean) as Array<Object> {
        var lbl = defaultLabelForType(compType);
        var t = (compType != null) ? (compType as Number) : 0;

        if (t == Complications.COMPLICATION_TYPE_INVALID || compType == null) {
            if (shortLbl != null && shortLbl.length() > 0) {
                lbl = trimStr(shortLbl.toUpper(), 6);
            } else if (longLbl != null && longLbl.length() > 0) {
                lbl = trimStr(longLbl.toUpper(), 6);
            }
        }

        var icon = iconForType(compType);
        if (val == null) {
            return ["--", lbl, -1.0, false, icon];
        }

        var frac = -1.0;
        var lowAlert = false;
        var txt = "--";
        var numOk = isNum(val);

        if (t == Complications.COMPLICATION_TYPE_BATTERY && numOk) {
            var pct = asNumber(val);
            if (pct < 0) { pct = 0; }
            if (pct > 100) { pct = 100; }
            txt = pct.toString() + "%";
            lbl = isCharging ? "CHG" : "BAT";
            frac = Cfg.clamp01(pct.toFloat() / 100.0);
            lowAlert = (!isCharging && pct <= 20);
        } else if (t == Complications.COMPLICATION_TYPE_STEPS && numOk) {
            var st = asNumber(val);
            txt = formatStepsShort(st);
            var sg = (stepGoal > 0) ? stepGoal : 10000;
            frac = Cfg.clamp01(st.toFloat() / sg.toFloat());
        } else if (t == Complications.COMPLICATION_TYPE_WHEELCHAIR_PUSHES && numOk) {
            var pu = asNumber(val);
            txt = formatStepsShort(pu);
            frac = Cfg.clamp01(pu.toFloat() / 5000.0);
        } else if (t == Complications.COMPLICATION_TYPE_CALORIES && numOk) {
            var cal = asNumber(val);
            txt = formatCompactNumber(cal);
            var cg = (calGoal > 0) ? calGoal : 2400;
            frac = Cfg.clamp01(cal.toFloat() / cg.toFloat());
        } else if (t == Complications.COMPLICATION_TYPE_FLOORS_CLIMBED && numOk) {
            var fl = asNumber(val);
            txt = fl.toString();
            var fg = (floorsGoal > 0) ? floorsGoal : 10;
            frac = Cfg.clamp01(fl.toFloat() / fg.toFloat());
        } else if (t == Complications.COMPLICATION_TYPE_INTENSITY_MINUTES && numOk) {
            var im = asNumber(val);
            txt = im.toString();
            frac = Cfg.clamp01(im.toFloat() / 150.0);
        } else if (t == Complications.COMPLICATION_TYPE_HEART_RATE && numOk) {
            var hr = asNumber(val);
            txt = hr.toString();
            var mx = hrMax.toFloat();
            if (mx < 120.0) { mx = 120.0; }
            if (mx > 220.0) { mx = 220.0; }
            frac = Cfg.clamp01((hr.toFloat() - 40.0) / (mx - 40.0));
        } else if (t == Complications.COMPLICATION_TYPE_BODY_BATTERY && numOk) {
            var bb = asNumber(val);
            txt = bb.toString();
            frac = Cfg.clamp01(bb.toFloat() / 100.0);
        } else if (t == Complications.COMPLICATION_TYPE_STRESS && numOk) {
            var sr = asNumber(val);
            txt = sr.toString();
            frac = Cfg.clamp01(sr.toFloat() / 100.0);
        } else if (t == Complications.COMPLICATION_TYPE_PULSE_OX && numOk) {
            var ox = asNumber(val);
            txt = ox.toString() + "%";
            frac = Cfg.clamp01(ox.toFloat() / 100.0);
        } else if (t == Complications.COMPLICATION_TYPE_SOLAR_INPUT && numOk) {
            var sol = asNumber(val);
            txt = sol.toString() + "%";
            frac = Cfg.clamp01(sol.toFloat() / 100.0);
        } else if (t == 42 && numOk) {
            var slp = asNumber(val);
            txt = slp.toString();
            frac = Cfg.clamp01(slp.toFloat() / 100.0);
        } else if (t == Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT && numOk) {
            var n = asNumber(val);
            txt = n.toString();
            frac = (n > 0) ? 1.0 : 0.0;
        } else if (t == Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE && numOk) {
            var degC = asFloat(val);
            var deg = isStatTemp ? (degC * 9.0 / 5.0 + 32.0) : degC;
            txt = deg.toNumber().toString() + "°";
        } else if ((t == Complications.COMPLICATION_TYPE_SUNRISE || t == Complications.COMPLICATION_TYPE_SUNSET) && numOk) {
            txt = fmtSecondsOfDay(asNumber(val), is24);
        } else if (t == Complications.COMPLICATION_TYPE_ALTITUDE && numOk) {
            var altM = asFloat(val);
            if (isStatElev) {
                var ft = altM * 3.28084;
                txt = (ft >= 10000.0 || ft <= -10000.0)
                    ? ((ft / 1000.0).toNumber().toString() + "kft")
                    : (ft.toNumber().toString() + "ft");
            } else {
                txt = (altM >= 10000.0 || altM <= -10000.0)
                    ? ((altM / 1000.0).toNumber().toString() + "km")
                    : (altM.toNumber().toString() + "m");
            }
        } else if (t == Complications.COMPLICATION_TYPE_SEA_LEVEL_PRESSURE && numOk) {
            var pa = asFloat(val);
            txt = (pa / 100.0).toNumber().toString();
        } else if ((t == Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE || t == Complications.COMPLICATION_TYPE_WEEKLY_BIKE_DISTANCE) && numOk) {
            var distM = asFloat(val);
            txt = isStatDist ? ((distM / 1609.344).format("%.1f") + "m") : ((distM / 1000.0).format("%.1f") + "k");
        } else if (t == Complications.COMPLICATION_TYPE_RECOVERY_TIME && numOk) {
            var mins = asNumber(val);
            txt = (mins >= 60) ? (((mins + 30) / 60).toString() + "H") : (mins.toString() + "M");
        } else if ((t == Complications.COMPLICATION_TYPE_VO2MAX_RUN || t == Complications.COMPLICATION_TYPE_VO2MAX_BIKE) && numOk) {
            var vo = asNumber(val);
            txt = vo.toString();
            frac = Cfg.clamp01(vo.toFloat() / 80.0);
        } else if (t == Complications.COMPLICATION_TYPE_RESPIRATION_RATE && numOk) {
            txt = asNumber(val).toString();
        } else if ((t == Complications.COMPLICATION_TYPE_CURRENT_WEATHER ||
                    t == Complications.COMPLICATION_TYPE_FORECAST_WEATHER_1DAY ||
                    t == Complications.COMPLICATION_TYPE_FORECAST_WEATHER_2DAY ||
                    t == Complications.COMPLICATION_TYPE_FORECAST_WEATHER_3DAY) && numOk) {
            txt = weatherConditionShort(asNumber(val));
        } else if ((t == Complications.COMPLICATION_TYPE_RACE_PREDICTOR_5K ||
                    t == Complications.COMPLICATION_TYPE_RACE_PREDICTOR_10K ||
                    t == Complications.COMPLICATION_TYPE_RACE_PREDICTOR_HALF_MARATHON ||
                    t == Complications.COMPLICATION_TYPE_RACE_PREDICTOR_MARATHON) && numOk) {
            txt = fmtDurationSec(asNumber(val));
        } else if ((t == Complications.COMPLICATION_TYPE_RACE_PACE_PREDICTOR_5K ||
                    t == Complications.COMPLICATION_TYPE_RACE_PACE_PREDICTOR_10K ||
                    t == Complications.COMPLICATION_TYPE_RACE_PACE_PREDICTOR_HALF_MARATHON ||
                    t == Complications.COMPLICATION_TYPE_RACE_PACE_PREDICTOR_MARATHON) && numOk) {
            txt = fmtPaceMps(asFloat(val), isStatDist);
        } else if (val instanceof String) {
            var s = (val as String).toUpper();
            txt = (s.length() > 0) ? trimStr(s, 7) : "--";
        } else if (numOk) {
            var fv = asFloat(val);
            txt = formatCustomUnitValue(fv, unit, isStatDist, isStatElev, isStatTemp);
            if (ranges != null && ranges.size() >= 2) {
                var lo = asFloat(ranges[0] as Object);
                var hi = asFloat(ranges[ranges.size() - 1] as Object);
                if (hi > lo) {
                    frac = Cfg.clamp01((fv - lo) / (hi - lo));
                }
            }
        }

        return [txt, lbl, frac, lowAlert, icon];
    }

    // Safely fetches and formats a live Complication by its Complications.Id.
    // Never throws: catches ComplicationNotFoundException and null values gracefully.
    function readLive(compId as Complications.Id?, is24 as Boolean, calGoal as Number, hrMax as Number) as Array<Object> {
        if (compId == null) {
            return ["--", "EMPTY", -1.0, false, Cfg.ICON_NONE];
        }
        beginRefresh();
        var isStatDist = _ctxStatDist;
        var isStatElev = _ctxStatElev;
        var isStatTemp = _ctxStatTemp;
        var isCharging = _ctxCharging;
        var stepGoal = _ctxStepGoal;
        var floorsGoal = _ctxFloorsGoal;

        try {
            var c = Complications.getComplication(compId);
            var key = formatCacheKey(c.getType(), c.value, c.unit, c.shortLabel, c.longLabel, c.ranges, is24, calGoal, hrMax);
            if (_fmtCacheResult.size() > 0 && _fmtCacheKey.equals(key)) {
                return _fmtCacheResult;
            }
            var formatted = formatParts(
                c.getType(), c.value, c.unit, c.shortLabel, c.longLabel, c.ranges,
                is24, isStatDist, isStatElev, isStatTemp,
                calGoal, hrMax, stepGoal, floorsGoal, isCharging
            );
            _fmtCacheKey = key;
            _fmtCacheResult = formatted;
            return formatted;
        } catch (e instanceof Complications.ComplicationNotFoundException) {
            var ct = compId.getType();
            return ["--", defaultLabelForType(ct), -1.0, false, iconForType(ct)];
        } catch (e) {
            var ct2 = compId.getType();
            return ["--", defaultLabelForType(ct2), -1.0, false, iconForType(ct2)];
        }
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
