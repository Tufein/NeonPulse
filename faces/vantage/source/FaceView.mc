import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Vantage: military field expedition & aviation cockpit HUD instrument (zero circular ring!).
// Features a linear sliding fighter-HUD compass heading tape, artificial-horizon wing ticks,
// corner reticle brackets, chamfered octagonal telemetry bays, and segmented tactical power bar.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 80; // 12.5 fps avionics HUD cadence
    private const TWO_PI = 6.283185307179586;
    private const HALF_PI = 1.5707963267948966;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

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

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _hudFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x111710;
    private var _topo as Number = 0x243320;
    private var _bay as Number = 0x172115;
    private var _border as Number = 0x4A6A42;
    private var _acc as Number = 0x8CE864;
    private var _acc2 as Number = 0xE8A838;
    private var _ink as Number = 0xEBF5E6;
    private var _muted as Number = 0xA0BD9A;
    private var _inkAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showCompass as Boolean = true;
    private var _field1 as Number = 12;
    private var _field2 as Number = 9;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "10:09";
    private var _secStr as String = "00";
    private var _dateStr as String = "SUN 22 NOV";
    private var _hdgDeg as Float? = null;
    private var _f1Val as String = "--";
    private var _f1Lbl as String = "ALT";
    private var _f2Val as String = "--";
    private var _f2Lbl as String = "TEMP";
    private var _batPct as Number = 86;
    private var _lowBat as Boolean = false;

    // Pre-allocated 8-point chamfered octagon polygon buffer (zero per-frame alloc)
    private var _oct as Array<Array<Numeric>>;
    private var _caret as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        var initNow = System.getTimer();
        _animAnchorMs = initNow;
        _secAnchorMs = initNow;
        _handPoly = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _oct = new Array<Array<Numeric>>[8];
        for (var i = 0; i < 8; i++) { _oct[i] = [0.0, 0.0]; }
        _caret = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        refreshSettings();
    }

    function onShow() as Void {
        _visible = true;
        refreshSettings();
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
        _topo = pal[1];
        _bay = pal[2];
        _border = pal[3];
        _acc = pal[4];
        _acc2 = pal[5];
        _ink = pal[6];
        _muted = pal[7];
        _inkAod = Cfg.dim(_ink, 0.46);
        _accAod = Cfg.dim(_acc, 0.42);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showCompass = Cfg.flag("ShowCompass", true);
        _field1 = Cfg.num("Field1", 12);
        _field2 = Cfg.num("Field2", 9);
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
        _timeFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoMedium"], :size => (86.0 * w / 454.0).toNumber() });
        _valFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoMedium"], :size => (27.0 * w / 454.0).toNumber() });
        _hudFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoMedium"], :size => (16.0 * w / 454.0).toNumber() });
        _lblFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedRegular"], :size => (15.0 * w / 454.0).toNumber() });
        _aodFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoRegular"], :size => (74.0 * w / 454.0).toNumber() });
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

    private function refreshMetrics(ct as System.ClockTime) as Void {
        if (ct.sec == _lastMetricSec) { return; }
        _lastMetricSec = ct.sec;
        _secStr = ct.sec.format("%02d");
        _batPct = Metrics.batteryPct();
        _lowBat = Metrics.lowBattery();
        var hRad = Metrics.headingRad();
        if (hRad != null) {
            var deg = (hRad * 57.2957795).toFloat();
            while (deg < 0.0) { deg += 360.0; }
            while (deg >= 360.0) { deg -= 360.0; }
            _hdgDeg = deg;
        } else {
            _hdgDeg = null;
        }
        if (_field1 > 0) {
            var d1 = Metrics.field(_field1);
            _f1Val = d1[0]; _f1Lbl = d1[1];
        } else { _f1Val = ""; _f1Lbl = ""; }
        if (_field2 > 0) {
            var d2 = Metrics.field(_field2);
            _f2Val = d2[0]; _f2Lbl = d2[1];
        } else { _f2Val = ""; _f2Lbl = ""; }
    }

    // Draws a chamfered octagonal tactical compartment (zero round pills!)
    private function drawChamferBay(dc as Dc, x as Float, y as Float, bw as Float, bh as Float,
                                    ch as Float, fillCol as Number, strokeCol as Number) as Void {
        var p0 = _oct[0]; p0[0] = x + ch;      p0[1] = y;
        var p1 = _oct[1]; p1[0] = x + bw - ch; p1[1] = y;
        var p2 = _oct[2]; p2[0] = x + bw;      p2[1] = y + ch;
        var p3 = _oct[3]; p3[0] = x + bw;      p3[1] = y + bh - ch;
        var p4 = _oct[4]; p4[0] = x + bw - ch; p4[1] = y + bh;
        var p5 = _oct[5]; p5[0] = x + ch;      p5[1] = y + bh;
        var p6 = _oct[6]; p6[0] = x;           p6[1] = y + bh - ch;
        var p7 = _oct[7]; p7[0] = x;           p7[1] = y + ch;
        dc.setColor(fillCol, CLEAR);
        dc.fillPolygon(_oct as Array<Point2D>);
        dc.setPenWidth(2);
        dc.setColor(strokeCol, CLEAR);
        for (var i = 0; i < 8; i++) {
            var a = _oct[i];
            var b = _oct[(i + 1) % 8];
            dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                        (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
        }
    }

    private function hdgMarkLabel(deg as Number) as String {
        var d = deg % 360;
        if (d < 0) { d += 360; }
        if (d == 0) { return "N"; }
        if (d == 90) { return "E"; }
        if (d == 180) { return "S"; }
        if (d == 270) { return "W"; }
        return (d / 10).format("%02d");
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
        refreshMetrics(ct);

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var tSec = animMs.toFloat() / 1000.0;

        dc.setColor(_ink, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Subtle topographic contour map rings offset in background
        dc.setPenWidth(2);
        dc.setColor(_topo, CLEAR);
        dc.drawEllipse((96 * s).toNumber(), (310 * s).toNumber(), (110 * s).toNumber(), (74 * s).toNumber());
        dc.drawEllipse((96 * s).toNumber(), (310 * s).toNumber(), (165 * s).toNumber(), (112 * s).toNumber());
        dc.drawEllipse((370 * s).toNumber(), (140 * s).toNumber(), (95 * s).toNumber(), (64 * s).toNumber());
        dc.drawEllipse((370 * s).toNumber(), (140 * s).toNumber(), (148 * s).toNumber(), (98 * s).toNumber());

        // TOP: Sliding Fighter-Jet HUD Linear Compass Heading Tape
        var curHdg = (_hdgDeg != null) ? (_hdgDeg as Float) : (32.0 + 18.0 * Math.sin(tSec * 0.65).toFloat());
        while (curHdg < 0.0) { curHdg += 360.0; }
        while (curHdg >= 360.0) { curHdg -= 360.0; }

        if (_showCompass) {
            var tapeL = (92 * s).toNumber();
            var tapeR = (362 * s).toNumber();
            var tapeY = (84 * s).toNumber();
            dc.setPenWidth(2);
            dc.setColor(_border, CLEAR);
            dc.drawLine(tapeL, tapeY, tapeR, tapeY);

            // 2.6 px per degree across linear tape
            var pxPerDeg = 2.6 * s;
            var baseStep = ((curHdg / 15.0).toNumber()) * 15;
            var fHud = pick(_hudFont, Graphics.FONT_XTINY);
            for (var off = -4; off <= 4; off++) {
                var degVal = baseStep + off * 15;
                var delta = degVal.toFloat() - curHdg;
                var tx = cx + (delta * pxPerDeg).toNumber();
                if (tx < tapeL + (8 * s).toNumber() || tx > tapeR - (8 * s).toNumber()) { continue; }
                var major = (degVal % 30 == 0);
                var normDeg = degVal % 360;
                if (normDeg < 0) { normDeg += 360; }
                var isNorth = (normDeg == 0);
                dc.setPenWidth(major ? (2 * s).toNumber() : 1);
                dc.setColor(isNorth ? _acc2 : (major ? _acc : _muted), CLEAR);
                dc.drawLine(tx, tapeY - ((major ? 10 : 6) * s).toNumber(), tx, tapeY);
                if (major) {
                    dc.drawText(tx, tapeY - (22 * s).toNumber(), fHud, hdgMarkLabel(normDeg), JUST);
                }
            }

            // Center inverted tactical heading caret
            var c0 = _caret[0]; c0[0] = cx.toFloat();           c0[1] = (tapeY + 2 * s);
            var c1 = _caret[1]; c1[0] = (cx - 6 * s);           c1[1] = (tapeY + 10 * s);
            var c2 = _caret[2]; c2[0] = (cx + 6 * s);           c2[1] = (tapeY + 10 * s);
            dc.setColor(_acc, CLEAR);
            dc.fillPolygon(_caret as Array<Point2D>);

            // Live numeric heading tag at top
            var hdgInt = curHdg.toNumber() % 360;
            dc.setColor(_acc2, CLEAR);
            dc.drawText(cx, (38 * s).toNumber(), fHud, "HDG " + hdgInt.format("%03d") + "°", JUST);
        }

        if (_dialStyle == 0) {
            if (ct.sec != _lastSec) {
                _lastSec = ct.sec;
                _secAnchorMs = nowMs;
            }
            var subMsA = nowMs - _secAnchorMs;
            if (subMsA < 0 || subMsA > 1200) { subMsA = 0; }
            var smoothSec = ct.sec.toFloat() + (subMsA.toFloat() / 1000.0);
            drawAnalogVantage(dc, cx, cy, s, ct, smoothSec, tSec, false);
            return;
        }

        // 4 Corner HUD Reticle Brackets framing central flight deck
        var fx0 = (44 * s).toNumber();
        var fx1 = (410 * s).toNumber();
        var fy0 = (114 * s).toNumber();
        var fy1 = (232 * s).toNumber();
        var br = (16 * s).toNumber();
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.drawLine(fx0, fy0, fx0 + br, fy0); dc.drawLine(fx0, fy0, fx0, fy0 + br);
        dc.drawLine(fx1, fy0, fx1 - br, fy0); dc.drawLine(fx1, fy0, fx1, fy0 + br);
        dc.drawLine(fx0, fy1, fx0 + br, fy1); dc.drawLine(fx0, fy1, fx0, fy1 - br);
        dc.drawLine(fx1, fy1, fx1 - br, fy1); dc.drawLine(fx1, fy1, fx1, fy1 - br);

        // Gently oscillating Artificial-Horizon flanking pitch wing ticks
        var pitchShift = (7.0 * Math.sin(tSec * 1.4).toFloat() * s).toNumber();
        var wingY = (172 * s).toNumber() + pitchShift;
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(_acc2, CLEAR);
        dc.drawLine(fx0 + (8 * s).toNumber(), wingY, fx0 + (32 * s).toNumber(), wingY);
        dc.drawLine(fx0 + (32 * s).toNumber(), wingY, fx0 + (32 * s).toNumber(), wingY + (7 * s).toNumber());
        dc.drawLine(fx1 - (32 * s).toNumber(), wingY, fx1 - (8 * s).toNumber(), wingY);
        dc.drawLine(fx1 - (32 * s).toNumber(), wingY, fx1 - (32 * s).toNumber(), wingY + (7 * s).toNumber());

        // Date tag + Stencil Time + Live Scanning Tactical Pip
        var dateCol = Cfg.lerp(_muted, _ink, 0.25);
        if (_showDate) {
            dc.setColor(dateCol, CLEAR);
            dc.drawText(cx, (126 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }
        dc.setColor(_ink, CLEAR);
        dc.drawText(cx, (176 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);

        // Scanning HUD sweep bar + seconds tag along bottom of central reticle
        var scanSpan = (180 * s).toNumber();
        var scanPos = (((0.5 + 0.5 * Math.sin(tSec * 2.1).toFloat()) * scanSpan.toFloat())).toNumber();
        var scanX0 = cx - scanSpan / 2;
        dc.setPenWidth(2);
        dc.setColor(_border, CLEAR);
        dc.drawLine(scanX0, fy1 - (10 * s).toNumber(), scanX0 + scanSpan, fy1 - (10 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.fillRectangle(scanX0 + scanPos - (12 * s).toNumber(), fy1 - (12 * s).toNumber(), (24 * s).toNumber(), (4 * s).toNumber());
        dc.setColor(_acc2, CLEAR);
        dc.drawText(fx1 - (40 * s).toNumber(), (126 * s).toNumber(), pick(_hudFont, Graphics.FONT_XTINY), _secStr + "S", JUST);

        // LOWER DECK: Two Chamfered Octagonal Tactical Telemetry Bays
        var bayW = (156 * s).toNumber();
        var bayH = (88 * s).toNumber();
        var bayY = (252 * s).toNumber();
        var ch = 12.0 * s;
        var leftBx = cx - bayW - (8 * s).toNumber();
        var rightBx = cx + (8 * s).toNumber();
        drawChamferBay(dc, leftBx.toFloat(), bayY.toFloat(), bayW.toFloat(), bayH.toFloat(), ch, _bay, _border);
        drawChamferBay(dc, rightBx.toFloat(), bayY.toFloat(), bayW.toFloat(), bayH.toFloat(), ch, _bay, _border);

        if (_field1 > 0) {
            dc.setColor(_acc, CLEAR);
            dc.drawText(leftBx + bayW / 2, bayY + (32 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _f1Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(leftBx + bayW / 2, bayY + (64 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f1Lbl, JUST);
        }
        if (_field2 > 0) {
            dc.setColor(_ink, CLEAR);
            dc.drawText(rightBx + bayW / 2, bayY + (32 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _f2Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(rightBx + bayW / 2, bayY + (64 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f2Lbl, JUST);
        }

        // Bottom 10-block Segmented Tactical Battery Gauge
        var bN = 10;
        var bW = (13 * s).toNumber();
        var bG = (4 * s).toNumber();
        var bTot = bN * bW + (bN - 1) * bG;
        var bX0 = cx - bTot / 2;
        var bY = (362 * s).toNumber();
        var lit = (_batPct + 5) / 10;
        var batCol = _lowBat ? 0xFF3A3A : _acc;
        for (var k = 0; k < bN; k++) {
            dc.setColor((k < lit) ? batCol : _border, CLEAR);
            dc.fillRectangle(bX0 + k * (bW + bG), bY, bW, (10 * s).toNumber());
        }
        dc.setColor(_lowBat ? 0xFF3A3A : dateCol, CLEAR);
        dc.drawText(cx, (394 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "PWR " + _batPct + "%", JUST);
    }

    private function drawBroadArrowHand(dc as Dc, cx as Number, cy as Number, angRad as Float,
                                        len as Float, tail as Float, hw as Float,
                                        col as Number, innerCol as Number) as Void {
        var ca = Math.cos(angRad).toFloat();
        var sa = Math.sin(angRad).toFloat();
        var pxv = -sa;
        var pyv = ca;
        var shoulder = len * 0.72;
        var p0 = _handPoly[0]; p0[0] = cx.toFloat() - ca * tail + pxv * (hw * 0.65); p0[1] = cy.toFloat() - sa * tail + pyv * (hw * 0.65);
        var p1 = _handPoly[1]; p1[0] = cx.toFloat() + ca * shoulder + pxv * hw;      p1[1] = cy.toFloat() + sa * shoulder + pyv * hw;
        var p2 = _handPoly[2]; p2[0] = cx.toFloat() + ca * len;                       p2[1] = cy.toFloat() + sa * len;
        var p3 = _handPoly[3]; p3[0] = cx.toFloat() + ca * shoulder - pxv * hw;      p3[1] = cy.toFloat() + sa * shoulder - pyv * hw;
        var p4 = _handPoly[4]; p4[0] = cx.toFloat() - ca * tail - pxv * (hw * 0.65); p4[1] = cy.toFloat() - sa * tail - pyv * (hw * 0.65);
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_handPoly as Array<Point2D>);
        // Center luminous trench
        dc.setPenWidth(2);
        dc.setColor(innerCol, CLEAR);
        dc.drawLine((cx.toFloat() + ca * (len * 0.22)).toNumber(), (cy.toFloat() + sa * (len * 0.22)).toNumber(),
                    (cx.toFloat() + ca * (len * 0.68)).toNumber(), (cy.toFloat() + sa * (len * 0.68)).toNumber());
    }

    private function drawAnalogVantage(dc as Dc, cx as Number, cy as Number, s as Float,
                                       ct as System.ClockTime, smoothSec as Float, tSec as Float, aod as Boolean) as Void {
        var acy = aod ? cy : (216 * s).toNumber();
        var rDial = aod ? (142.0 * s) : (122.0 * s);
        var hrCol = aod ? _inkAod : _ink;
        var accCol = aod ? _accAod : _acc;

        // 360-degree tactical compass dial ticks around hub
        for (var i = 0; i < 60; i++) {
            var isHr = (i % 5 == 0);
            var isCard = (i % 15 == 0);
            if (aod && !isCard) { continue; }
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            var tIn = rDial - (isCard ? 14.0 : (isHr ? 9.0 : 5.0)) * s;
            dc.setPenWidth(((isCard ? 3 : (isHr ? 2 : 1)) * s).toNumber() < 1 ? 1 : ((isCard ? 3 : (isHr ? 2 : 1)) * s).toNumber());
            dc.setColor(i == 0 ? _acc2 : (isCard ? accCol : (isHr ? hrCol : _border)), CLEAR);
            dc.drawLine((cx.toFloat() + ca * tIn).toNumber(), (acy.toFloat() + sa * tIn).toNumber(),
                        (cx.toFloat() + ca * rDial).toNumber(), (acy.toFloat() + sa * rDial).toNumber());
        }

        if (!aod) {
            // Subtle oscillating artificial-horizon pitch wing ticks at 9 & 3 o'clock
            var pitchShift = (6.0 * Math.sin(tSec * 1.4).toFloat() * s).toNumber();
            var wy = acy + pitchShift;
            dc.setPenWidth(2);
            dc.setColor(_acc2, CLEAR);
            dc.drawLine(cx - (102 * s).toNumber(), wy, cx - (78 * s).toNumber(), wy);
            dc.drawLine(cx + (78 * s).toNumber(), wy, cx + (102 * s).toNumber(), wy);

            // Corner HUD reticle brackets around dial (above lower bays)
            var bx0 = cx - (136 * s).toNumber(); var bx1 = cx + (136 * s).toNumber();
            var by0 = acy - (118 * s).toNumber(); var by1 = acy + (94 * s).toNumber();
            var br = (14 * s).toNumber();
            dc.setPenWidth(2);
            dc.setColor(_acc, CLEAR);
            dc.drawLine(bx0, by0, bx0 + br, by0); dc.drawLine(bx0, by0, bx0, by0 + br);
            dc.drawLine(bx1, by0, bx1 - br, by0); dc.drawLine(bx1, by0, bx1, by0 + br);
            dc.drawLine(bx0, by1, bx0 + br, by1); dc.drawLine(bx0, by1, bx0, by1 - br);
            dc.drawLine(bx1, by1, bx1 - br, by1); dc.drawLine(bx1, by1, bx1, by1 - br);

            var dateColA = Cfg.lerp(_muted, _ink, 0.25);
            if (_showDate) {
                dc.setColor(dateColA, CLEAR);
                dc.drawText(cx, (162 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _dateStr, JUST);
            }

            // Compact chamfered octagonal telemetry bays below dial
            var bayW = (130 * s).toNumber();
            var bayH = (50 * s).toNumber();
            var bayY = (318 * s).toNumber();
            var ch = 8.0 * s;
            var leftBx = cx - bayW - (8 * s).toNumber();
            var rightBx = cx + (8 * s).toNumber();
            drawChamferBay(dc, leftBx.toFloat(), bayY.toFloat(), bayW.toFloat(), bayH.toFloat(), ch, _bay, _border);
            drawChamferBay(dc, rightBx.toFloat(), bayY.toFloat(), bayW.toFloat(), bayH.toFloat(), ch, _bay, _border);
            if (_field1 > 0) {
                dc.setColor(_acc, CLEAR);
                dc.drawText(leftBx + bayW / 2, bayY + (17 * s).toNumber(), pick(_hudFont, Graphics.FONT_XTINY), _f1Val, JUST);
                dc.setColor(_muted, CLEAR);
                dc.drawText(leftBx + bayW / 2, bayY + (37 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f1Lbl, JUST);
            }
            if (_field2 > 0) {
                dc.setColor(_ink, CLEAR);
                dc.drawText(rightBx + bayW / 2, bayY + (17 * s).toNumber(), pick(_hudFont, Graphics.FONT_XTINY), _f2Val, JUST);
                dc.setColor(_muted, CLEAR);
                dc.drawText(rightBx + bayW / 2, bayY + (37 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f2Lbl, JUST);
            }

            // Bottom 10-block tactical power bar
            var bN = 10; var bW = (11 * s).toNumber(); var bG = (3 * s).toNumber();
            var bX0 = cx - (bN * bW + (bN - 1) * bG) / 2;
            var bY = (378 * s).toNumber();
            var lit = (_batPct + 5) / 10;
            var batCol = _lowBat ? 0xFF3A3A : _acc;
            for (var k = 0; k < bN; k++) {
                dc.setColor((k < lit) ? batCol : _border, CLEAR);
                dc.fillRectangle(bX0 + k * (bW + bG), bY, bW, (7 * s).toNumber());
            }
            dc.setColor(_lowBat ? 0xFF3A3A : dateColA, CLEAR);
            dc.drawText(cx, (402 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "PWR " + _batPct + "%", JUST);
        }

        // Military broad-arrow / sword hands
        var secFrac = aod ? 0.0 : (smoothSec / 60.0);
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawBroadArrowHand(dc, cx, acy, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 14.0 * s, 7.6 * s, hrCol, aod ? 0x000000 : _bg);
        drawBroadArrowHand(dc, cx, acy, minFrac * TWO_PI - HALF_PI, rDial * 0.84, 16.0 * s, 5.4 * s, accCol, aod ? 0x000000 : _bg);

        if (!aod) {
            var sAng = secFrac * TWO_PI - HALF_PI;
            var sc = Math.cos(sAng).toFloat();
            var ss = Math.sin(sAng).toFloat();
            var sx1 = (cx.toFloat() + sc * (rDial - 8.0 * s)).toNumber();
            var sy1 = (acy.toFloat() + ss * (rDial - 8.0 * s)).toNumber();
            dc.setPenWidth(2);
            dc.setColor(_acc2, CLEAR);
            dc.drawLine((cx.toFloat() - sc * 24.0 * s).toNumber(), (acy.toFloat() - ss * 24.0 * s).toNumber(), sx1, sy1);
            dc.fillRectangle(sx1 - 3, sy1 - 3, 6, 6);
        }

        dc.setColor(accCol, CLEAR);
        dc.fillCircle(cx, acy, (7 * s).toNumber());
        dc.setColor(aod ? 0x000000 : _bg, CLEAR);
        dc.fillCircle(cx, acy, (3 * s).toNumber());
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateTime(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_dialStyle == 0) {
            drawAnalogVantage(dc, cx + dx, cy + dy, s, ct, 0.0, 0.0, true);
            if (_aodContent == 0) {
                dc.setColor(_accAod, CLEAR);
                dc.drawText(cx + dx, cy + (78 * s).toNumber() + dy, pick(_lblFont, Graphics.FONT_XTINY), "PWR " + _batPct + "%", JUST);
            }
            return;
        }
        if (_aodContent == 0) {
            var bx0 = cx - (116 * s).toNumber() + dx;
            var bx1 = cx + (116 * s).toNumber() + dx;
            var by0 = cy - (56 * s).toNumber() + dy;
            var by1 = cy + (44 * s).toNumber() + dy;
            var br = (14 * s).toNumber();
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(_accAod, CLEAR);
            dc.drawLine(bx0, by0, bx0 + br, by0); dc.drawLine(bx0, by0, bx0, by0 + br);
            dc.drawLine(bx1, by0, bx1 - br, by0); dc.drawLine(bx1, by0, bx1, by0 + br);
            dc.drawLine(bx0, by1, bx0 + br, by1); dc.drawLine(bx0, by1, bx0, by1 - br);
            dc.drawLine(bx1, by1, bx1 - br, by1); dc.drawLine(bx1, by1, bx1, by1 - br);
            dc.drawText(cx + dx, cy + (66 * s).toNumber() + dy, pick(_lblFont, Graphics.FONT_XTINY), "PWR " + _batPct + "%", JUST);
        }
        dc.setColor(_inkAod, CLEAR);
        dc.drawText(cx + dx, cy - (6 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
    }
}
