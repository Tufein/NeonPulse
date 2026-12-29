import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Pulse: clinical biometric telemetry monitor with zero circular rings.
// Features an etched coordinate grid, full-width sweeping phosphor ECG oscilloscope strip
// with erase gap and live BPM/zone readout, and three vertical segmented bar meters below.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps real-time ECG beam
    private const EASE_MS = 700;
    private const TWO_PI = 6.283185307179586;
    private const HALF_PI = 1.5707963267948966;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RIGHT_VC = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;

    // 24-sample normalized P-QRS-T heartbeat cardiac cycle waveform (-1..+1)
    private const ECG_WAVE = [
        0.00, 0.00, 0.14, 0.22, 0.10, 0.00, -0.16, 0.96, -0.44, 0.06,
        0.00, 0.08, 0.28, 0.32, 0.16, 0.00, 0.00, 0.00, 0.00, 0.00,
        0.00, 0.00, 0.00, 0.00
    ];

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;
    private var _dialStyle as Number = 0;
    private var _handPoly as Array<Array<Numeric>>;

    // Eased vertical telemetry columns [steps, bodyBattery, calories]
    private var _easeStartMs as Number = -1;
    private var _disp as Array<Float>;
    private var _start as Array<Float>;
    private var _tgt as Array<Float>;

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _bpmFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x080D0B;
    private var _grid as Number = 0x172922;
    private var _panel as Number = 0x0E1713;
    private var _border as Number = 0x284739;
    private var _acc as Number = 0x00E676;
    private var _acc2 as Number = 0x38D9FF;
    private var _warn as Number = 0xFF4B5C;
    private var _ink as Number = 0xEEF7F2;
    private var _muted as Number = 0x9FC0AE;
    private var _inkAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _stepGoal as Number = 0;
    private var _calGoal as Number = 2400;
    private var _hrMax as Number = 190;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "10:09";
    private var _dateStr as String = "SUN 22 NOV";
    private var _hrVal as Number? = null;
    private var _hrStr as String = "--";
    private var _zoneStr as String = "Z--";
    private var _stpStr as String = "0";
    private var _bbStr as String = "--";
    private var _calStr as String = "0";
    private var _batPct as Number = 86;
    private var _lowBat as Boolean = false;

    function initialize() {
        WatchFace.initialize();
        var initNow = System.getTimer();
        _animAnchorMs = initNow;
        _secAnchorMs = initNow;
        _handPoly = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _disp = [0.0, 0.0, 0.0];
        _start = [0.0, 0.0, 0.0];
        _tgt = [0.0, 0.0, 0.0];
        refreshSettings();
    }

    function onShow() as Void {
        _visible = true;
        refreshSettings();
        for (var i = 0; i < 3; i++) { _disp[i] = 0.0; }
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
        for (var i = 0; i < 3; i++) { _disp[i] = 0.0; }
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
        var pal = Cfg.palette();
        _bg = pal[0];
        _grid = pal[1];
        _panel = pal[2];
        _border = pal[3];
        _acc = pal[4];
        _acc2 = pal[5];
        _warn = pal[6];
        _ink = pal[7];
        _muted = pal[8];
        _inkAod = Cfg.dim(_ink, 0.46);
        _accAod = Cfg.dim(_acc, 0.42);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _stepGoal = Cfg.num("StepGoal", 0);
        _calGoal = Cfg.num("CalGoal", 2400);
        if (_calGoal < 1000) { _calGoal = 1000; }
        _hrMax = Cfg.num("HrMax", 190);
        if (_hrMax < 120) { _hrMax = 120; }
        if (_hrMax > 220) { _hrMax = 220; }
        _aodContent = Cfg.num("AodContent", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _dialStyle = Cfg.num("DialStyle", 0);
        _cfgReady = true;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _timeFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (58.0 * w / 454.0).toNumber() });
        _bpmFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoMedium"], :size => (42.0 * w / 454.0).toNumber() });
        _valFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoMedium"], :size => (23.0 * w / 454.0).toNumber() });
        _dateFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular", "RobotoCondensedBold"], :size => (15.0 * w / 454.0).toNumber() });
        _lblFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular", "RobotoCondensedBold"], :size => (14.0 * w / 454.0).toNumber() });
        _aodFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (74.0 * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function updateTime(ct as System.ClockTime) as Void {
        var key = ct.hour * 60 + ct.min;
        if (key == _lastTimeKey) { return; }
        _lastTimeKey = key;
        var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
        _timeStr = Metrics.fmtClock(ct.hour, ct.min, is24);
        if (_showDate) {
            _dateStr = Metrics.dateLabel(_dateFormat);
        }
    }

    private function refreshMetrics(ct as System.ClockTime, nowMs as Number) as Void {
        if (ct.sec == _lastMetricSec) { return; }
        _lastMetricSec = ct.sec;
        var info = ActivityMonitor.getInfo();
        var stp = (info.steps != null) ? (info.steps as Number) : 0;
        var cal = (info.calories != null) ? (info.calories as Number) : 0;
        var bb = Metrics.bodyBattery();
        _hrVal = Metrics.heartRate();
        _hrStr = (_hrVal != null) ? _hrVal.toString() : "--";
        var z = Metrics.hrZone(_hrVal, _hrMax);
        _zoneStr = (z > 0) ? ("Z" + z.toString()) : "Z--";
        _stpStr = Metrics.formatStepsShort(stp);
        _bbStr = (bb != null) ? bb.toString() : "--";
        _calStr = cal.toString();
        _batPct = Metrics.batteryPct();
        _lowBat = Metrics.lowBattery();

        var f0 = Metrics.stepsFrac(_stepGoal);
        var f1 = (bb != null) ? Metrics.clamp(bb.toFloat() / 100.0) : 0.0;
        var f2 = Metrics.clamp(cal.toFloat() / _calGoal.toFloat());
        var changed = (_easeStartMs < 0)
            || (f0 - _tgt[0]).abs() > 0.002
            || (f1 - _tgt[1]).abs() > 0.002
            || (f2 - _tgt[2]).abs() > 0.002;
        if (changed) {
            _start[0] = _disp[0]; _start[1] = _disp[1]; _start[2] = _disp[2];
            _tgt[0] = f0; _tgt[1] = f1; _tgt[2] = f2;
            _easeStartMs = nowMs;
        }
    }

    private function drawVertMeter(dc as Dc, x as Number, y as Number, bw as Number, bh as Number,
                                   s as Float, frac as Float, col as Number, val as String, lbl as String) as Void {
        // Card outline
        dc.setColor(_panel, CLEAR);
        dc.fillRoundedRectangle(x, y, bw, bh, (6 * s).toNumber());
        dc.setPenWidth(1);
        dc.setColor(_border, CLEAR);
        dc.drawRoundedRectangle(x, y, bw, bh, (6 * s).toNumber());

        // 7-segment vertical equalizer bar on left inside column
        var segs = 7;
        var segX = x + (8 * s).toNumber();
        var segW = (11 * s).toNumber();
        var segGap = (bh < (72 * s)) ? (2 * s).toNumber() : (3 * s).toNumber();
        var padV = (bh < (72 * s)) ? (8 * s).toNumber() : (12 * s).toNumber();
        var totalH = bh - padV * 2;
        var segH = (totalH - segGap * (segs - 1)) / segs;
        if (segH < 3) { segH = 3; }
        var lit = (frac * segs.toFloat() + 0.45).toNumber();
        if (lit > segs) { lit = segs; }
        var baseY = y + bh - padV;
        for (var k = 0; k < segs; k++) {
            var sy = baseY - (k + 1) * segH - k * segGap;
            dc.setColor((k < lit) ? col : Cfg.lerp(_panel, col, 0.20), CLEAR);
            dc.fillRectangle(segX, sy, segW, segH);
        }

        // Right-aligned value & label
        var rx = x + bw - (8 * s).toNumber();
        dc.setColor(_ink, CLEAR);
        dc.drawText(rx, y + (bh * 0.34).toNumber(), pick(_valFont, Graphics.FONT_SMALL), val, RIGHT_VC);
        dc.setColor(Cfg.lerp(_muted, _ink, 0.22), CLEAR);
        dc.drawText(rx, y + (bh * 0.72).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), lbl, RIGHT_VC);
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
        updateTime(ct);
        refreshMetrics(ct, nowMs);

        // Ease bar meters
        var el = nowMs - _easeStartMs;
        if (_easeStartMs < 0 || el >= EASE_MS || el < 0) {
            for (var i = 0; i < 3; i++) { _disp[i] = _tgt[i]; }
        } else {
            var p = el.toFloat() / EASE_MS.toFloat();
            var inv = 1.0 - p;
            var e = 1.0 - inv * inv * inv;
            for (var i = 0; i < 3; i++) {
                _disp[i] = _start[i] + (_tgt[i] - _start[i]) * e;
            }
        }

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var tSec = animMs.toFloat() / 1000.0;

        dc.setColor(_ink, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Clinical oscilloscope coordinate grid background
        dc.setPenWidth(1);
        dc.setColor(_grid, CLEAR);
        var step = (28 * s).toNumber();
        if (step < 10) { step = 10; }
        for (var g = step; g < w; g += step) {
            dc.drawLine(g, 0, g, w);
            dc.drawLine(0, g, w, g);
        }

        var recPulse = 0.35 + 0.65 * (0.5 + 0.5 * Math.sin(tSec * 4.5).toFloat());
        if (_dialStyle == 0) {
            if (ct.sec != _lastSec) {
                _lastSec = ct.sec;
                _secAnchorMs = nowMs;
            }
            var subMsA = nowMs - _secAnchorMs;
            if (subMsA < 0 || subMsA > 1200) { subMsA = 0; }
            var smoothSec = ct.sec.toFloat() + (subMsA.toFloat() / 1000.0);
            drawAnalogPulse(dc, cx, cy, s, ct, smoothSec, tSec, recPulse, false);
            return;
        }

        // Top clinical header: live indicator + date + time
        var hiMuted = Cfg.lerp(_muted, _ink, 0.40);
        dc.setColor(Cfg.lerp(_bg, _warn, recPulse), CLEAR);
        dc.fillCircle((148 * s).toNumber(), (58 * s).toNumber(), (4 * s).toNumber());
        if (_showDate) {
            dc.setColor(hiMuted, CLEAR);
            dc.drawText(cx + (8 * s).toNumber(), (58 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }
        dc.setColor(_ink, CLEAR);
        dc.drawText(cx, (106 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_HOT), _timeStr, JUST);

        // CENTER HERO: Full-width live oscilloscope ECG cardiac monitor strip
        var ex = (34 * s).toNumber();
        var ey = (150 * s).toNumber();
        var ew = (386 * s).toNumber();
        var eh = (100 * s).toNumber();
        dc.setColor(_panel, CLEAR);
        dc.fillRoundedRectangle(ex, ey, ew, eh, (6 * s).toNumber());
        dc.setPenWidth(1);
        dc.setColor(_border, CLEAR);
        dc.drawRoundedRectangle(ex, ey, ew, eh, (6 * s).toNumber());

        // Corner calibration L-brackets
        var br = (10 * s).toNumber();
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.drawLine(ex, ey, ex + br, ey); dc.drawLine(ex, ey, ex, ey + br);
        dc.drawLine(ex + ew, ey, ex + ew - br, ey); dc.drawLine(ex + ew, ey, ex + ew, ey + br);
        dc.drawLine(ex, ey + eh, ex + br, ey + eh); dc.drawLine(ex, ey + eh, ex, ey + eh - br);
        dc.drawLine(ex + ew, ey + eh, ex + ew - br, ey + eh); dc.drawLine(ex + ew, ey + eh, ex + ew, ey + eh - br);

        // Baseline inside ECG trace area (left 272px reserved for live trace, right 114px for BPM readout)
        var traceX = ex + (12 * s).toNumber();
        var traceW = (258 * s).toNumber();
        var baseY = ey + (58 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_panel, _border, 0.7), CLEAR);
        dc.drawLine(traceX, baseY, traceX + traceW, baseY);

        // Sweeping phosphor ECG beam (scales subtly with HR if available)
        var bpm = (_hrVal != null && (_hrVal as Number) >= 40 && (_hrVal as Number) <= 200) ? (_hrVal as Number).toFloat() : 66.0;
        var sweepPeriod = 2.6 * (66.0 / bpm);
        if (sweepPeriod < 1.1) { sweepPeriod = 1.1; }
        if (sweepPeriod > 3.2) { sweepPeriod = 3.2; }
        var headNorm = (tSec / sweepPeriod) - Math.floor(tSec / sweepPeriod).toFloat();

        var nPts = 48;
        var headIdx = (headNorm * nPts.toFloat()).toNumber();
        var dxStep = traceW.toFloat() / (nPts - 1).toFloat();
        var amp = 34.0 * s;
        var prevX = traceX;
        var prevY = baseY;
        var headX = traceX;
        var headY = baseY;

        dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        for (var i = 0; i < nPts; i++) {
            var px = traceX + (i.toFloat() * dxStep).toNumber();
            var wv = ECG_WAVE[i % 24] as Float;
            var py = baseY - (wv * amp).toNumber();
            // Age behind the sweep head (0 = at head, 1 = oldest)
            var age = headIdx - i;
            if (age < 0) { age += nPts; }
            if (i == headIdx) {
                headX = px;
                headY = py;
            }
            // Erase gap (5 samples immediately ahead of beam remain dark!)
            if (i > 0 && age < nPts - 5) {
                var fade = 1.0 - (age.toFloat() / (nPts - 5).toFloat());
                fade = fade * fade;
                dc.setColor(Cfg.lerp(_panel, _acc, 0.22 + 0.78 * fade), CLEAR);
                dc.drawLine(prevX, prevY, px, py);
            }
            prevX = px;
            prevY = py;
        }
        // Bright phosphor sweep head dot
        dc.setColor(Cfg.lerp(_panel, _acc, 0.42), CLEAR);
        dc.fillCircle(headX, headY, (7 * s).toNumber());
        dc.setColor(_ink, CLEAR);
        dc.fillCircle(headX, headY, (3 * s).toNumber());

        // Vertical divider + large live BPM readout on right side of ECG box
        var divX = traceX + traceW + (8 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_border, CLEAR);
        dc.drawLine(divX, ey + (12 * s).toNumber(), divX, ey + eh - (12 * s).toNumber());
        var bpmCx = divX + ((ex + ew - divX) / 2);
        dc.setColor(_acc, CLEAR);
        dc.drawText(bpmCx, ey + (38 * s).toNumber(), pick(_bpmFont, Graphics.FONT_MEDIUM), _hrStr, JUST);
        dc.setColor(Cfg.lerp(_muted, _ink, 0.36), CLEAR);
        dc.drawText(bpmCx, ey + (76 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "BPM " + _zoneStr, JUST);

        // Bottom 3-column vertical equalizer telemetry deck (safely inside r=219)
        var colW = (108 * s).toNumber();
        var colH = (92 * s).toNumber();
        var colY = (268 * s).toNumber();
        var gap = (8 * s).toNumber();
        var startX = cx - (colW * 3 + gap * 2) / 2;
        drawVertMeter(dc, startX, colY, colW, colH, s, _disp[0], _acc, _stpStr, "STEPS");
        drawVertMeter(dc, startX + colW + gap, colY, colW, colH, s, _disp[1], _acc2, _bbStr, "BODY");
        drawVertMeter(dc, startX + (colW + gap) * 2, colY, colW, colH, s, _disp[2], _warn, _calStr, "KCAL");

        // Compact battery micro bar at bottom
        var barW = (130 * s).toNumber();
        var barX = cx - barW / 2;
        var barY = (382 * s).toNumber();
        dc.setColor(_border, CLEAR);
        dc.fillRectangle(barX, barY, barW, (5 * s).toNumber());
        var batCol = _lowBat ? _warn : _acc;
        dc.setColor(batCol, CLEAR);
        dc.fillRectangle(barX, barY, (barW.toFloat() * Metrics.clamp(_batPct / 100.0)).toNumber(), (5 * s).toNumber());
        dc.setColor(_lowBat ? _warn : hiMuted, CLEAR);
        dc.drawText(cx, (402 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), "BAT " + _batPct + "%", JUST);
    }

    private function drawSyringeHand(dc as Dc, cx as Number, cy as Number, angRad as Float,
                                     bodyLen as Float, tipLen as Float, tail as Float, hw as Float,
                                     col as Number, accentCol as Number) as Void {
        var ca = Math.cos(angRad).toFloat();
        var sa = Math.sin(angRad).toFloat();
        var pxv = -sa;
        var pyv = ca;
        var bx = cx.toFloat() - ca * tail;
        var by = cy.toFloat() - sa * tail;
        var mx = cx.toFloat() + ca * bodyLen;
        var my = cy.toFloat() + sa * bodyLen;
        var p0 = _handPoly[0]; p0[0] = bx + pxv * hw; p0[1] = by + pyv * hw;
        var p1 = _handPoly[1]; p1[0] = mx + pxv * hw; p1[1] = my + pyv * hw;
        var p2 = _handPoly[2]; p2[0] = mx - pxv * hw; p2[1] = my - pyv * hw;
        var p3 = _handPoly[3]; p3[0] = bx - pxv * hw; p3[1] = by - pyv * hw;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_handPoly as Array<Point2D>);
        // Sharp clinical syringe needle tip
        dc.setPenWidth(2);
        dc.setColor(accentCol, CLEAR);
        dc.drawLine(mx.toNumber(), my.toNumber(),
                    (cx.toFloat() + ca * tipLen).toNumber(), (cy.toFloat() + sa * tipLen).toNumber());
    }

    private function drawAnalogPulse(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float,
                                     tSec as Float, recPulse as Float, aod as Boolean) as Void {
        var acy = aod ? cy : (192 * s).toNumber();
        var rDial = aod ? (138.0 * s) : (136.0 * s);
        var hrCol = aod ? _inkAod : _ink;
        var accCol = aod ? _accAod : _acc;

        // Clinical crosshair ticks (zero circular rings, surgical calibration marks)
        for (var i = 0; i < 60; i++) {
            var isHr = (i % 5 == 0);
            var isCard = (i % 15 == 0);
            if (aod && !isCard) { continue; }
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            var tIn = rDial - (isCard ? 16.0 : (isHr ? 10.0 : 5.0)) * s;
            if (!isCard && !isHr && !aod) {
                dc.setPenWidth(1);
                dc.setColor(_border, CLEAR);
            } else {
                dc.setPenWidth(((isCard ? 3 : 2) * s).toNumber() < 1 ? 1 : ((isCard ? 3 : 2) * s).toNumber());
                dc.setColor(i == 0 ? accCol : (isCard ? hrCol : _muted), CLEAR);
            }
            dc.drawLine((cx.toFloat() + ca * tIn).toNumber(), (acy.toFloat() + sa * tIn).toNumber(),
                        (cx.toFloat() + ca * rDial).toNumber(), (acy.toFloat() + sa * rDial).toNumber());
        }

        if (!aod) {
            // Subtle inner oscilloscope crosshairs
            dc.setPenWidth(1);
            dc.setColor(_border, CLEAR);
            dc.drawLine(cx - (112 * s).toNumber(), acy, cx + (112 * s).toNumber(), acy);
            dc.drawLine(cx, acy - (112 * s).toNumber(), cx, acy + (112 * s).toNumber());

            // Live REC dot + date at 12 o'clock, BPM/Zone pill inside lower upper deck
            var hiMutedA = Cfg.lerp(_muted, _ink, 0.40);
            dc.setColor(Cfg.lerp(_bg, _warn, recPulse), CLEAR);
            dc.fillCircle(cx - (58 * s).toNumber(), (112 * s).toNumber(), (3.5 * s).toNumber());
            if (_showDate) {
                dc.setColor(hiMutedA, CLEAR);
                dc.drawText(cx + (8 * s).toNumber(), (112 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
            }

            // Compact live ECG oscilloscope monitor strip tucked cleanly below hub
            var ex = (78 * s).toNumber();
            var ey = (261 * s).toNumber();
            var ew = (298 * s).toNumber();
            var eh = (56 * s).toNumber();
            dc.setColor(_panel, CLEAR);
            dc.fillRoundedRectangle(ex, ey, ew, eh, (6 * s).toNumber());
            dc.setPenWidth(1);
            dc.setColor(_border, CLEAR);
            dc.drawRoundedRectangle(ex, ey, ew, eh, (6 * s).toNumber());

            var traceX = ex + (10 * s).toNumber();
            var traceW = (192 * s).toNumber();
            var baseY = ey + (32 * s).toNumber();
            dc.setColor(Cfg.lerp(_panel, _border, 0.7), CLEAR);
            dc.drawLine(traceX, baseY, traceX + traceW, baseY);
            var bpm = (_hrVal != null && (_hrVal as Number) >= 40 && (_hrVal as Number) <= 200) ? (_hrVal as Number).toFloat() : 66.0;
            var sweepPeriod = 2.6 * (66.0 / bpm);
            if (sweepPeriod < 1.1) { sweepPeriod = 1.1; }
            if (sweepPeriod > 3.2) { sweepPeriod = 3.2; }
            var headNorm = (tSec / sweepPeriod) - Math.floor(tSec / sweepPeriod).toFloat();
            var nPts = 36;
            var headIdx = (headNorm * nPts.toFloat()).toNumber();
            var dxStep = traceW.toFloat() / (nPts - 1).toFloat();
            var amp = 18.0 * s;
            var prevX = traceX; var prevY = baseY;
            var headX = traceX; var headY = baseY;
            dc.setPenWidth(2);
            for (var p = 0; p < nPts; p++) {
                var px = traceX + (p.toFloat() * dxStep).toNumber();
                var wv = ECG_WAVE[(p * 24) / nPts] as Float;
                var py = baseY - (wv * amp).toNumber();
                var age = headIdx - p;
                if (age < 0) { age += nPts; }
                if (p == headIdx) { headX = px; headY = py; }
                if (p > 0 && age < nPts - 4) {
                    var fade = 1.0 - (age.toFloat() / (nPts - 4).toFloat());
                    dc.setColor(Cfg.lerp(_panel, _acc, 0.22 + 0.78 * fade * fade), CLEAR);
                    dc.drawLine(prevX, prevY, px, py);
                }
                prevX = px; prevY = py;
            }
            dc.setColor(_ink, CLEAR);
            dc.fillCircle(headX, headY, (2.5 * s).toNumber());

            // Vertical divider + live BPM & zone right inside ECG strip
            var divXa = traceX + traceW + (6 * s).toNumber();
            dc.setPenWidth(1);
            dc.setColor(_border, CLEAR);
            dc.drawLine(divXa, ey + (8 * s).toNumber(), divXa, ey + eh - (8 * s).toNumber());
            var bpmCx = divXa + ((ex + ew - divXa) / 2);
            dc.setColor(_acc, CLEAR);
            dc.drawText(bpmCx, ey + (20 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _hrStr, JUST);
            dc.setColor(Cfg.lerp(_muted, _ink, 0.36), CLEAR);
            dc.drawText(bpmCx, ey + (42 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "BPM " + _zoneStr, JUST);

            // Compact 3-column vertical equalizer meters at bottom inside circle (safely inside r=219)
            var colW = (96 * s).toNumber();
            var colH = (60 * s).toNumber();
            var colY = (324 * s).toNumber();
            var gap = (7 * s).toNumber();
            var startX = cx - (colW * 3 + gap * 2) / 2;
            drawVertMeter(dc, startX, colY, colW, colH, s, _disp[0], _acc, _stpStr, "STEPS");
            drawVertMeter(dc, startX + colW + gap, colY, colW, colH, s, _disp[1], _acc2, _bbStr, "BODY");
            drawVertMeter(dc, startX + (colW + gap) * 2, colY, colW, colH, s, _disp[2], _warn, _calStr, "KCAL");

            dc.setColor(_lowBat ? _warn : hiMutedA, CLEAR);
            dc.drawText(cx, (402 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), "BAT " + _batPct + "%", JUST);
        }

        // Clinical syringe hands
        var secFrac = aod ? 0.0 : (smoothSec / 60.0);
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawSyringeHand(dc, cx, acy, hrFrac * TWO_PI - HALF_PI, rDial * 0.44, rDial * 0.58, 12.0 * s, 4.6 * s, hrCol, accCol);
        drawSyringeHand(dc, cx, acy, minFrac * TWO_PI - HALF_PI, rDial * 0.66, rDial * 0.84, 15.0 * s, 3.2 * s, hrCol, accCol);

        if (!aod) {
            var sAng = secFrac * TWO_PI - HALF_PI;
            var sc = Math.cos(sAng).toFloat();
            var ss = Math.sin(sAng).toFloat();
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_acc, CLEAR);
            dc.drawLine((cx.toFloat() - sc * 22.0 * s).toNumber(), (acy.toFloat() - ss * 22.0 * s).toNumber(),
                        (cx.toFloat() + sc * (rDial - 8.0 * s)).toNumber(), (acy.toFloat() + ss * (rDial - 8.0 * s)).toNumber());
        }

        // Beating phosphor heart dot at center hub
        if (!aod) {
            dc.setColor(Cfg.lerp(_panel, _acc, 0.35 + 0.65 * recPulse), CLEAR);
            dc.fillCircle(cx, acy, (6.5 * s).toNumber());
        } else {
            dc.setColor(_accAod, CLEAR);
            dc.fillCircle(cx, acy, (5 * s).toNumber());
        }
        dc.setColor(aod ? 0x000000 : _bg, CLEAR);
        dc.fillCircle(cx, acy, (2.5 * s).toNumber());
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateTime(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_dialStyle == 0) {
            drawAnalogPulse(dc, cx + dx, cy + dy, s, ct, 0.0, 0.0, 0.0, true);
            if (_aodContent == 0) {
                dc.setColor(_accAod, CLEAR);
                dc.drawText(cx + dx, cy + (78 * s).toNumber() + dy, pick(_valFont, Graphics.FONT_SMALL), _hrStr + " BPM  " + _zoneStr, JUST);
            }
            return;
        }
        dc.setColor(_inkAod, CLEAR);
        dc.drawText(cx + dx, cy - (12 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        if (_aodContent == 0) {
            dc.setColor(_accAod, CLEAR);
            dc.drawText(cx + dx, cy + (48 * s).toNumber() + dy, pick(_valFont, Graphics.FONT_SMALL), _hrStr + " BPM  " + _zoneStr, JUST);
        }
    }
}
