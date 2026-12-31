import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Solstice: minimalist analog-digital watch face with top solar daylight arc,
// slender sweeping analog hands, centered digital time below, and a three-stat footer.
// Coordinates are designed in 454x454 logical pixels and scaled by dc.getWidth() / 454.0.
class FaceView extends WatchUi.WatchFace {
    // ~15 fps (above Garmin's 50 ms minimum timer interval) for smooth sweep & solar pulse.
    private const ANIM_INTERVAL_MS = 67;
    private const SUN_PULSE_PERIOD_MS = 3600;
    private const SUN_DRIFT_PERIOD_MS = 4800;
    private const SUN_CACHE_MS = 60000;
    private const TWO_PI = 6.283185307179586;

    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;

    // Lifecycle & animation state
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Fonts
    private var _fontW as Number = -1;
    private var _digFont as VectorFont? = null;
    private var _digBigFont as VectorFont? = null;
    private var _aodDigBigFont as VectorFont? = null;
    private var _digSecFont as VectorFont? = null;
    private var _ampmFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _statValFont as VectorFont? = null;
    private var _statLblFont as VectorFont? = null;
    private var _aodDigFont as VectorFont? = null;

    // Cached settings & pre-dimmed palette colors (zero property lookups per frame)
    private var _cfgReady as Boolean = false;
    private var _acc as Number = 0xF4B860;
    private var _pri as Number = 0xF7F2E8;
    private var _sec as Number = 0x8F877B;
    private var _bg as Number = 0x000000;
    private var _secDim90 as Number = 0;
    private var _secDim72 as Number = 0;
    private var _secDim56 as Number = 0;
    private var _secDim45 as Number = 0;
    private var _secDim42 as Number = 0;
    private var _secDim40 as Number = 0;
    private var _secDim30 as Number = 0;
    private var _lblCol as Number = 0xACA59A;
    private var _lblDim55 as Number = 0;
    private var _priDim50 as Number = 0;
    private var _accDim45 as Number = 0;
    private var _accDim24 as Number = 0;
    private var _dialStyle as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _showDigital as Boolean = true;
    private var _showDate as Boolean = true;
    private var _timeFormat as Number = 0;
    private var _dateFormat as Number = 0;
    private var _aodMode as Number = 0;
    private var _burnInShift as Boolean = true;
    private var _footIds as Array<Number> = [1, 2, 3];

    // Cached metrics & formatted labels (refreshed <= 1 Hz; weather/sun <= 1/min)
    private var _lastMetricSec as Number = -1;
    private var _sunCacheMs as Number = -1;
    private var _sunCacheMin as Number = -1;
    private var _sunFrac as Float = 0.5;
    private var _lastDateKey as Number = -1;
    private var _dateText as String = "";
    private var _lastTimeKey as Number = -1;
    private var _timeText as String = "";
    private var _is24 as Boolean = true;
    private var _ampmText as String = "";
    private var _secText as String = "00";
    private var _footVals as Array<String> = ["", "", ""];
    private var _footLbls as Array<String> = ["", "", ""];
    private var _footLowBatt as Array<Boolean> = [false, false, false];

