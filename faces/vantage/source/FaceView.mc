import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Vantage: field/aviator outdoor watch face with compass degree ring (N/E/S/W ticks),
// heading/radar sweep indicator, bold tactical time, battery bar pill, and 2 data compartments.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 80; // 12.5 fps
    private const SWEEP_MS = 6000;
    private const PULSE_MS = 2000;
    private const TWO_PI = 6.283185307179586;
    private const PI = 3.141592653589793;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xF3F7F6;

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _cardFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Cached settings & colors
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x0A0F0E;
    private var _surface as Number = 0x121B19;
    private var _muted as Number = 0x7F958F;
    private var _acc as Number = 0x46E5A0;
    private var _acc2 as Number = 0x9CF5CE;
    private var _tickCol as Number = 0;
    private var _borderCol as Number = 0;
    private var _whiteAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showCompass as Boolean = true;
    private var _field1 as Number = 12;
    private var _field2 as Number = 9;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings & telemetry
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "00:00";
    private var _dateStr as String = "";
    private var _batPct as Number = 100;
    private var _lowBat as Boolean = false;
    private var _heading as Float? = null;
    private var _hdgStr as String = "HDG --";
    private var _f1Val as String = "--";
    private var _f1Lbl as String = "ALT";
    private var _f2Val as String = "--";
    private var _f2Lbl as String = "TEMP";

    // Pre-allocated North beacon triangle buffer
    private var _triPts as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        _triPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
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
        _tickCol = Cfg.lerp(_bg, _muted, 0.45);
        _borderCol = Cfg.lerp(_bg, _acc, 0.30);
        _whiteAod = Cfg.dim(WHITE, 0.48);
        _accAod = Cfg.dim(_acc, 0.38);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showCompass = Cfg.flag("ShowCompass", true);
        _field1 = Cfg.num("Field1", 12);
        _field2 = Cfg.num("Field2", 9);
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
        _timeFont = vfont(true, 92.0, w);
        _dateFont = vfont(true, 16.0, w);
        _valFont = vfont(true, 24.0, w);
        _lblFont = vfont(false, 11.0, w);
        _cardFont = vfont(true, 15.0, w);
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
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            _batPct = Metrics.batteryPct();
            _lowBat = Metrics.lowBattery();
            _heading = Metrics.headingRad();
            if (_heading != null) {
                var deg = ((_heading as Float) * 180.0 / PI).toNumber() % 360;
                if (deg < 0) { deg += 360; }
                _hdgStr = "HDG " + deg.format("%03d") + "°";
            } else {
                _hdgStr = "HDG --";
            }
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
        var sweepAng = ((animMs % SWEEP_MS).toFloat() / SWEEP_MS.toFloat()) * TWO_PI - PI * 0.5;
        var pulse = (0.5 - 0.5 * Math.cos(((animMs % PULSE_MS).toFloat() / PULSE_MS.toFloat()) * TWO_PI)).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Compass rose degree ring (36 ticks every 10°, majors every 30°, cardinals N/E/S/W)
        if (_showCompass) {
            var rOut = 212.0 * s;
            for (var deg = 0; deg < 360; deg += 10) {
                var a = (deg / 360.0) * TWO_PI - PI * 0.5;
                var isCard = (deg % 90 == 0);
                var isMaj = (deg % 30 == 0);
                var rIn = isCard ? (194.0 * s) : (isMaj ? (199.0 * s) : (205.0 * s));
                dc.setPenWidth(isCard ? (3 * s).toNumber() : (isMaj ? (2 * s).toNumber() : 1));
                dc.setColor(isCard ? ((deg == 0) ? _acc : WHITE) : (isMaj ? WHITE : _tickCol), CLEAR);
                dc.drawLine(cx + (rIn * Math.cos(a)).toNumber(), cy + (rIn * Math.sin(a)).toNumber(),
                            cx + (rOut * Math.cos(a)).toNumber(), cy + (rOut * Math.sin(a)).toNumber());
            }
            // Subtle inner compass track
            dc.setPenWidth(1);
            dc.setColor(Cfg.lerp(_bg, _muted, 0.25), CLEAR);
            dc.drawCircle(cx, cy, (190 * s).toNumber());

            // Cardinal letters
            dc.setColor(Cfg.lerp(_acc, WHITE, 0.25 * pulse), CLEAR);
            dc.drawText(cx, (50 * s).toNumber(), pick(_cardFont, Graphics.FONT_XTINY), "N", JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx + (176 * s).toNumber(), cy, pick(_cardFont, Graphics.FONT_XTINY), "E", JUST);
            dc.drawText(cx, (404 * s).toNumber(), pick(_cardFont, Graphics.FONT_XTINY), "S", JUST);
            dc.drawText(cx - (176 * s).toNumber(), cy, pick(_cardFont, Graphics.FONT_XTINY), "W", JUST);

            // North triangle beacon at 12 o'clock
            var t0 = _triPts[0];
            var t1 = _triPts[1];
            var t2 = _triPts[2];
            t0[0] = cx;
            t0[1] = (28 * s);
            t1[0] = cx - (7 * s);
            t1[1] = (17 * s);
            t2[0] = cx + (7 * s);
            t2[1] = (17 * s);
            dc.setColor(_acc, CLEAR);
            dc.fillPolygon(_triPts as Array<Point2D>);

            // Heading pip (if GPS/compass heading active) or subtle animated radar sweep bead
            var pipAng = (_heading != null) ? ((_heading as Float) - PI * 0.5) : sweepAng;
            var px = cx + ((190.0 * s) * Math.cos(pipAng)).toNumber();
            var py = cy + ((190.0 * s) * Math.sin(pipAng)).toNumber();
            dc.setColor(Cfg.lerp(_bg, _acc, 0.35), CLEAR);
            dc.fillCircle(px, py, (9 * s).toNumber());
            dc.setColor(_acc2, CLEAR);
            dc.fillCircle(px, py, (4 * s).toNumber());
        }

        // Heading & Date top cluster
        dc.setColor(_acc, CLEAR);
        dc.drawText(cx, (92 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _hdgStr, JUST);
        if (_showDate) {
            dc.setColor(WHITE, CLEAR);
            dc.drawText(cx, (116 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // Central field time
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx, (186 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);

        // Battery slim bar pill between time and compartments
        var bw = (160 * s).toNumber();
        var bh = (6 * s).toNumber();
        var by = (242 * s).toNumber();
        var batCol = _lowBat ? 0xFF5C5C : _acc;
        dc.setColor(Cfg.lerp(_bg, batCol, 0.18), CLEAR);
        dc.fillRoundedRectangle(cx - bw / 2, by, bw, bh, 3);
        var fw = (bw * Metrics.clamp(_batPct / 100.0)).toNumber();
        if (fw > 3) {
            dc.setColor(batCol, CLEAR);
            dc.fillRoundedRectangle(cx - bw / 2, by, fw, bh, 3);
        }
        dc.setColor(_lowBat ? 0xFF5C5C : _muted, CLEAR);
        dc.drawText(cx, (262 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "BAT " + _batPct + "%", JUST);

        // 2 symmetric framed data compartments
        var cw = (122 * s).toNumber();
        var ch = (66 * s).toNumber();
        var gap = (12 * s).toNumber();
        var cyBox = (318 * s).toNumber();
        var lx = cx - cw - gap / 2;
        var rx = cx + gap / 2;
        var yBox = cyBox - ch / 2;

        if (_field1 > 0) {
            drawCompartment(dc, lx, yBox, cw, ch, s, _f1Val, _f1Lbl, _acc);
        }
        if (_field2 > 0) {
            drawCompartment(dc, rx, yBox, cw, ch, s, _f2Val, _f2Lbl, WHITE);
        }
    }

    private function drawCompartment(dc as Dc, x as Number, y as Number, w as Number, h as Number, s as Float,
                                     val as String, lbl as String, valCol as Number) as Void {
        dc.setColor(_surface, CLEAR);
        dc.fillRoundedRectangle(x, y, w, h, (10 * s).toNumber());
        dc.setPenWidth(1);
        dc.setColor(_borderCol, CLEAR);
        dc.drawRoundedRectangle(x, y, w, h, (10 * s).toNumber());
        dc.setColor(valCol, CLEAR);
        dc.drawText(x + w / 2, y + (24 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), val, JUST);
        dc.setColor(_muted, CLEAR);
        dc.drawText(x + w / 2, y + (48 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), lbl, JUST);
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        refreshCaches(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_aodContent == 0) {
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(_accAod, CLEAR);
            dc.drawCircle(cx + dx, cy + dy, (190 * s).toNumber());
            dc.setColor(_accAod, CLEAR);
            dc.drawText(cx + dx, cy + (66 * s).toNumber() + dy, pick(_dateFont, Graphics.FONT_XTINY), _batPct + "%", JUST);
        }
        dc.setColor(_whiteAod, CLEAR);
        dc.drawText(cx + dx, cy - (6 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
    }
}
