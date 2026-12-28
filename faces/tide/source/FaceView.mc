import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Tide: outdoor/weather wave watch face with a smooth layered temperature or elevation curve,
// subtle live ripple shimmer, glowing crest marker, sunrise/sunset times, and 2 clean stats.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps smooth wave flow
    private const WAVE_PERIOD_MS = 4500;
    private const TWO_PI = 6.283185307179586;
    private const CURVE_N = 18;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xF2F8FC;

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;

    // Pre-allocated curve buffers (zero per-frame allocations)
    private var _curve as Array<Float>;

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _tempFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Cached settings & colors
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x070E14;
    private var _surface as Number = 0x0E1A24;
    private var _muted as Number = 0x7A93A5;
    private var _acc as Number = 0x2DD4BF;
    private var _acc2 as Number = 0x0EA5E9;
    private var _waveGlow as Number = 0;
    private var _waveBack as Number = 0;
    private var _baseLine as Number = 0;
    private var _whiteAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _curveSource as Number = 0;
    private var _field1 as Number = 2;
    private var _field2 as Number = 1;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings & trend data
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _lastCurveMin as Number = -1;
    private var _curveLive as Boolean = false;
    private var _timeStr as String = "00:00";
    private var _dateStr as String = "";
    private var _tempStr as String = "--";
    private var _riseStr as String = "06:00";
    private var _setStr as String = "20:00";
    private var _srcLbl as String = "TEMP";
    private var _f1Val as String = "";
    private var _f1Lbl as String = "";
    private var _f2Val as String = "";
    private var _f2Lbl as String = "";

    function initialize() {
        WatchFace.initialize();
        _curve = new Array<Float>[CURVE_N];
        for (var i = 0; i < CURVE_N; i++) { _curve[i] = 0.5; }
        _animAnchorMs = System.getTimer();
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
        _lastCurveMin = -1;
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
        _acc = Cfg.accent();
        _acc2 = Cfg.accent2();
        _waveGlow = Cfg.lerp(_bg, _acc, 0.24);
        _waveBack = Cfg.lerp(_bg, _acc2, 0.36);
        _baseLine = Cfg.lerp(_bg, _muted, 0.28);
        _whiteAod = Cfg.dim(WHITE, 0.48);
        _accAod = Cfg.dim(_acc, 0.40);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _curveSource = Cfg.num("CurveSource", 0);
        _field1 = Cfg.num("Field1", 2);
        _field2 = Cfg.num("Field2", 1);
        _aodContent = Cfg.num("AodContent", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _srcLbl = (_curveSource == 1) ? "ELEVATION" : "TEMP TREND";
        _cfgReady = true;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
        _lastCurveMin = -1;
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _timeFont = vfont(true, 88.0, w);
        _tempFont = vfont(true, 24.0, w);
        _dateFont = vfont(false, 15.0, w);
        _valFont = vfont(true, 20.0, w);
        _lblFont = vfont(false, 11.0, w);
        _aodFont = vfont(true, 90.0, w);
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
        var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
        var key = ct.hour * 60 + ct.min;
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            _timeStr = Metrics.fmtClock(ct.hour, ct.min, is24);
            if (_showDate) { _dateStr = Metrics.dateLabel(_dateFormat); }
        }
        if (key != _lastCurveMin) {
            _lastCurveMin = key;
            _curveLive = Metrics.fillCurve(_curve, _curveSource);
            _tempStr = Metrics.temperatureStr();
            var dl = Metrics.daylightInfo(is24);
            _riseStr = dl[1] as String;
            _setStr = dl[2] as String;
            if (_curveSource == 1) {
                _srcLbl = _curveLive ? "ELEVATION" : "ELEV (EST)";
            } else {
                _srcLbl = _curveLive ? "TEMP TREND" : "DAY WAVE";
            }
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
        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var phase = ((animMs % WAVE_PERIOD_MS).toFloat() / WAVE_PERIOD_MS.toFloat()) * TWO_PI;

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Subtle outer coastal ring
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(Cfg.lerp(_bg, _acc, 0.22), CLEAR);
        dc.drawCircle(cx, cy, (212 * s).toNumber());

        // Top date + temperature pill
        if (_showDate) {
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx, (62 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }
        var pw = (86 * s).toNumber();
        var ph = (34 * s).toNumber();
        var py = (94 * s).toNumber();
        dc.setColor(_surface, CLEAR);
        dc.fillRoundedRectangle(cx - pw / 2, py - ph / 2, pw, ph, ph / 2);
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, _acc, 0.40), CLEAR);
        dc.drawRoundedRectangle(cx - pw / 2, py - ph / 2, pw, ph, ph / 2);
        dc.setColor(_acc, CLEAR);
        dc.drawText(cx, py, pick(_tempFont, Graphics.FONT_SMALL), _tempStr, JUST);

        // Crisp upper digital time
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx, (162 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);

        // Wide mid-dial layered wave / forecast curve
        var xLeft = cx - (166 * s).toNumber();
        var spanW = (332 * s).toNumber();
        var yMid = (264 * s).toNumber();
        var amp = 34.0 * s;

        // Baseline horizon dots
        dc.setPenWidth(1);
        dc.setColor(_baseLine, CLEAR);
        dc.drawLine(xLeft, yMid + (18 * s).toNumber(), xLeft + spanW, yMid + (18 * s).toNumber());

        // Back secondary wave (gentle offset harmonic)
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(_waveBack, CLEAR);
        var prevX = xLeft;
        var prevY = yMid + (14 * s).toNumber() - (Math.sin(phase) * 14.0 * s).toNumber();
        for (var i = 1; i < CURVE_N; i++) {
            var frac = i.toFloat() / (CURVE_N - 1).toFloat();
            var nx = xLeft + (spanW * frac).toNumber();
            var ny = yMid + (14 * s).toNumber() - (Math.sin(frac * TWO_PI + phase) * 14.0 * s).toNumber();
            dc.drawLine(prevX, prevY, nx, ny);
            prevX = nx;
            prevY = ny;
        }

        // Primary curve glow + crisp stroke
        var base = yMid + (22 * s).toNumber();
        var markerIdx = ((ct.hour.toFloat() + ct.min.toFloat() / 60.0) / 24.0 * (CURVE_N - 1)).toNumber();
        if (markerIdx < 0) { markerIdx = 0; }
        if (markerIdx >= CURVE_N) { markerIdx = CURVE_N - 1; }
        var mx = xLeft;
        var my = yMid;

        for (var pass = 0; pass < 2; pass++) {
            dc.setPenWidth((pass == 0) ? (8 * s).toNumber() : (3 * s).toNumber());
            dc.setColor((pass == 0) ? _waveGlow : _acc, CLEAR);
            var px0 = xLeft;
            var sh0 = (Math.sin(phase) * 3.5 * s).toNumber();
            var py0 = base - (_curve[0] * amp * 1.4).toNumber() + sh0;
            if (pass == 1 && markerIdx == 0) { mx = px0; my = py0; }
            for (var i = 1; i < CURVE_N; i++) {
                var frac = i.toFloat() / (CURVE_N - 1).toFloat();
                var nx = xLeft + (spanW * frac).toNumber();
                var shimmer = (Math.sin(phase + frac * TWO_PI * 1.5) * 3.5 * s).toNumber();
                var ny = base - (_curve[i] * amp * 1.4).toNumber() + shimmer;
                dc.drawLine(px0, py0, nx, ny);
                if (pass == 1 && i == markerIdx) { mx = nx; my = ny; }
                px0 = nx;
                py0 = ny;
            }
        }

        // Glowing current-time crest dot
        dc.setColor(Cfg.lerp(_bg, _acc, 0.35), CLEAR);
        dc.fillCircle(mx, my, (10 * s).toNumber());
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(mx, my, (4 * s).toNumber());

        // Curve source tag + sunrise/sunset strip
        dc.setColor(_muted, CLEAR);
        dc.drawText(xLeft + (36 * s).toNumber(), (314 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "UP " + _riseStr, JUST);
        dc.drawText(cx, (314 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _srcLbl, JUST);
        dc.drawText(xLeft + spanW - (36 * s).toNumber(), (314 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "DN " + _setStr, JUST);

        // 2 bottom stats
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
        dc.setColor(_whiteAod, CLEAR);
        dc.drawText(cx + dx, cy - (12 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        if (_aodContent == 0) {
            dc.setColor(_accAod, CLEAR);
            dc.drawText(cx + dx, cy + (54 * s).toNumber() + dy, pick(_tempFont, Graphics.FONT_SMALL), _tempStr, JUST);
        }
    }
}
