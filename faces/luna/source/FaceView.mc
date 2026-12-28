import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Luna: evening astronomy watch face with a calculated real moon phase disc,
// orbital arc, gentle twinkling starfield, illumination %, day-of-year, and calm time.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 80; // 12.5 fps
    private const BREATH_MS = 4800;
    private const TWO_PI = 6.283185307179586;
    private const PI = 3.141592653589793;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xEFF2FF;

    // Precomputed static star positions in normalized 454x454 coordinates
    private const STAR_X = [110, 146, 312, 348, 92, 362, 168, 290, 128, 330, 82, 372];
    private const STAR_Y = [108, 72, 76, 114, 178, 172, 146, 142, 238, 240, 292, 286];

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
    private var _dateFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Cached settings & colors
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x090913;
    private var _surface as Number = 0x121226;
    private var _muted as Number = 0x8588A8;
    private var _acc as Number = 0xD8E2FF;
    private var _acc2 as Number = 0x94A3D8;
    private var _orbitCol as Number = 0;
    private var _whiteAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 1;
    private var _showStars as Boolean = true;
    private var _field1 as Number = 6;
    private var _field2 as Number = 3;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached astronomy & metrics
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _lastMoonMin as Number = -1;
    private var _moonPhase as Float = 0.35;
    private var _moonIllum as Number = 68;
    private var _moonName as String = "WAX GIBB";
    private var _doyStr as String = "DAY 326";
    private var _timeStr as String = "00:00";
    private var _dateStr as String = "";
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
        _lastMoonMin = -1;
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
        _bg = Cfg.BG_COLOR;
        _surface = Cfg.SURFACE_COLOR;
        _muted = Cfg.MUTED_COLOR;
        _acc = Cfg.accent();
        _acc2 = Cfg.accent2();
        _orbitCol = Cfg.lerp(_bg, _acc2, 0.30);
        _whiteAod = Cfg.dim(WHITE, 0.45);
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
        _lastMoonMin = -1;
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _timeFont = vfont(true, 92.0, w);
        _dateFont = vfont(false, 15.0, w);
        _valFont = vfont(true, 20.0, w);
        _lblFont = vfont(false, 11.0, w);
        _aodFont = vfont(true, 88.0, w);
    }

    private function vfont(bold as Boolean, size as Float, w as Number) as VectorFont? {
        var faces = bold ? ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"]
                         : ["RobotoCondensedRegular", "RobotoCondensedBold", "RobotoRegular"];
        return Graphics.getVectorFont({ :face => faces, :size => (size * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function refreshCaches(ct as System.ClockTime) as Void {
        var key = ct.hour * 60 + ct.min;
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
            _timeStr = Metrics.fmtClock(ct.hour, ct.min, is24);
            if (_showDate) { _dateStr = Metrics.dateLabel(_dateFormat); }
        }
        if (key != _lastMoonMin) {
            _lastMoonMin = key;
            var mp = Metrics.moonPhase();
            _moonPhase = mp[0] as Float;
            _moonIllum = mp[1] as Number;
            _moonName = mp[2] as String;
            _doyStr = "DAY " + Metrics.dayOfYear().toString();
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            if (_field1 > 0) {
                var d1 = Metrics.field(_field1);
                _f1Val = d1[0];
                _f1Lbl = d1[1];
            } else { _f1Val = ""; _f1Lbl = ""; }
            if (_field2 > 0) {
                var d2 = Metrics.field(_field2);
                _f2Val = d2[0];
                _f2Lbl = d2[1];
            } else { _f2Val = ""; _f2Lbl = ""; }
        }
    }

    // Accurate scanline-rendered moon phase disc (zero allocations, exact waxing/waning terminator)
    private function drawMoonDisc(dc as Dc, mx as Number, my as Number, r as Number, phase as Float) as Void {
        // Dark side base sphere
        dc.setColor(_surface, CLEAR);
        dc.fillCircle(mx, my, r);

        var cosP = Math.cos(phase * TWO_PI).toFloat();
        var waxing = (phase <= 0.5);
        dc.setColor(_acc, CLEAR);
        for (var dy = -r; dy <= r; dy++) {
            var frac = dy.toFloat() / r.toFloat();
            var halfW = Math.sqrt(1.0 - frac * frac).toFloat() * r;
            var termX = cosP * halfW;
            var x0 = waxing ? termX : -halfW;
            var x1 = waxing ? halfW : -termX;
            if (x1 > x0) {
                dc.drawLine(mx + x0.toNumber(), my + dy, mx + x1.toNumber(), my + dy);
            }
        }
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, _acc, 0.45), CLEAR);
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
        refreshCaches(ct);
        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0 || subMs > 1200) { subMs = 0; }
        var smoothSec = ct.sec.toFloat() + Metrics.clamp(subMs.toFloat() / 1000.0);

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var breath = (0.5 - 0.5 * Math.cos(((animMs % BREATH_MS).toFloat() / BREATH_MS.toFloat()) * TWO_PI)).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Twinkling subtle starfield
        if (_showStars) {
            for (var i = 0; i < STAR_X.size(); i++) {
                var twinkle = (0.5 + 0.5 * Math.sin(animMs / 950.0 + i * 1.37)).toFloat();
                dc.setColor(Cfg.lerp(_bg, _acc, 0.25 + 0.55 * twinkle), CLEAR);
                dc.fillCircle(((STAR_X[i] as Number) * s).toNumber(), ((STAR_Y[i] as Number) * s).toNumber(),
                              (i % 3 == 0) ? (2 * s).toNumber() : 1);
            }
        }

        // Outer orbital arc & travelling seconds bead
        dc.setPenWidth(1);
        dc.setColor(_orbitCol, CLEAR);
        dc.drawCircle(cx, cy, (206 * s).toNumber());
        var sa = (smoothSec / 60.0) * TWO_PI - PI * 0.5;
        var sx = cx + ((206.0 * s) * Math.cos(sa)).toNumber();
        var sy = cy + ((206.0 * s) * Math.sin(sa)).toNumber();
        dc.setColor(Cfg.lerp(_bg, _acc, 0.35), CLEAR);
        dc.fillCircle(sx, sy, (7 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.fillCircle(sx, sy, (3 * s).toNumber());

        // Upper lunar halo + calculated moon phase disc
        var my = (114 * s).toNumber();
        var mr = (44 * s).toNumber();
        dc.setColor(Cfg.lerp(_bg, _acc, 0.08 + 0.06 * breath), CLEAR);
        dc.fillCircle(cx, my, mr + ((20.0 + 6.0 * breath) * s).toNumber());
        dc.setColor(Cfg.lerp(_bg, _acc, 0.14 + 0.06 * breath), CLEAR);
        dc.fillCircle(cx, my, mr + (10 * s).toNumber());
        drawMoonDisc(dc, cx, my, mr, _moonPhase);

        // Phase name & illumination %
        dc.setColor(_acc2, CLEAR);
        dc.drawText(cx, (182 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY),
                    _moonName + "  " + _moonIllum.toString() + "%", JUST);

        // Calm condensed time
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx, (242 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);

        // Date + Day of Year line
        var meta = _showDate ? (_dateStr + "  •  " + _doyStr) : _doyStr;
        dc.setColor(_muted, CLEAR);
        dc.drawText(cx, (302 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), meta, JUST);

        // Subtle divider
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, _muted, 0.28), CLEAR);
        dc.drawLine(cx - (104 * s).toNumber(), (326 * s).toNumber(), cx + (104 * s).toNumber(), (326 * s).toNumber());

        // 2 bottom evening stats
        if (_field1 > 0) {
            dc.setColor(_acc, CLEAR);
            dc.drawText(cx - (64 * s).toNumber(), (356 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _f1Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx - (64 * s).toNumber(), (378 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f1Lbl, JUST);
        }
        if (_field2 > 0) {
            dc.setColor(WHITE, CLEAR);
            dc.drawText(cx + (64 * s).toNumber(), (356 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _f2Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx + (64 * s).toNumber(), (378 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f2Lbl, JUST);
        }
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        refreshCaches(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_aodContent == 0) {
            drawMoonDisc(dc, cx + dx, cy - (66 * s).toNumber() + dy, (26 * s).toNumber(), _moonPhase);
        }
        dc.setColor(_whiteAod, CLEAR);
        dc.drawText(cx + dx, cy + (14 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
    }
}
