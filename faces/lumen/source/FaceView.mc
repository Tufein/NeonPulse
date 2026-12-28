import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Lumen: maximum-legibility big stacked digital watch face designed for effortless
// outdoor and low-light reading, framed by a soft perimeter battery ring and clean pills.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 80; // 12.5 fps
    private const BREATH_MS = 3800;
    private const TWO_PI = 6.283185307179586;
    private const PI = 3.141592653589793;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xFFFFFF;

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
    private var _pillFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Cached settings & colors
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x0B0D10;
    private var _surface as Number = 0x151920;
    private var _acc as Number = 0xFFF1D6;
    private var _trackCol as Number = 0;
    private var _whiteAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showRing as Boolean = true;
    private var _topField as Number = 1;
    private var _bottomField as Number = 3;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached data
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _hhStr as String = "00";
    private var _mmStr as String = "00";
    private var _dateStr as String = "";
    private var _topTxt as String = "100%";
    private var _botTxt as String = "-- BPM";
    private var _batFrac as Float = 1.0;
    private var _batPct as Number = 100;
    private var _lowBat as Boolean = false;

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
        _bg = Cfg.BG_COLOR;
        _surface = Cfg.SURFACE_COLOR;
        _acc = Cfg.accent();
        _trackCol = Cfg.lerp(_bg, _acc, 0.14);
        _whiteAod = Cfg.dim(WHITE, 0.52);
        _accAod = Cfg.dim(_acc, 0.42);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showRing = Cfg.flag("ShowRing", true);
        _topField = Cfg.num("TopField", 1);
        _bottomField = Cfg.num("BottomField", 3);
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
        _timeFont = vfont(true, 134.0, w);
        _dateFont = vfont(true, 22.0, w);
        _pillFont = vfont(true, 20.0, w);
        _aodFont = vfont(true, 118.0, w);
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
            var h = ct.hour;
            if (!is24) {
                h = h % 12;
                if (h == 0) { h = 12; }
                _hhStr = h.format("%d");
            } else {
                _hhStr = h.format("%02d");
            }
            _mmStr = ct.min.format("%02d");
            if (_showDate) { _dateStr = Metrics.dateLabel(_dateFormat); }
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            _batPct = Metrics.batteryPct();
            _batFrac = Metrics.clamp(_batPct / 100.0);
            _lowBat = Metrics.lowBattery();
            if (_topField > 0) {
                var d1 = Metrics.field(_topField);
                _topTxt = d1[0] + " " + d1[1];
            } else { _topTxt = ""; }
            if (_bottomField > 0) {
                var d2 = Metrics.field(_bottomField);
                _botTxt = d2[0] + " " + d2[1];
            } else { _botTxt = ""; }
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
        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0 || subMs > 1200) { subMs = 0; }
        var smoothSec = ct.sec.toFloat() + Metrics.clamp(subMs.toFloat() / 1000.0);
        var breath = (0.5 - 0.5 * Math.cos(((nowMs - _animAnchorMs) % BREATH_MS).toFloat() / BREATH_MS.toFloat() * TWO_PI)).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Soft perimeter battery ring + travelling luminous seconds dot
        if (_showRing) {
            var rRing = (206 * s).toNumber();
            var batCol = _lowBat ? 0xFF4D6A : _acc;
            dc.setPenWidth((8 * s).toNumber());
            dc.setColor(_trackCol, CLEAR);
            dc.drawCircle(cx, cy, rRing);
            var span = 359.0 * _batFrac;
            if (span >= 1.0) {
                dc.setPenWidth((14 * s).toNumber());
                dc.setColor(Cfg.lerp(_bg, batCol, 0.12 + 0.06 * breath), CLEAR);
                dc.drawArc(cx, cy, rRing, Graphics.ARC_CLOCKWISE, 90, (90.0 - span).toNumber());
                dc.setPenWidth((8 * s).toNumber());
                dc.setColor(batCol, CLEAR);
                dc.drawArc(cx, cy, rRing, Graphics.ARC_CLOCKWISE, 90, (90.0 - span).toNumber());
            }
            var sa = (smoothSec / 60.0) * TWO_PI - PI * 0.5;
            var sx = cx + ((194 * s) * Math.cos(sa)).toNumber();
            var sy = cy + ((194 * s) * Math.sin(sa)).toNumber();
            dc.setColor(_acc, CLEAR);
            dc.fillCircle(sx, sy, (4 * s).toNumber());
        }

        // High-contrast top date + optional status pill
        if (_showDate) {
            dc.setColor(WHITE, CLEAR);
            dc.drawText(cx, (62 * s).toNumber(), pick(_dateFont, Graphics.FONT_SMALL), _dateStr, JUST);
        }
        if (_topField > 0) {
            dc.setColor(_acc, CLEAR);
            dc.drawText(cx, (92 * s).toNumber(), pick(_pillFont, Graphics.FONT_XTINY), _topTxt, JUST);
        }

        // Giant ultra-legible stacked hours & minutes
        var tf = pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT);
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx, (176 * s).toNumber(), tf, _hhStr, JUST);
        dc.setColor(_acc, CLEAR);
        dc.drawText(cx, (286 * s).toNumber(), tf, _mmStr, JUST);

        // Clean bottom rounded pill badge
        if (_bottomField > 0) {
            var pw = (146 * s).toNumber();
            var ph = (36 * s).toNumber();
            var py = (376 * s).toNumber();
            dc.setColor(_surface, CLEAR);
            dc.fillRoundedRectangle(cx - pw / 2, py - ph / 2, pw, ph, ph / 2);
            dc.setPenWidth(1);
            dc.setColor(Cfg.lerp(_bg, _acc, 0.38), CLEAR);
            dc.drawRoundedRectangle(cx - pw / 2, py - ph / 2, pw, ph, ph / 2);
            dc.setColor(WHITE, CLEAR);
            dc.drawText(cx, py, pick(_pillFont, Graphics.FONT_XTINY), _botTxt, JUST);
        }
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        refreshCaches(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        var af = pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT);
        dc.setColor(_whiteAod, CLEAR);
        dc.drawText(cx + dx, cy - (56 * s).toNumber() + dy, af, _hhStr, JUST);
        dc.setColor(_accAod, CLEAR);
        dc.drawText(cx + dx, cy + (48 * s).toNumber() + dy, af, _mmStr, JUST);
        if (_aodContent == 0) {
            dc.setColor(_whiteAod, CLEAR);
            dc.drawText(cx + dx, cy + (132 * s).toNumber() + dy, pick(_pillFont, Graphics.FONT_SMALL), _batPct + "%", JUST);
        }
    }
}
