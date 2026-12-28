import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Luna: celestial observatory planisphere with an astronomically calculated cratered moon phase disc,
// inclined elliptical brass orbit with live orbiting seconds planetoid, constellation asterisms,
// twinkling 4-point diamond stars, and airy spaced luxury typography.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 80; // 12.5 fps serene celestial cadence
    private const TWO_PI = 6.283185307179586;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    // 12 deterministic stars (x, y, phase) forming two delicate flanking asterisms
    private const STAR_X = [94, 126, 152, 82, 304, 336, 364, 344, 68, 386, 114, 342];
    private const STAR_Y = [118, 92, 124, 158, 98, 122, 96, 156, 224, 224, 334, 334];
    private const STAR_P = [0.2, 1.4, 2.7, 4.1, 0.8, 2.2, 3.6, 5.0, 1.7, 3.9, 0.5, 4.7];

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _metaFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _sky as Number = 0x090D22;
    private var _skyInner as Number = 0x131B3E;
    private var _brass as Number = 0xE0C180;
    private var _orbit as Number = 0x333D6B;
    private var _moonLit as Number = 0xF5EDD8;
    private var _moonCrater as Number = 0xD8CCB2;
    private var _moonDark as Number = 0x141A36;
    private var _ink as Number = 0xF7F1E4;
    private var _muted as Number = 0x909AC0;
    private var _aodWhite as Number = 0;
    private var _aodAcc as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 1;
    private var _showStars as Boolean = true;
    private var _field1 as Number = 6;
    private var _field2 as Number = 3;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "10:09";
    private var _dateStr as String = "22 NOV";
    private var _doyStr as String = "DAY 326";
    private var _moonPhase as Float = 0.38;
    private var _moonMeta as String = "WAX GIBB · 82%";
    private var _f1Val as String = "--";
    private var _f1Lbl as String = "BODY";
    private var _f2Val as String = "--";
    private var _f2Lbl as String = "BPM";

    function initialize() {
        WatchFace.initialize();
        var now = System.getTimer();
        _animAnchorMs = now;
        _secAnchorMs = now;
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
        _lastSec = -1;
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
        _sky = pal[0];
        _skyInner = pal[1];
        _brass = pal[2];
        _orbit = pal[3];
        _moonLit = pal[4];
        _moonCrater = pal[5];
        _moonDark = pal[6];
        _ink = pal[7];
        _muted = pal[8];
        _aodWhite = Cfg.dim(0xF7F1E4, 0.44);
        _aodAcc = Cfg.dim(pal[9], 0.42);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 1);
        _showStars = Cfg.flag("ShowStars", true);
        _field1 = Cfg.num("Field1", 6);
        _field2 = Cfg.num("Field2", 3);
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
        _timeFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoMedium"], :size => (74.0 * w / 454.0).toNumber() });
        _valFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (22.0 * w / 454.0).toNumber() });
        _metaFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoCondensedRegular"], :size => (13.0 * w / 454.0).toNumber() });
        _lblFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoCondensedRegular"], :size => (11.0 * w / 454.0).toNumber() });
        _aodFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoMedium"], :size => (70.0 * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function updateCaches(ct as System.ClockTime) as Void {
        var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
        var key = ct.hour * 60 + ct.min;
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            _timeStr = Metrics.fmtClock(ct.hour, ct.min, is24);
            if (_showDate) {
                _dateStr = Metrics.dateLabel(_dateFormat);
            }
            _doyStr = "DAY " + Metrics.dayOfYear().toString();
            var mp = Metrics.moonPhase();
            _moonPhase = mp[0] as Float;
            var illum = mp[1] as Number;
            var mName = mp[2] as String;
            _moonMeta = mName + "  ·  " + illum.toString() + "%";
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            if (_field1 > 0) {
                var d1 = Metrics.field(_field1);
                _f1Val = d1[0]; _f1Lbl = d1[1];
            } else { _f1Val = ""; _f1Lbl = ""; }
            if (_field2 > 0) {
                var d2 = Metrics.field(_field2);
                _f2Val = d2[0]; _f2Lbl = d2[1];
            } else { _f2Val = ""; _f2Lbl = ""; }
        }
    }

    // Accurate scanline-clipped lunar phase disc with soft craters inside lit region
    private function drawMoonDisc(dc as Dc, mx as Number, my as Number, r as Number, phase as Float,
                                  litCol as Number, craterCol as Number, darkCol as Number) as Void {
        dc.setColor(darkCol, CLEAR);
        dc.fillCircle(mx, my, r);

        var k = Math.cos(phase * TWO_PI).toFloat(); // +1 new, 0 quarter, -1 full
        var waxing = (phase < 0.5);
        dc.setPenWidth(1);
        dc.setColor(litCol, CLEAR);
        var rf = r.toFloat();
        for (var dy = -r + 1; dy < r; dy++) {
            var y2 = (dy * dy).toFloat();
            var halfW = Math.sqrt(rf * rf - y2).toFloat();
            var termX = halfW * k;
            var x0 = waxing ? termX : -halfW;
            var x1 = waxing ? halfW : -termX;
            if (x1 > x0 + 0.5) {
                dc.drawLine(mx + x0.toNumber(), my + dy, mx + x1.toNumber(), my + dy);
            }
        }

        // Subtle artistic mare shading (only painted where inside lit hemisphere)
        var cx1 = 0.24 * rf; var cy1 = -0.22 * rf;
        var cx2 = 0.36 * rf; var cy2 = 0.18 * rf;
        var cx3 = -0.20 * rf; var cy3 = 0.08 * rf;
        dc.setColor(Cfg.lerp(litCol, craterCol, 0.55), CLEAR);
        if ((waxing && cx1 > k * rf * 0.85) || (!waxing && cx1 < -k * rf * 0.85)) {
            dc.fillCircle(mx + cx1.toNumber(), my + cy1.toNumber(), (r * 0.24).toNumber());
        }
        if ((waxing && cx2 > k * rf * 0.85) || (!waxing && cx2 < -k * rf * 0.85)) {
            dc.fillCircle(mx + cx2.toNumber(), my + cy2.toNumber(), (r * 0.14).toNumber());
        }
        if ((waxing && cx3 > k * rf * 0.85) || (!waxing && cx3 < -k * rf * 0.85)) {
            dc.fillCircle(mx + cx3.toNumber(), my + cy3.toNumber(), (r * 0.16).toNumber());
        }

        // Fine brass celestial bezel around moon disc
        dc.setPenWidth(1);
        dc.setColor(_brass, CLEAR);
        dc.drawCircle(mx, my, r);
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
        updateCaches(ct);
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
        var breath = 0.5 + 0.5 * Math.sin(tSec * 1.3).toFloat();

        dc.setColor(_ink, _sky);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Deep celestial observatory dome glow behind upper hemisphere
        var moonY = (122 * s).toNumber();
        dc.setColor(_skyInner, CLEAR);
        dc.fillCircle(cx, moonY, (162 * s).toNumber());
        dc.setColor(Cfg.lerp(_skyInner, _brass, 0.08 + 0.06 * breath), CLEAR);
        dc.fillCircle(cx, moonY, (86 * s).toNumber());

        // Delicate constellation asterisms & twinkling 4-point diamond stars
        if (_showStars) {
            dc.setPenWidth(1);
            dc.setColor(_orbit, CLEAR);
            // Left asterism lines
            dc.drawLine((94 * s).toNumber(), (118 * s).toNumber(), (126 * s).toNumber(), (92 * s).toNumber());
            dc.drawLine((126 * s).toNumber(), (92 * s).toNumber(), (152 * s).toNumber(), (124 * s).toNumber());
            dc.drawLine((94 * s).toNumber(), (118 * s).toNumber(), (82 * s).toNumber(), (158 * s).toNumber());
            // Right asterism lines
            dc.drawLine((304 * s).toNumber(), (98 * s).toNumber(), (336 * s).toNumber(), (122 * s).toNumber());
            dc.drawLine((336 * s).toNumber(), (122 * s).toNumber(), (364 * s).toNumber(), (96 * s).toNumber());
            dc.drawLine((336 * s).toNumber(), (122 * s).toNumber(), (344 * s).toNumber(), (156 * s).toNumber());

            for (var i = 0; i < STAR_X.size(); i++) {
                var tw = 0.5 + 0.5 * Math.sin(tSec * 1.9 + (STAR_P[i] as Float)).toFloat();
                var sx = ((STAR_X[i] as Number) * s).toNumber();
                var sy = ((STAR_Y[i] as Number) * s).toNumber();
                dc.setColor(Cfg.lerp(_sky, _brass, 0.25 + 0.70 * tw), CLEAR);
                var arm = (tw > 0.65) ? (4 * s).toNumber() : (2 * s).toNumber();
                dc.drawLine(sx - arm, sy, sx + arm, sy);
                dc.drawLine(sx, sy - arm, sx, sy + arm);
            }
        }

        // Inclined Elliptical Celestial Orbit Ring around the Moon (tilted -16 deg)
        var rx = 128.0 * s;
        var ry = 34.0 * s;
        var tilt = -0.28; // ~ -16 deg
        var ctilt = Math.cos(tilt).toFloat();
        var stilt = Math.sin(tilt).toFloat();

        // Back half of inclined orbit (behind moon)
        dc.setPenWidth(1);
        dc.setColor(_orbit, CLEAR);
        var prevX = 0; var prevY = 0;
        for (var o = 0; o <= 32; o++) {
            var oa = (o.toFloat() / 32.0) * TWO_PI;
            var lx = rx * Math.cos(oa).toFloat();
            var ly = ry * Math.sin(oa).toFloat();
            var ox = cx + (lx * ctilt - ly * stilt).toNumber();
            var oy = moonY + (lx * stilt + ly * ctilt).toNumber();
            if (o > 0 && o <= 16) {
                dc.drawLine(prevX, prevY, ox, oy);
            }
            prevX = ox; prevY = oy;
        }

        // Dominant calculated cratered Moon centerpiece
        drawMoonDisc(dc, cx, moonY, (52 * s).toNumber(), _moonPhase, _moonLit, _moonCrater, _moonDark);

        // Front half of inclined brass orbit (sweeping gracefully across moon foreground!)
        dc.setColor(Cfg.lerp(_orbit, _brass, 0.55), CLEAR);
        for (var o2 = 16; o2 <= 32; o2++) {
            var oa2 = (o2.toFloat() / 32.0) * TWO_PI;
            var lx2 = rx * Math.cos(oa2).toFloat();
            var ly2 = ry * Math.sin(oa2).toFloat();
            var ox2 = cx + (lx2 * ctilt - ly2 * stilt).toNumber();
            var oy2 = moonY + (lx2 * stilt + ly2 * ctilt).toNumber();
            if (o2 > 16) {
                dc.drawLine(prevX, prevY, ox2, oy2);
            }
            prevX = ox2; prevY = oy2;
        }

        // Live orbiting celestial seconds planetoid along the inclined ellipse!
        var pAng = (smoothSec / 60.0) * TWO_PI;
        var plx = rx * Math.cos(pAng).toFloat();
        var ply = ry * Math.sin(pAng).toFloat();
        var px = cx + (plx * ctilt - ply * stilt).toNumber();
        var py = moonY + (plx * stilt + ply * ctilt).toNumber();
        dc.setColor(Cfg.lerp(_sky, _brass, 0.35), CLEAR);
        dc.fillCircle(px, py, (8 * s).toNumber());
        dc.setColor(_brass, CLEAR);
        dc.fillCircle(px, py, (4 * s).toNumber());
        dc.setColor(_ink, CLEAR);
        dc.fillCircle(px, py, (2 * s).toNumber());

        // Engraved observatory brass rule + Moon Phase Metadata
        var metaY = (198 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_sky, _brass, 0.45), CLEAR);
        dc.drawLine((68 * s).toNumber(), metaY, (124 * s).toNumber(), metaY);
        dc.drawLine((330 * s).toNumber(), metaY, (386 * s).toNumber(), metaY);
        dc.setColor(_brass, CLEAR);
        dc.drawText(cx, metaY, pick(_metaFont, Graphics.FONT_XTINY), _moonMeta, JUST);

        // Airy luxury wide RobotoRegular time flanked by tiny brass diamonds
        var timeY = (256 * s).toNumber();
        dc.setColor(_ink, CLEAR);
        dc.drawText(cx, timeY, pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);

        // Date & Day-of-Year plaque
        var subStr = _showDate ? (_dateStr + "  ·  " + _doyStr) : _doyStr;
        dc.setColor(_muted, CLEAR);
        dc.drawText(cx, (308 * s).toNumber(), pick(_metaFont, Graphics.FONT_XTINY), subStr, JUST);

        // Quiet lower observatory telemetry flanked by vertical brass divider
        dc.setPenWidth(1);
        dc.setColor(_orbit, CLEAR);
        dc.drawLine(cx, (342 * s).toNumber(), cx, (386 * s).toNumber());

        if (_field1 > 0) {
            dc.setColor(_ink, CLEAR);
            dc.drawText((156 * s).toNumber(), (354 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _f1Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText((156 * s).toNumber(), (378 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f1Lbl, JUST);
        }
        if (_field2 > 0) {
            dc.setColor(_ink, CLEAR);
            dc.drawText((298 * s).toNumber(), (354 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _f2Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText((298 * s).toNumber(), (378 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f2Lbl, JUST);
        }
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateCaches(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_aodContent == 0) {
            drawMoonDisc(dc, cx + dx, cy - (74 * s).toNumber() + dy, (26 * s).toNumber(), _moonPhase, _aodAcc, _aodAcc, 0x0A0A0A);
            dc.setColor(_aodWhite, CLEAR);
            dc.drawText(cx + dx, cy + (18 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        } else {
            dc.setColor(_aodWhite, CLEAR);
            dc.drawText(cx + dx, cy + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        }
    }
}
