import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Tempo: athletic motorsport/running speedometer with forward-leaning RobotoItalic numerals,
// 10-block F1 RPM HR-zone chevron counter, sweeping slanted seconds rev-bar, and diagonal split telemetry deck.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps race rev sweep
    private const EASE_MS = 650;
    private const TWO_PI = 6.283185307179586;
    private const HALF_PI = 1.5707963267948966;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const LEFT_VC = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RIGHT_VC = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Eased metric bars [f1, f2]
    private var _easeStartMs as Number = -1;
    private var _disp0 as Float = 0.0;
    private var _disp1 as Float = 0.0;
    private var _start0 as Float = 0.0;
    private var _start1 as Float = 0.0;
    private var _tgt0 as Float = 0.0;
    private var _tgt1 as Float = 0.0;

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x0E1013;
    private var _card as Number = 0x181C22;
    private var _border as Number = 0x2B323D;
    private var _acc as Number = 0xDBFF00;
    private var _acc2 as Number = 0x2CE8FF;
    private var _ink as Number = 0xF7F9FA;
    private var _muted as Number = 0xACB6C4;
    private var _inkAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _field1 as Number = 8;
    private var _field2 as Number = 5;
    private var _calGoal as Number = 2400;
    private var _hrMax as Number = 190;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;
    private var _dialStyle as Number = 0;
    private var _handPoly as Array<Array<Numeric>> = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];

    // Cached strings (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "10:09";
    private var _secStr as String = "00";
    private var _dateStr as String = "SUN 22 NOV";
    private var _hrStr as String = "--";
    private var _hrZone as Number = 0;
    private var _f1Val as String = "--";
    private var _f1Lbl as String = "KM";
    private var _f2Val as String = "--";
    private var _f2Lbl as String = "ACT";
    private var _batPct as Number = 86;
    private var _lowBat as Boolean = false;

    // Pre-allocated skewed quad buffer (zero per-frame alloc)
    private var _quad as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        var now = System.getTimer();
        _animAnchorMs = now;
        _secAnchorMs = now;
        _quad = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        refreshSettings();
    }

    function onShow() as Void {
        _visible = true;
        refreshSettings();
        _disp0 = 0.0; _disp1 = 0.0;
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
        _lastSec = -1;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
        _disp0 = 0.0; _disp1 = 0.0;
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
        var now = System.getTimer();
        _animAnchorMs = now;
        _secAnchorMs = now;
        _lastSec = -1;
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
        _card = pal[1];
        _border = pal[2];
        _acc = pal[3];
        _acc2 = pal[4];
        _ink = pal[5];
        _muted = pal[6];
        _inkAod = Cfg.dim(_ink, 0.46);
        _accAod = Cfg.dim(_acc, 0.40);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _field1 = Cfg.num("Field1", 8);
        _field2 = Cfg.num("Field2", 5);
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
        _timeFont = Graphics.getVectorFont({ :face => ["RobotoItalic", "RobotoCondensedBold", "RobotoRegular"], :size => (86.0 * w / 454.0).toNumber() });
        _secFont = Graphics.getVectorFont({ :face => ["RobotoItalic", "RobotoCondensedBold"], :size => (30.0 * w / 454.0).toNumber() });
        _valFont = Graphics.getVectorFont({ :face => ["RobotoItalic", "RobotoCondensedBold"], :size => (34.0 * w / 454.0).toNumber() });
        _dateFont = Graphics.getVectorFont({ :face => ["RobotoItalic", "RobotoMedium", "RobotoRegular"], :size => (17.0 * w / 454.0).toNumber() });
        _lblFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoMedium", "RobotoRegular"], :size => (15.0 * w / 454.0).toNumber() });
        _aodFont = Graphics.getVectorFont({ :face => ["RobotoItalic", "RobotoRegular"], :size => (78.0 * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function fieldFrac(fid as Number) as Float {
        var info = ActivityMonitor.getInfo();
        if (fid == 1) { return Metrics.clamp(Metrics.batteryPct() / 100.0); }
        if (fid == 2) { return Metrics.stepsFrac(0); }
        if (fid == 3) { return Metrics.hrFrac(_hrMax); }
        if (fid == 4) {
            var c = (info.calories != null) ? (info.calories as Number) : 0;
            return Metrics.clamp(c.toFloat() / _calGoal.toFloat());
        }
        if (fid == 5) {
            var am = Metrics.activeMinutes();
            return (am != null) ? Metrics.clamp(am.toFloat() / 60.0) : 0.0;
        }
        if (fid == 6) {
            var bb = Metrics.bodyBattery();
            return (bb != null) ? Metrics.clamp(bb.toFloat() / 100.0) : 0.0;
        }
        if (fid == 7) { return Metrics.ringFrac(5, _calGoal); }
        if (fid == 8) { return Metrics.ringFrac(6, _calGoal); }
        return 0.5;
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
        _secStr = ct.sec.format("%02d");
        var hr = Metrics.heartRate();
        _hrStr = (hr != null) ? hr.toString() : "--";
        _hrZone = Metrics.hrZone(hr, _hrMax);
        _batPct = Metrics.batteryPct();
        _lowBat = Metrics.lowBattery();
        if (_field1 > 0) {
            var d1 = Metrics.field(_field1);
            _f1Val = d1[0]; _f1Lbl = d1[1];
        } else { _f1Val = ""; _f1Lbl = ""; }
        if (_field2 > 0) {
            var d2 = Metrics.field(_field2);
            _f2Val = d2[0]; _f2Lbl = d2[1];
        } else { _f2Val = ""; _f2Lbl = ""; }
        var nf0 = fieldFrac(_field1);
        var nf1 = fieldFrac(_field2);
        if (_easeStartMs < 0 || (nf0 - _tgt0).abs() > 0.002 || (nf1 - _tgt1).abs() > 0.002) {
            _start0 = _disp0; _start1 = _disp1;
            _tgt0 = nf0; _tgt1 = nf1;
            _easeStartMs = nowMs;
        }
    }

    // Draws a forward-slanted parallelogram (top shifted right by skew)
    private function fillSkewRect(dc as Dc, x as Float, y as Float, bw as Float, bh as Float,
                                  skew as Float, col as Number) as Void {
        var q0 = _quad[0]; q0[0] = x + skew;      q0[1] = y;
        var q1 = _quad[1]; q1[0] = x + bw + skew; q1[1] = y;
        var q2 = _quad[2]; q2[0] = x + bw;        q2[1] = y + bh;
        var q3 = _quad[3]; q3[0] = x;             q3[1] = y + bh;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_quad as Array<Point2D>);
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

        var el = nowMs - _easeStartMs;
        if (_easeStartMs < 0 || el >= EASE_MS || el < 0) {
            _disp0 = _tgt0; _disp1 = _tgt1;
        } else {
            var p = el.toFloat() / EASE_MS.toFloat();
            var inv = 1.0 - p;
            var e = 1.0 - inv * inv * inv;
            _disp0 = _start0 + (_tgt0 - _start0) * e;
            _disp1 = _start1 + (_tgt1 - _start1) * e;
        }

        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0 || subMs > 1200) { subMs = 0; }
        var smoothSec = ct.sec.toFloat() + Metrics.clamp(subMs.toFloat() / 1000.0);

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var tSec = animMs.toFloat() / 1000.0;
        var pulse = 0.5 + 0.5 * Math.sin(tSec * 5.2).toFloat();

        dc.setColor(_ink, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Subtle diagonal racing stripe watermark across top-right
        fillSkewRect(dc, 314.0 * s, 0.0, 26.0 * s, 118.0 * s, 28.0 * s, Cfg.lerp(_bg, _acc, 0.08));
        fillSkewRect(dc, 350.0 * s, 0.0, 12.0 * s, 118.0 * s, 28.0 * s, Cfg.lerp(_bg, _acc, 0.05));

        // TOP: 10-block F1 RPM Heart-Rate Zone Chevron Bar
        var rpmN = 10;
        var rpmW = 18.0 * s;
        var rpmGap = 5.0 * s;
        var rpmTotal = rpmN.toFloat() * rpmW + (rpmN - 1).toFloat() * rpmGap;
        var rpmStartX = cx.toFloat() - rpmTotal * 0.5 - 4.0 * s;
        var activeBlocks = (_hrZone > 0) ? (_hrZone * 2) : 2;
        for (var i = 0; i < rpmN; i++) {
            var zCol = Cfg.ZONE_COLS[i / 2] as Number;
            var rx = rpmStartX + i.toFloat() * (rpmW + rpmGap);
            var bh = (11.0 + (i.toFloat() * 0.9)) * s;
            var ry = 76.0 * s - bh;
            var lit = (i < activeBlocks);
            var col = lit ? ((i == activeBlocks - 1) ? Cfg.lerp(zCol, _ink, 0.25 + 0.35 * pulse) : zCol)
                          : Cfg.lerp(_bg, zCol, 0.20);
            fillSkewRect(dc, rx, ry, rpmW, bh, 6.0 * s, col);
        }

        if (_dialStyle == 0) {
            drawAnalogTempo(dc, cx, cy, s, ct, smoothSec, pulse, false);
            return;
        }

        // Date (left) & live HR zone readout (right)
        var hiMuted = Cfg.lerp(_muted, _ink, 0.34);
        if (_showDate) {
            dc.setColor(hiMuted, CLEAR);
            dc.drawText((78 * s).toNumber(), (104 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, LEFT_VC);
        }
        var zStr = (_hrZone > 0) ? ("Z" + _hrZone.toString()) : "HR";
        dc.setColor(Cfg.lerp(_acc2, _ink, 0.22), CLEAR);
        dc.drawText((376 * s).toNumber(), (104 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _hrStr + " " + zStr, RIGHT_VC);

        // HERO: Giant forward-leaning Italic Time + Skewed Neon Seconds Badge
        dc.setColor(_ink, CLEAR);
        dc.drawText((194 * s).toNumber(), (162 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);

        // Skewed solid accent seconds badge on right
        fillSkewRect(dc, 318.0 * s, 134.0 * s, 68.0 * s, 54.0 * s, 12.0 * s, _acc);
        dc.setColor(_bg, CLEAR);
        dc.drawText((356 * s).toNumber(), (162 * s).toNumber(), pick(_secFont, Graphics.FONT_SMALL), _secStr, JUST);

        // Sweeping 12-chevron Kinetic Seconds Rev-Strip (edge-to-edge athletic speed rail)
        var revN = 12;
        var revW = 24.0 * s;
        var revGap = 5.0 * s;
        var revTotal = revN.toFloat() * revW + (revN - 1).toFloat() * revGap;
        var revX0 = cx.toFloat() - revTotal * 0.5 - 4.0 * s;
        var secF = smoothSec / 60.0;
        var exactIdx = secF * revN.toFloat();
        for (var r = 0; r < revN; r++) {
            var bx = revX0 + r.toFloat() * (revW + revGap);
            var colR = _border;
            if (r.toFloat() + 1.0 <= exactIdx) {
                colR = _acc;
            } else if (r.toFloat() < exactIdx) {
                var frac = exactIdx - r.toFloat();
                colR = Cfg.lerp(_border, _acc, 0.25 + 0.75 * frac);
            }
            fillSkewRect(dc, bx, 212.0 * s, revW, 12.0 * s, 6.0 * s, colR);
        }

        // LOWER DECK: Asymmetric Diagonal Split Telemetry Bay (skewed card divided by '/')
        fillSkewRect(dc, 50.0 * s, 240.0 * s, 342.0 * s, 112.0 * s, 14.0 * s, _card);

        // Diagonal racing slash dividing left and right fields
        dc.setPenWidth((3 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.drawLine((238 * s).toNumber(), (240 * s).toNumber(), (221 * s).toNumber(), (352 * s).toNumber());

        // Left Telemetry Metric + angled bar
        if (_field1 > 0) {
            dc.setColor(hiMuted, CLEAR);
            dc.drawText((82 * s).toNumber(), (262 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f1Lbl, LEFT_VC);
            dc.setColor(_ink, CLEAR);
            dc.drawText((80 * s).toNumber(), (300 * s).toNumber(), pick(_valFont, Graphics.FONT_MEDIUM), _f1Val, LEFT_VC);
            fillSkewRect(dc, 74.0 * s, 334.0 * s, 126.0 * s, 7.0 * s, 4.0 * s, _border);
            var fw0 = 126.0 * s * _disp0;
            if (fw0 > 2.0) { fillSkewRect(dc, 74.0 * s, 334.0 * s, fw0, 7.0 * s, 4.0 * s, _acc); }
        }

        // Right Telemetry Metric + angled bar
        if (_field2 > 0) {
            dc.setColor(hiMuted, CLEAR);
            dc.drawText((256 * s).toNumber(), (262 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f2Lbl, LEFT_VC);
            dc.setColor(_ink, CLEAR);
            dc.drawText((254 * s).toNumber(), (300 * s).toNumber(), pick(_valFont, Graphics.FONT_MEDIUM), _f2Val, LEFT_VC);
            fillSkewRect(dc, 248.0 * s, 334.0 * s, 126.0 * s, 7.0 * s, 4.0 * s, _border);
            var fw1 = 126.0 * s * _disp1;
            if (fw1 > 2.0) { fillSkewRect(dc, 248.0 * s, 334.0 * s, fw1, 7.0 * s, 4.0 * s, _acc2); }
        }

        // Bottom slanted battery gauge
        var batCol = _lowBat ? 0xFF3B4E : _acc;
        fillSkewRect(dc, 152.0 * s, 372.0 * s, 146.0 * s, 7.0 * s, 4.0 * s, _border);
        fillSkewRect(dc, 152.0 * s, 372.0 * s, 146.0 * s * Metrics.clamp(_batPct / 100.0), 7.0 * s, 4.0 * s, batCol);
        dc.setColor(_lowBat ? 0xFF3B4E : hiMuted, CLEAR);
        dc.drawText(cx, (398 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "BAT " + _batPct + "%", JUST);
    }

    private function drawTachHand(dc as Dc, cx as Number, cy as Number, angRad as Float,
                                  len as Float, tail as Float, hwBase as Float, hwTip as Float, col as Number) as Void {
        var ca = Math.cos(angRad).toFloat();
        var sa = Math.sin(angRad).toFloat();
        var pxv = -sa;
        var pyv = ca;
        var bx = cx.toFloat() - ca * tail;
        var by = cy.toFloat() - sa * tail;
        var tx = cx.toFloat() + ca * len;
        var ty = cy.toFloat() + sa * len;
        var p0 = _handPoly[0]; p0[0] = bx + pxv * hwBase; p0[1] = by + pyv * hwBase;
        var p1 = _handPoly[1]; p1[0] = tx + pxv * hwTip;  p1[1] = ty + pyv * hwTip;
        var p2 = _handPoly[2]; p2[0] = tx - pxv * hwTip;  p2[1] = ty - pyv * hwTip;
        var p3 = _handPoly[3]; p3[0] = bx - pxv * hwBase; p3[1] = by - pyv * hwBase;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_handPoly as Array<Point2D>);
    }

    private function drawAnalogTempo(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float, pulse as Float, aod as Boolean) as Void {
        var acy = aod ? cy : (192 * s).toNumber();
        var rDial = aod ? (138.0 * s) : (98.0 * s);
        var hrCol = aod ? _inkAod : _ink;
        var accCol = aod ? _accAod : _acc;

        // Motorsport tachometer ticks (redline band in upper-right quadrant 12->3!)
        for (var i = 0; i < 60; i++) {
            var isHr = (i % 5 == 0);
            if (aod && !isHr) { continue; }
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            var isRedline = (!aod && i >= 0 && i <= 15);
            var tIn = rDial - (isHr ? 14.0 : 6.0) * s;
            var col = isRedline ? (isHr ? 0xFF3B4E : Cfg.lerp(_bg, 0xFF3B4E, 0.55)) : (isHr ? hrCol : _border);
            dc.setPenWidth(((isHr ? 4 : 2) * s).toNumber() < 1 ? 1 : ((isHr ? 4 : 2) * s).toNumber());
            dc.setColor(col, CLEAR);
            dc.drawLine((cx.toFloat() + ca * tIn).toNumber(), (acy.toFloat() + sa * tIn).toNumber(),
                        (cx.toFloat() + ca * rDial).toNumber(), (acy.toFloat() + sa * rDial).toNumber());
        }

        if (!aod) {
            // Subtle inner dark tach hub disc
            dc.setPenWidth(1);
            dc.setColor(_border, CLEAR);
            dc.drawCircle(cx, acy, (rDial - 22.0 * s).toNumber());

            // Date & HR-zone italic tags flanking tach dial cleanly outside ticks
            var hiMutedA = Cfg.lerp(_muted, _ink, 0.34);
            if (_showDate) {
                dc.setColor(hiMutedA, CLEAR);
                dc.drawText((115 * s).toNumber(), (192 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, RIGHT_VC);
            }
            var zStr = (_hrZone > 0) ? ("Z" + _hrZone.toString()) : "HR";
            dc.setColor(Cfg.lerp(_acc2, _ink, 0.22), CLEAR);
            dc.drawText((339 * s).toNumber(), (192 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _hrStr + " " + zStr, LEFT_VC);

            // Diagonal Split Telemetry Bay below tach dial (extra breathing room between label & value)
            fillSkewRect(dc, 76.0 * s, 306.0 * s, 290.0 * s, 72.0 * s, 12.0 * s, _card);
            dc.setPenWidth((3 * s).toNumber());
            dc.setColor(_acc, CLEAR);
            dc.drawLine((232 * s).toNumber(), (306 * s).toNumber(), (220 * s).toNumber(), (378 * s).toNumber());
            if (_field1 > 0) {
                dc.setColor(hiMutedA, CLEAR);
                dc.drawText((98 * s).toNumber(), (324 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f1Lbl, LEFT_VC);
                dc.setColor(_ink, CLEAR);
                dc.drawText((94 * s).toNumber(), (356 * s).toNumber(), pick(_secFont, Graphics.FONT_SMALL), _f1Val, LEFT_VC);
            }
            if (_field2 > 0) {
                dc.setColor(hiMutedA, CLEAR);
                dc.drawText((246 * s).toNumber(), (324 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f2Lbl, LEFT_VC);
                dc.setColor(_ink, CLEAR);
                dc.drawText((242 * s).toNumber(), (356 * s).toNumber(), pick(_secFont, Graphics.FONT_SMALL), _f2Val, LEFT_VC);
            }
            // Slanted battery gauge at bottom
            var batCol = _lowBat ? 0xFF3B4E : _acc;
            fillSkewRect(dc, 152.0 * s, 388.0 * s, 146.0 * s, 6.0 * s, 4.0 * s, _border);
            fillSkewRect(dc, 152.0 * s, 388.0 * s, 146.0 * s * Metrics.clamp(_batPct / 100.0), 6.0 * s, 4.0 * s, batCol);
            dc.setColor(_lowBat ? 0xFF3B4E : hiMutedA, CLEAR);
            dc.drawText(cx, (409 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "BAT " + _batPct + "%", JUST);
        }

        // Aggressive tapered racing-needle hands
        var secFrac = aod ? 0.0 : (smoothSec / 60.0);
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawTachHand(dc, cx, acy, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 16.0 * s, 6.5 * s, 1.5 * s, hrCol);
        drawTachHand(dc, cx, acy, minFrac * TWO_PI - HALF_PI, rDial * 0.84, 18.0 * s, 4.8 * s, 1.2 * s, aod ? accCol : _acc2);

        if (!aod) {
            drawTachHand(dc, cx, acy, secFrac * TWO_PI - HALF_PI, rDial * 0.92, 26.0 * s, 2.2 * s, 0.8 * s,
                         Cfg.lerp(_acc, 0xFF3B4E, 0.20 + 0.20 * pulse));
        }

        dc.setColor(accCol, CLEAR);
        dc.fillCircle(cx, acy, (8 * s).toNumber());
        dc.setColor(aod ? 0x000000 : _bg, CLEAR);
        dc.fillCircle(cx, acy, (3.5 * s).toNumber());
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateTime(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_dialStyle == 0) {
            drawAnalogTempo(dc, cx + dx, cy + dy, s, ct, 0.0, 0.0, true);
            if (_aodContent == 0) {
                dc.setColor(_accAod, CLEAR);
                dc.drawText(cx + dx, cy + (74 * s).toNumber() + dy, pick(_dateFont, Graphics.FONT_XTINY), _hrStr + " BPM  /  " + _batPct + "%", JUST);
            }
            return;
        }
        dc.setColor(_inkAod, CLEAR);
        dc.drawText(cx + dx, cy - (10 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        if (_aodContent == 0) {
            dc.setColor(_accAod, CLEAR);
            dc.drawText(cx + dx, cy + (48 * s).toNumber() + dy, pick(_dateFont, Graphics.FONT_XTINY), _hrStr + " BPM  /  " + _batPct + "%", JUST);
        }
    }
}
