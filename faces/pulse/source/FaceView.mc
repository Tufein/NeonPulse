import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Pulse: health & fitness dashboard combining 4 color-coded concentric rounded rings
// (Steps, Active Min, Calories, Body Battery), a live animated ECG sweep bar, and compact time.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 80; // 12.5 fps
    private const ECG_PERIOD_MS = 1800;
    private const EASE_MS = 750;
    private const TWO_PI = 6.283185307179586;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const LEFT_J = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RIGHT_J = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xF3F6FB;

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;

    // Easing
    private var _easeStartMs as Number = -1;
    private var _disp as Array<Float> = [0.0, 0.0, 0.0, 0.0];
    private var _start as Array<Float> = [0.0, 0.0, 0.0, 0.0];
    private var _tgt as Array<Float> = [0.0, 0.0, 0.0, 0.0];

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _hrFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Cached settings & palette
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x080D12;
    private var _surface as Number = 0x101822;
    private var _muted as Number = 0x7E90A4;
    private var _ringCols as Array<Number> = [0x2EE6A6, 0x38BDF8, 0xFFB020, 0xFF5D73];
    private var _trackCols as Array<Number> = [0, 0, 0, 0];
    private var _whiteAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _stepGoal as Number = 0;
    private var _calGoal as Number = 2400;
    private var _hrMax as Number = 190;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached metrics & strings
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "00:00";
    private var _dateStr as String = "";
    private var _hrStr as String = "--";
    private var _zoneStr as String = "Z--";
    private var _batStr as String = "100%";
    private var _lowBat as Boolean = false;
    private var _vals as Array<String> = ["0", "0", "0", "--"];
    private var _lbls as Array<String> = ["STP", "ACT", "KCL", "BB"];

    // Pre-allocated ECG relative offsets (normalized -1..1)
    private const ECG_PTS = [0.0, 0.0, 0.12, 0.0, -0.18, 0.95, -0.45, 0.0, 0.25, 0.10, 0.0, 0.0];

    function initialize() {
        WatchFace.initialize();
        _animAnchorMs = System.getTimer();
        refreshSettings();
    }

    function onShow() as Void {
        _visible = true;
        refreshSettings();
        for (var i = 0; i < 4; i++) { _disp[i] = 0.0; }
        _easeStartMs = -1;
        if (!_lowPower) { startAnim(); }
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
        _lastMetricSec = -1;
        _lastTimeKey = -1;
        for (var i = 0; i < 4; i++) { _disp[i] = 0.0; }
        _easeStartMs = -1;
        if (_visible) { startAnim(); }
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
        if (_timerRunning || !_visible || _lowPower) { return; }
        _animAnchorMs = System.getTimer();
        if (_animTimer == null) { _animTimer = new Timer.Timer(); }
        _timerRunning = true;
        try {
            (_animTimer as Timer.Timer).start(method(:onAnimTick), ANIM_INTERVAL_MS, true);
        } catch (e) {
            _timerRunning = false;
        }
    }

    public function stopAnim() as Void {
        var was = _timerRunning;
        _timerRunning = false;
        if (was && _animTimer != null) { (_animTimer as Timer.Timer).stop(); }
    }

    public function refreshSettings() as Void {
        _bg = Cfg.BG_COLOR;
        _surface = Cfg.SURFACE_COLOR;
        _muted = Cfg.MUTED_COLOR;
        var a1 = Cfg.accent();
        var a2 = Cfg.accent2();
        _ringCols[0] = a1;
        _ringCols[1] = a2;
        _ringCols[2] = 0xFFB020;
        _ringCols[3] = 0xFF5D73;
        for (var i = 0; i < 4; i++) {
            _trackCols[i] = Cfg.lerp(_bg, _ringCols[i], 0.16);
        }
        _whiteAod = Cfg.dim(WHITE, 0.48);
        _accAod = Cfg.dim(a1, 0.40);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _stepGoal = Cfg.num("StepGoal", 0);
        _calGoal = Cfg.num("CalGoal", 2400);
        _hrMax = Cfg.num("HrMax", 190);
        _aodContent = Cfg.num("AodContent", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _cfgReady = true;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _timeFont = vfont(true, 76.0, w);
        _dateFont = vfont(false, 15.0, w);
        _valFont = vfont(true, 17.0, w);
        _lblFont = vfont(false, 11.0, w);
        _hrFont = vfont(true, 26.0, w);
        _aodFont = vfont(true, 84.0, w);
    }

    private function vfont(bold as Boolean, size as Float, w as Number) as VectorFont? {
        var faces = bold ? ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"]
                         : ["RobotoCondensedRegular", "RobotoCondensedBold", "RobotoRegular"];
        return Graphics.getVectorFont({ :face => faces, :size => (size * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function refreshCaches(ct as System.ClockTime, nowMs as Number) as Void {
        var key = ct.hour * 60 + ct.min;
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
            _timeStr = Metrics.fmtClock(ct.hour, ct.min, is24);
            if (_showDate) { _dateStr = Metrics.dateLabel(_dateFormat); }
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            var info = ActivityMonitor.getInfo();
            var steps = (info.steps != null) ? (info.steps as Number) : 0;
            var f0 = Metrics.stepsFrac(_stepGoal);
            var am = Metrics.activeMinutes();
            var f1 = (am != null) ? Metrics.clamp(am.toFloat() / 60.0) : 0.0;
            var cal = (info.calories != null) ? (info.calories as Number) : 0;
            var cg = (_calGoal > 0) ? _calGoal : 2400;
            var f2 = Metrics.clamp(cal.toFloat() / cg.toFloat());
            var bb = Metrics.bodyBattery();
            var f3 = (bb != null) ? Metrics.clamp(bb.toFloat() / 100.0) : 0.0;

            _vals[0] = Metrics.formatStepsShort(steps);
            _vals[1] = (am != null) ? (am.toString() + "m") : "--";
            _vals[2] = cal.toString();
            _vals[3] = (bb != null) ? bb.toString() : "--";

            var hr = Metrics.heartRate();
            _hrStr = (hr != null) ? hr.toString() : "--";
            var z = Metrics.hrZone(hr, _hrMax);
            _zoneStr = (z > 0) ? ("Z" + z.toString()) : "Z--";
            _batStr = Metrics.batteryPct().toString() + "%";
            _lowBat = Metrics.lowBattery();

            var changed = (_easeStartMs < 0);
            var nf = [f0, f1, f2, f3];
            for (var i = 0; i < 4; i++) {
                if ((nf[i] - _tgt[i]).abs() > 0.002) { changed = true; }
            }
            if (changed) {
                for (var i = 0; i < 4; i++) {
                    _start[i] = _disp[i];
                    _tgt[i] = nf[i];
                }
                _easeStartMs = nowMs;
            }
        }
    }

    private function drawSafeArc(dc as Dc, cx as Number, cy as Number, r as Number,
                                 startDeg as Float, spanDeg as Float) as Void {
        if (spanDeg < 1.0) { return; }
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, startDeg.toNumber(), (startDeg - spanDeg).toNumber());
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var cx = w / 2;
        var cy = dc.getHeight() / 2;
        var s = w / 454.0;
        loadFonts(w);
        if (!_cfgReady) { refreshSettings(); }
        var ct = System.getClockTime();

        if (_lowPower) {
            stopAnim();
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
            dc.clear();
            if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
            drawLowPower(dc, cx, cy, s, ct);
            return;
        }

        var nowMs = System.getTimer();
        refreshCaches(ct, nowMs);

        var el = nowMs - _easeStartMs;
        if (_easeStartMs < 0 || el >= EASE_MS || el < 0) {
            for (var i = 0; i < 4; i++) { _disp[i] = _tgt[i]; }
        } else {
            var p = el.toFloat() / EASE_MS.toFloat();
            var inv = 1.0 - p;
            var e = 1.0 - inv * inv * inv;
            for (var i = 0; i < 4; i++) {
                _disp[i] = _start[i] + (_tgt[i] - _start[i]) * e;
            }
        }

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var ecgPhase = (animMs % ECG_PERIOD_MS).toFloat() / ECG_PERIOD_MS.toFloat();
        var pulse = (0.5 - 0.5 * Math.cos(ecgPhase * TWO_PI)).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // 4 bold concentric arcs sweeping cleanly up the left hemisphere (248° CW to 88°)
        var baseR = 202.0;
        var stepR = 17.0;
        var penW = (10 * s).toNumber();
        if (penW < 4) { penW = 4; }
        dc.setPenWidth(penW);
        for (var i = 0; i < 4; i++) {
            var r = ((baseR - i * stepR) * s).toNumber();
            dc.setColor(_trackCols[i], CLEAR);
            drawSafeArc(dc, cx, cy, r, 248.0, 160.0);
            dc.setColor(_ringCols[i], CLEAR);
            drawSafeArc(dc, cx, cy, r, 248.0, 160.0 * _disp[i]);
        }

        // Time block inside open right hemisphere
        if (_showDate) {
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx + (46 * s).toNumber(), (116 * s).toNumber(),
                        pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx + (42 * s).toNumber(), (166 * s).toNumber(),
                    pick(_timeFont, Graphics.FONT_NUMBER_HOT), _timeStr, JUST);

        // Live HR pill card with animated ECG waveform sweep
        var cardX = cx - (32 * s).toNumber();
        var cardY = (212 * s).toNumber();
        var cardW = (164 * s).toNumber();
        var cardH = (58 * s).toNumber();
        dc.setColor(_surface, CLEAR);
        dc.fillRoundedRectangle(cardX, cardY, cardW, cardH, (12 * s).toNumber());
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, 0xFF5D73, 0.35 + 0.25 * pulse), CLEAR);
        dc.drawRoundedRectangle(cardX, cardY, cardW, cardH, (12 * s).toNumber());

        // Heart dot pulsing
        dc.setColor(Cfg.lerp(_bg, 0xFF5D73, 0.45 + 0.55 * pulse), CLEAR);
        dc.fillCircle(cardX + (18 * s).toNumber(), cardY + (20 * s).toNumber(), ((4.0 + 2.0 * pulse) * s).toNumber());
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cardX + (32 * s).toNumber(), cardY + (21 * s).toNumber(),
                    pick(_hrFont, Graphics.FONT_SMALL), _hrStr, LEFT_J);
        dc.setColor(_muted, CLEAR);
        dc.drawText(cardX + cardW - (12 * s).toNumber(), cardY + (21 * s).toNumber(),
                    pick(_lblFont, Graphics.FONT_XTINY), _zoneStr, RIGHT_J);

        // ECG animated sweep line
        var ex0 = cardX + (12 * s).toNumber();
        var ey0 = cardY + (44 * s).toNumber();
        var ew = cardW - (24 * s).toNumber();
        var segs = ECG_PTS.size() - 1;
        var activeSeg = (ecgPhase * (segs + 2)).toNumber();
        dc.setPenWidth((2 * s).toNumber());
        var prevX = ex0;
        var prevY = ey0;
        for (var k = 1; k <= segs; k++) {
            var nx = ex0 + (ew * k / segs);
            var ny = ey0 - ((ECG_PTS[k] as Float) * 11.0 * s).toNumber();
            var dist = (k - activeSeg).abs();
            var col = (dist <= 1) ? 0xFF7B8E : Cfg.lerp(_bg, 0xFF5D73, 0.30);
            dc.setColor(col, CLEAR);
            dc.drawLine(prevX, prevY, nx, ny);
            prevX = nx;
            prevY = ny;
        }

        // 4 compact metric legend rows aligned right of the concentric rings
        var rowY0 = (290 * s).toNumber();
        var rowStep = (26 * s).toNumber();
        for (var i = 0; i < 4; i++) {
            var ry = rowY0 + i * rowStep;
            dc.setColor(_ringCols[i], CLEAR);
            dc.fillRoundedRectangle(cx - (10 * s).toNumber(), ry - (5 * s).toNumber(), (12 * s).toNumber(), (10 * s).toNumber(), (4 * s).toNumber());
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx + (10 * s).toNumber(), ry, pick(_lblFont, Graphics.FONT_XTINY), _lbls[i], LEFT_J);
            dc.setColor(WHITE, CLEAR);
            dc.drawText(cx + (116 * s).toNumber(), ry, pick(_valFont, Graphics.FONT_XTINY), _vals[i], RIGHT_J);
        }

        // Battery tag tucked at bottom
        dc.setColor(_lowBat ? 0xFF4D6A : _muted, CLEAR);
        dc.drawText(cx + (38 * s).toNumber(), (398 * s).toNumber(),
                    pick(_lblFont, Graphics.FONT_XTINY), "BAT " + _batStr, JUST);
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        refreshCaches(ct, System.getTimer());
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        dc.setColor(_whiteAod, CLEAR);
        dc.drawText(cx + dx, cy - (12 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        if (_aodContent == 0) {
            dc.setColor(_accAod, CLEAR);
            dc.drawText(cx + dx, cy + (54 * s).toNumber() + dy, pick(_hrFont, Graphics.FONT_SMALL), _hrStr + " BPM", JUST);
        }
    }
}