    // Reusable 4-vertex polygon buffer to avoid per-frame allocations in drawTaperedHand.
    private var _handPts as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        _handPts = [
            [0.0, 0.0],
            [0.0, 0.0],
            [0.0, 0.0],
            [0.0, 0.0]
        ];
        _animAnchorMs = System.getTimer();
        _secAnchorMs = _animAnchorMs;
        refreshSettings();
    }

    function onShow() as Void {
        _visible = true;
        refreshSettings();
        if (!_lowPower) {
            startAnim();
        }
    }

    function onHide() as Void {
        _visible = false;
        stopAnim();
    }

    function onEnterSleep() as Void {
        _lowPower = true;
        stopAnim();
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _lowPower = false;
        _lastSec = -1;
        _lastMetricSec = -1;
        _sunCacheMs = -1;
        _lastDateKey = -1;
        _lastTimeKey = -1;
        if (_visible) {
            startAnim();
        }
        WatchUi.requestUpdate();
    }

    function onAnimTick() as Void {
        if (!_visible || _lowPower) {
            stopAnim();
            return;
        }
        WatchUi.requestUpdate();
    }

    private function startAnim() as Void {
        if (_timerRunning || !_visible || _lowPower) {
            return;
        }
        var nowMs = System.getTimer();
        _animAnchorMs = nowMs;
        _secAnchorMs = nowMs;
        _lastSec = -1;
        if (_animTimer == null) {
            _animTimer = new Timer.Timer();
        }
        // Guard against OS sleep-transition races where Timer.start() is disallowed.
        _timerRunning = true;
        try {
            (_animTimer as Timer.Timer).start(method(:onAnimTick), ANIM_INTERVAL_MS, true);
        } catch (e) {
            _timerRunning = false;
        }
    }

    public function stopAnim() as Void {
        var wasRunning = _timerRunning;
        _timerRunning = false;
        if (wasRunning && _animTimer != null) {
            (_animTimer as Timer.Timer).stop();
        }
    }

    public function refreshSettings() as Void {
        _acc = Cfg.accent();
        _pri = Cfg.primary();
        _sec = Cfg.secondary();
        _bg = Cfg.background();
        _secDim90 = Cfg.dim(_sec, 0.90);
        _secDim72 = Cfg.dim(_sec, 0.72);
        _secDim56 = Cfg.dim(_sec, 0.56);
        _secDim45 = Cfg.dim(_sec, 0.45);
        _secDim42 = Cfg.dim(_sec, 0.42);
        _secDim40 = Cfg.dim(_sec, 0.40);
        _secDim30 = Cfg.dim(_sec, 0.30);
        _lblCol = Cfg.lerp(_sec, _pri, 0.28);
        _lblDim55 = Cfg.dim(_lblCol, 0.55);
        _priDim50 = Cfg.dim(_pri, 0.5);
        _accDim45 = Cfg.dim(_acc, 0.45);
        _accDim24 = Cfg.dim(_acc, 0.24);
        _dialStyle = Cfg.num("DialStyle", 0);
        _showSeconds = Cfg.flag("ShowSeconds", true);
        _showDigital = Cfg.flag("ShowDigital", true);
        _showDate = Cfg.flag("ShowDate", true);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _dateFormat = Cfg.num("DateFormat", 0);
        _aodMode = Cfg.num("AodMode", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _footIds[0] = Cfg.num("Foot1", 1);
        _footIds[1] = Cfg.num("Foot2", 2);
        _footIds[2] = Cfg.num("Foot3", 3);
        _cfgReady = true;
        _lastMetricSec = -1;
        _sunCacheMs = -1;
        _lastDateKey = -1;
        _lastTimeKey = -1;
    }

    private function refreshCaches(ct as System.ClockTime, nowMs as Number) as Void {
        if (!_cfgReady) {
            refreshSettings();
        }
        var timeKey = ct.hour * 60 + ct.min;
        if (timeKey != _lastTimeKey) {
            _lastTimeKey = timeKey;
            _is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
            _timeText = formatTime(ct);
            _ampmText = _is24 ? "" : ((ct.hour >= 12) ? "PM" : "AM");
        }
        if (timeKey != _lastDateKey) {
            _lastDateKey = timeKey;
            if (_showDate) {
                _dateText = Metrics.dateLabel(_dateFormat);
            }
        }
        // Cache sunrise/sunset lookup so Weather APIs run at most once per minute.
        var sunElapsed = nowMs - _sunCacheMs;
        if (_sunCacheMs < 0 || sunElapsed < 0 || sunElapsed >= SUN_CACHE_MS || ct.min != _sunCacheMin) {
            _sunCacheMs = nowMs;
            _sunCacheMin = ct.min;
            _sunFrac = Metrics.daylightFraction();
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            _secText = ct.sec.format("%02d");
            var stats = System.getSystemStats();
            var isLowBatt = !((stats has :charging) && stats.charging) && stats.battery <= 20;
            for (var i = 0; i < 3; i++) {
                var id = _footIds[i];
                if (id == 0) {
                    _footVals[i] = "";
                    _footLbls[i] = "";
                    _footLowBatt[i] = false;
                } else {
                    var st = Metrics.stat(id);
                    _footVals[i] = st[0];
                    _footLbls[i] = st[1];
                    _footLowBatt[i] = (id == 1 && isLowBatt);
                }
            }
        }
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _digFont = vfont(false, 50.0, w);
        _digBigFont = vfont(true, 98.0, w);
        _aodDigBigFont = vfont(false, 84.0, w);
        _digSecFont = vfont(true, 22.0, w);
        _ampmFont = vfont(true, 16.0, w);
        _aodDigFont = vfont(false, 42.0, w);
        _dateFont = vfont(true, 18.0, w);
        _statValFont = vfont(true, 25.0, w);
        _statLblFont = vfont(true, 16.0, w);
    }

    private function vfont(bold as Boolean, size as Float, w as Number) as VectorFont? {
        var faces = bold ? ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"]
                         : ["RobotoCondensedRegular", "RobotoCondensedBold", "RobotoRegular"];
        return Graphics.getVectorFont({ :face => faces, :size => (size * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fallback as FontType) as FontType {
        return (v != null) ? v : fallback;
    }

    private function px(cx as Number, deg as Float, r as Float) as Float {
        return (cx + Math.cos(Math.toRadians(deg)) * r).toFloat();
    }

    private function py(cy as Number, deg as Float, r as Float) as Float {
        return (cy - Math.sin(Math.toRadians(deg)) * r).toFloat();
    }

    private function norm(a as Number) as Number {
        return ((a % 360) + 360) % 360;
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var cx = w / 2;
        var cy = dc.getHeight() / 2;
        var s = w / 454.0;
        loadFonts(w);
        if (!_cfgReady) {
            refreshSettings();
        }

        var ct = System.getClockTime();
        if (_lowPower) {
            stopAnim();
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
            dc.clear();
            if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
            if (_dialStyle == 1) {
                drawLowPowerDigital(dc, cx, cy, s, ct);
            } else {
                drawLowPower(dc, cx, cy, s, ct);
            }
            return;
        }

        var nowMs = System.getTimer();
        refreshCaches(ct, nowMs);

        // Anchor monotonic sub-second elapsed time to each observed ClockTime second tick
        // so the sweeping hand never jumps backwards or drifts relative to real seconds.
        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0) {
            _secAnchorMs = nowMs;
            subMs = 0;
        } else if (subMs > 999) {
            subMs = 999;
        }
        var subSec = subMs / 1000.0;

        // Rollover-safe elapsed time for smooth continuous solar marker breathing & drift.
        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) {
            _animAnchorMs = nowMs;
            animMs = 0;
        }
        var pulsePhase = (animMs % SUN_PULSE_PERIOD_MS).toFloat() / SUN_PULSE_PERIOD_MS.toFloat();
        var sunPulse = (0.5 - 0.5 * Math.cos(pulsePhase * TWO_PI)).toFloat();
        var driftPhase = (animMs % SUN_DRIFT_PERIOD_MS).toFloat() / SUN_DRIFT_PERIOD_MS.toFloat();
        var sunDriftDeg = (Math.sin(driftPhase * TWO_PI) * 0.6).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        drawIndices(dc, cx, cy, s);
        drawSolarArc(dc, cx, cy, s, sunPulse, sunDriftDeg);

        if (_dialStyle == 1) {
            drawDigitalFace(dc, cx, cy, s, ct, subSec, sunPulse);
            return;
        }

        if (_showDate) {
            dc.setColor(_lblCol, CLEAR);
            dc.drawText(cx, (132 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
        }

        if (_showDigital) {
            dc.setColor(_pri, CLEAR);
            dc.drawText(cx, (306 * s).toNumber(), pick(_digFont, Graphics.FONT_NUMBER_MILD), _timeText, JUST);
        }

        drawFooter(dc, cx, s);
        drawHands(dc, cx, cy, s, ct, subSec);
    }

    private function drawIndices(dc as Dc, cx as Number, cy as Number, s as Float) as Void {
        var outer = 217 * s;
        var cardPen = (3 * s).toNumber();
        var hrPen = (2 * s).toNumber();
        if (cardPen < 1) { cardPen = 1; }
        if (hrPen < 1) { hrPen = 1; }
        for (var i = 0; i < 60; i++) {
            var deg = (90 - i * 6).toFloat();
            if (i % 5 == 0) {
                var cardinal = (i % 15 == 0);
                var inner = (cardinal ? 195 : 204) * s;
                dc.setPenWidth(cardinal ? cardPen : hrPen);
                dc.setColor(cardinal ? _pri : _secDim90, CLEAR);
                dc.drawLine(px(cx, deg, inner), py(cy, deg, inner), px(cx, deg, outer), py(cy, deg, outer));
            } else {
                dc.setColor(_secDim56, CLEAR);
                dc.fillCircle(px(cx, deg, 212 * s), py(cy, deg, 212 * s), 1.8 * s);
            }
        }
    }

    // Semi-circular daylight/solar arc spanning the upper dial (162 -> 18 degrees).
    private function drawSolarArc(dc as Dc, cx as Number, cy as Number, s as Float,
                                  sunPulse as Float, sunDriftDeg as Float) as Void {
        var r = (158 * s).toNumber();
        var startDeg = 162;
        var endDeg = 18;
        var span = startDeg - endDeg;
        var frac = _sunFrac;
        var pen = (5 * s).toNumber();
        if (pen < 2) { pen = 2; }
        var tickPen = (2 * s).toNumber();
        if (tickPen < 1) { tickPen = 1; }

        // Dim full horizon track
        dc.setPenWidth(pen);
        dc.setColor(_secDim42, CLEAR);
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, norm(startDeg), norm(endDeg));

        // Horizon anchor ticks
        dc.setPenWidth(tickPen);
        dc.setColor(_secDim72, CLEAR);
        dc.drawLine(px(cx, startDeg.toFloat(), r - 8 * s), py(cy, startDeg.toFloat(), r - 8 * s),
                    px(cx, startDeg.toFloat(), r + 8 * s), py(cy, startDeg.toFloat(), r + 8 * s));
        dc.drawLine(px(cx, endDeg.toFloat(), r - 8 * s), py(cy, endDeg.toFloat(), r - 8 * s),
                    px(cx, endDeg.toFloat(), r + 8 * s), py(cy, endDeg.toFloat(), r + 8 * s));

        // Elapsed warm solar segment (guard against equal start/end which draws 360 deg).
        var sunDeg = startDeg - span * frac;
        var normStart = norm(startDeg);
        var normSun = norm(sunDeg.toNumber());
        if (frac > 0.01 && normSun != normStart) {
            dc.setPenWidth(pen);
            dc.setColor(_acc, CLEAR);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, normStart, normSun);
        }

        // Gently breathing and drifting sun marker kept strictly inside the horizon arc.
        var sunDrawDeg = sunDeg + sunDriftDeg;
        if (sunDrawDeg > startDeg.toFloat()) { sunDrawDeg = startDeg.toFloat(); }
        if (sunDrawDeg < endDeg.toFloat()) { sunDrawDeg = endDeg.toFloat(); }
        var sx = px(cx, sunDrawDeg, r.toFloat());
        var sy = py(cy, sunDrawDeg, r.toFloat());
        dc.setColor(Cfg.dim(_acc, 0.20 + 0.18 * sunPulse), CLEAR);
        dc.fillCircle(sx, sy, (11.0 + 3.5 * sunPulse) * s);
        dc.setColor(_acc, CLEAR);
        dc.fillCircle(sx, sy, (5.5 + 1.0 * sunPulse) * s);
        dc.setColor(0xFFFFFF, CLEAR);
        dc.fillCircle(sx, sy, (2.3 + 0.4 * sunPulse) * s);
    }

    private function drawFooter(dc as Dc, cx as Number, s as Float) as Void {
        var stepX = (94 * s).toNumber();
        var yVal = (365 * s).toNumber();
        var yLbl = (391 * s).toNumber();

        // Crisp horizontal hairline above footer
        dc.setPenWidth(1);
        dc.setColor(_secDim45, CLEAR);
        dc.drawLine(cx - (134 * s).toNumber(), (340 * s).toNumber(), cx + (134 * s).toNumber(), (340 * s).toNumber());

        // Vertical separators
        dc.drawLine(cx - (47 * s).toNumber(), (351 * s).toNumber(), cx - (47 * s).toNumber(), (400 * s).toNumber());
        dc.drawLine(cx + (47 * s).toNumber(), (351 * s).toNumber(), cx + (47 * s).toNumber(), (400 * s).toNumber());

        var valFont = pick(_statValFont, Graphics.FONT_XTINY);
        var lblFont = pick(_statLblFont, Graphics.FONT_XTINY);
        for (var i = 0; i < 3; i++) {
            if (_footIds[i] == 0) { continue; }
            var x = cx + (i - 1) * stepX;
            dc.setColor(_footLowBatt[i] ? 0xFF4D5A : (i == 0 ? _acc : _pri), CLEAR);
            dc.drawText(x, yVal, valFont, _footVals[i], JUST);
            dc.setColor(_lblCol, CLEAR);
            dc.drawText(x, yLbl, lblFont, _footLbls[i], JUST);
        }
    }

    private function drawTaperedHand(dc as Dc, cx as Number, cy as Number, deg as Float,
                                     len as Float, tail as Float, wBase as Float, wTip as Float, col as Number) as Void {
        var rad = Math.toRadians(deg);
        var ux = Math.cos(rad);
        var uy = -Math.sin(rad);
        var nx = -uy;
        var ny = ux;
        var p0 = _handPts[0];
        var p1 = _handPts[1];
        var p2 = _handPts[2];
        var p3 = _handPts[3];
        p0[0] = cx - ux * tail + nx * wBase;
        p0[1] = cy - uy * tail + ny * wBase;
        p1[0] = cx + ux * len + nx * wTip;
        p1[1] = cy + uy * len + ny * wTip;
        p2[0] = cx + ux * len - nx * wTip;
        p2[1] = cy + uy * len - ny * wTip;
        p3[0] = cx - ux * tail - nx * wBase;
        p3[1] = cy - uy * tail - ny * wBase;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_handPts as Array<Point2D>);
    }

    private function drawHands(dc as Dc, cx as Number, cy as Number, s as Float,
                               ct as System.ClockTime, subSec as Float) as Void {
        var secVal = ct.sec + subSec;
        var minDeg = 90.0 - (ct.min + secVal / 60.0) * 6.0;
        var hrDeg = 90.0 - ((ct.hour % 12) + ct.min / 60.0 + secVal / 3600.0) * 30.0;

        // Subtle dark halo under hands so they stay crisp over the digital/date labels
        drawTaperedHand(dc, cx, cy, hrDeg, 108 * s, 20 * s, 6.5 * s, 4.0 * s, _bg);
        drawTaperedHand(dc, cx, cy, hrDeg, 106 * s, 18 * s, 4.8 * s, 2.6 * s, _pri);

        drawTaperedHand(dc, cx, cy, minDeg, 158 * s, 24 * s, 5.2 * s, 3.0 * s, _bg);
        drawTaperedHand(dc, cx, cy, minDeg, 156 * s, 22 * s, 3.6 * s, 1.8 * s, _pri);

        if (_showSeconds) {
            var secDeg = 90.0 - secVal * 6.0;
            var secPen = (2 * s).toNumber();
            if (secPen < 1) { secPen = 1; }
            dc.setPenWidth(secPen);
            dc.setColor(_acc, CLEAR);
            dc.drawLine(px(cx, secDeg + 180.0, 28 * s), py(cy, secDeg + 180.0, 28 * s),
                        px(cx, secDeg, 178 * s), py(cy, secDeg, 178 * s));
            dc.fillCircle(px(cx, secDeg + 180.0, 16 * s), py(cy, secDeg + 180.0, 16 * s), 3.8 * s);
        }

        // Hub cap
        dc.setColor(_pri, CLEAR);
        dc.fillCircle(cx, cy, 7.5 * s);
        dc.setColor(_acc, CLEAR);
        dc.fillCircle(cx, cy, 3.5 * s);
    }

    private function drawDigitalFace(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, subSec as Float, sunPulse as Float) as Void {
        var secVal = ct.sec.toFloat() + subSec;
        var secFrac = secVal / 60.0;

        // Sweeping accent marker on the outer index ring when seconds are enabled
        if (_showSeconds) {
            var secDeg = 90.0 - secVal * 6.0;
            var rx = px(cx, secDeg, 212 * s);
            var ry = py(cy, secDeg, 212 * s);
            dc.setColor(_accDim24, CLEAR);
            dc.fillCircle(rx, ry, 7.0 * s);
            dc.setColor(_acc, CLEAR);
            dc.fillCircle(rx, ry, 3.2 * s);
        }

        // Date tucked cleanly beneath the solar arc apex
        if (_showDate) {
            dc.setColor(_lblCol, CLEAR);
            dc.drawText(cx, (118 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
        }

        // 12-hour AM/PM indicator above the main digital clock
        if (!_is24 && _ampmText.length() > 0) {
            dc.setColor(_acc, CLEAR);
            dc.drawText(cx, (150 * s).toNumber(), pick(_ampmFont, Graphics.FONT_XTINY), _ampmText, JUST);
        }

        // Prominent Solstice digital clock (always shown in Digital mode)
        dc.setColor(_pri, CLEAR);
        dc.drawText(cx, (216 * s).toNumber(), pick(_digBigFont, Graphics.FONT_NUMBER_THAI_HOT), _timeText, JUST);

        // Minimalist seconds readout flanked by subtle horizon lines + smooth sub-second progress rail
        var barHalf = (92 * s).toNumber();
        var barW = barHalf * 2;
        var barY = (308 * s).toNumber();
        var barPen = (3 * s).toNumber();
        if (barPen < 2) { barPen = 2; }
        if (_showSeconds) {
            var secY = (280 * s).toNumber();
            dc.setPenWidth(1);
            dc.setColor(_secDim40, CLEAR);
            dc.drawLine(cx - (68 * s).toNumber(), secY, cx - (24 * s).toNumber(), secY);
            dc.drawLine(cx + (24 * s).toNumber(), secY, cx + (68 * s).toNumber(), secY);
            dc.setColor(_acc, CLEAR);
            dc.drawText(cx, secY, pick(_digSecFont, Graphics.FONT_SMALL), _secText, JUST);

            dc.setPenWidth(barPen);
            dc.setColor(_secDim30, CLEAR);
            dc.drawLine(cx - barHalf, barY, cx + barHalf, barY);
            var fillX = cx - barHalf + (barW * secFrac).toNumber();
            if (fillX > cx - barHalf) {
                dc.setColor(_acc, CLEAR);
                dc.drawLine(cx - barHalf, barY, fillX, barY);
            }
            dc.setColor(_accDim24, CLEAR);
            dc.fillCircle(fillX, barY, (6.0 + 1.5 * sunPulse) * s);
            dc.setColor(0xFFFFFF, CLEAR);
            dc.fillCircle(fillX, barY, 2.2 * s);
        } else {
            // Subtle breathing solar pulse line when seconds readout is hidden
            var pHalf = ((42.0 + 36.0 * sunPulse) * s).toNumber();
            dc.setPenWidth(1);
            dc.setColor(_secDim30, CLEAR);
            dc.drawLine(cx - barHalf, barY, cx + barHalf, barY);
            dc.setPenWidth(barPen);
            dc.setColor(Cfg.dim(_acc, 0.45 + 0.45 * sunPulse), CLEAR);
            dc.drawLine(cx - pHalf, barY, cx + pHalf, barY);
        }

        drawFooter(dc, cx, s);
    }

    private function formatTime(t as System.ClockTime) as String {
        var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
        var h = t.hour;
        if (!is24) {
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        return h.format("%d") + ":" + t.min.format("%02d");
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float,
                                  ct as System.ClockTime) as Void {
        var timeKey = ct.hour * 60 + ct.min;
        if (timeKey != _lastTimeKey) {
            _lastTimeKey = timeKey;
            _timeText = formatTime(ct);
        }
        var m = ct.min;
        var dx = 0;
        var dy = 0;
        if (_burnInShift) {
            dx = (((m % 5) - 2) * 3 * s).toNumber();
            dy = ((((m / 5) % 5) - 2) * 3 * s).toNumber();
        }
        var hx = cx + dx;
        var hy = cy + dy;

        if (_aodMode == 0) {
            var minDeg = 90.0 - m * 6.0;
            var hrDeg = 90.0 - ((ct.hour % 12) + m / 60.0) * 30.0;
            drawTaperedHand(dc, hx, hy, hrDeg, 102 * s, 14 * s, 4.2 * s, 2.2 * s, _priDim50);
            drawTaperedHand(dc, hx, hy, minDeg, 150 * s, 16 * s, 3.0 * s, 1.6 * s, _priDim50);
            dc.setColor(_accDim45, CLEAR);
            dc.fillCircle(hx, hy, 5 * s);
            dc.setColor(_priDim50, CLEAR);
            dc.drawText(hx, hy + (82 * s).toNumber(), pick(_aodDigFont, Graphics.FONT_NUMBER_MILD), _timeText, JUST);
        } else {
            dc.setColor(_priDim50, CLEAR);
            dc.drawText(hx, hy, pick(_digFont, Graphics.FONT_NUMBER_MILD), _timeText, JUST);
        }
    }

    private function drawLowPowerDigital(dc as Dc, cx as Number, cy as Number, s as Float,
                                         ct as System.ClockTime) as Void {
        var timeKey = ct.hour * 60 + ct.min;
        if (timeKey != _lastTimeKey) {
            _lastTimeKey = timeKey;
            _is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
            _timeText = formatTime(ct);
            _ampmText = _is24 ? "" : ((ct.hour >= 12) ? "PM" : "AM");
        }
        if (timeKey != _lastDateKey) {
            _lastDateKey = timeKey;
            if (_showDate) {
                _dateText = Metrics.dateLabel(_dateFormat);
            }
        }
        var m = ct.min;
        var dx = 0;
        var dy = 0;
        if (_burnInShift) {
            dx = (((m % 5) - 2) * 3 * s).toNumber();
            dy = ((((m / 5) % 5) - 2) * 3 * s).toNumber();
        }
        var hx = cx + dx;
        var hy = cy + dy;

        if (_aodMode == 0) {
            var r = (126 * s).toNumber();
            var startDeg = 156;
            var endDeg = 24;
            var pen = (2 * s).toNumber();
            if (pen < 1) { pen = 1; }
            dc.setPenWidth(pen);
            dc.setColor(_secDim30, CLEAR);
            dc.drawArc(hx, hy, r, Graphics.ARC_CLOCKWISE, norm(startDeg), norm(endDeg));
            var sunDeg = startDeg - (startDeg - endDeg) * _sunFrac;
            var normSun = norm(sunDeg.toNumber());
            if (_sunFrac > 0.01 && normSun != norm(startDeg)) {
                dc.setColor(_accDim45, CLEAR);
                dc.drawArc(hx, hy, r, Graphics.ARC_CLOCKWISE, norm(startDeg), normSun);
            }
            dc.setColor(_accDim45, CLEAR);
            dc.fillCircle(px(hx, sunDeg, r.toFloat()), py(hy, sunDeg, r.toFloat()), 3.5 * s);

            if (!_is24 && _ampmText.length() > 0) {
                dc.setColor(_accDim45, CLEAR);
                dc.drawText(hx, hy - (58 * s).toNumber(), pick(_ampmFont, Graphics.FONT_XTINY), _ampmText, JUST);
            }
            dc.setColor(_priDim50, CLEAR);
            dc.drawText(hx, hy + (2 * s).toNumber(), pick(_aodDigBigFont, Graphics.FONT_NUMBER_HOT), _timeText, JUST);
            if (_showDate) {
                dc.setColor(_lblDim55, CLEAR);
                dc.drawText(hx, hy + (62 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
            }
        } else {
            dc.setColor(_priDim50, CLEAR);
            dc.drawText(hx, hy, pick(_aodDigBigFont, Graphics.FONT_NUMBER_HOT), _timeText, JUST);
        }
    }
}
