import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Duo: world time / dual-timezone face featuring a 24h day/night outer ring with twin
// LOCAL and AWAY hour markers, bold primary time, secondary timezone pill, and bottom stat.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 80; // 12.5 fps
    private const BREATH_MS = 3400;
    private const TWO_PI = 6.283185307179586;
    private const PI = 3.141592653589793;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xF5F8FD;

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
    private var _dualFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Cached settings & colors
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x080C16;
    private var _surface as Number = 0x101728;
    private var _muted as Number = 0x8191A8;
    private var _acc as Number = 0x38BDF8;
    private var _acc2 as Number = 0x818CF8;
    private var _nightArc as Number = 0;
    private var _dayArc as Number = 0;
    private var _whiteAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _tzOffset as Number = 12;
    private var _tzLabel as Number = 0;
    private var _bottomField as Number = 1;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached data
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "00:00";
    private var _ampmStr as String = "";
    private var _dateStr as String = "";
    private var _dualStr as String = "00:00";
    private var _dualName as String = "UTC";
    private var _dualGmt as String = "UTC+0";
    private var _dualFrac as Float = 0.0;
    private var _localFrac as Float = 0.0;
    private var _botVal as String = "100%";
    private var _botLbl as String = "BAT";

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
        _muted = Cfg.MUTED_COLOR;
        _acc = Cfg.accent();
        _acc2 = Cfg.accent2();
        _nightArc = Cfg.lerp(_bg, _muted, 0.22);
        _dayArc = Cfg.lerp(_bg, _acc, 0.34);
        _whiteAod = Cfg.dim(WHITE, 0.48);
        _accAod = Cfg.dim(_acc, 0.40);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _tzOffset = Cfg.num("TzOffset", 12);
        _tzLabel = Cfg.num("TzLabel", 0);
        _bottomField = Cfg.num("BottomField", 1);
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
        _timeFont = vfont(true, 96.0, w);
        _dualFont = vfont(true, 28.0, w);
        _dateFont = vfont(false, 16.0, w);
        _valFont = vfont(true, 18.0, w);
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
        var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            var h = ct.hour;
            if (!is24) {
                _ampmStr = (h >= 12) ? "PM" : "AM";
                h = h % 12;
                if (h == 0) { h = 12; }
                _timeStr = h.format("%d") + ":" + ct.min.format("%02d");
            } else {
                _ampmStr = "";
                _timeStr = h.format("%02d") + ":" + ct.min.format("%02d");
            }
            if (_showDate) { _dateStr = Metrics.dateLabel(_dateFormat); }
            _localFrac = (ct.hour.toFloat() + ct.min.toFloat() / 60.0) / 24.0;
            var dt = Metrics.dualTimeInfo(_tzOffset, _tzLabel, is24);
            _dualStr = dt[0] as String;
            _dualName = dt[1] as String;
            _dualGmt = dt[2] as String;
            _dualFrac = dt[3] as Float;
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            if (_bottomField > 0) {
                var d = Metrics.field(_bottomField);
                _botVal = d[0];
                _botLbl = d[1];
            } else { _botVal = ""; _botLbl = ""; }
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

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var breath = (0.5 - 0.5 * Math.cos(((animMs % BREATH_MS).toFloat() / BREATH_MS.toFloat()) * TWO_PI)).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Outer 24-hour day/night bezel ring (r = 198, top=12h noon, bottom=0h midnight)
        var r24 = (198 * s).toNumber();
        dc.setPenWidth((10 * s).toNumber());
        dc.setColor(_nightArc, CLEAR);
        dc.drawCircle(cx, cy, r24);
        // Daylight arc: 06:00 (left 180°) CW across 12:00 (top 90°) to 18:00 (right 0°)
        dc.setColor(_dayArc, CLEAR);
        dc.drawArc(cx, cy, r24, Graphics.ARC_CLOCKWISE, 180, 0);

        // 24 hourly tick marks
        for (var h = 0; h < 24; h++) {
            var a = (h / 24.0) * TWO_PI + PI * 0.5; // 0h=bottom(90°), 6h=left(180°), 12h=top(270°)
            var isKey = (h % 6 == 0);
            var r0 = isKey ? (182 * s) : (189 * s);
            dc.setPenWidth(isKey ? (2 * s).toNumber() : 1);
            dc.setColor(isKey ? WHITE : _muted, CLEAR);
            dc.drawLine(cx + (r0 * Math.cos(a)).toNumber(), cy + (r0 * Math.sin(a)).toNumber(),
                        cx + ((194 * s) * Math.cos(a)).toNumber(), cy + ((194 * s) * Math.sin(a)).toNumber());
        }

        // Orbiting seconds hairline & bead on inner ring (r = 176)
        var rSec = (176 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, _muted, 0.25), CLEAR);
        dc.drawCircle(cx, cy, rSec);
        var secAng = (smoothSec / 60.0) * TWO_PI - PI * 0.5;
        var sx = cx + (rSec * Math.cos(secAng)).toNumber();
        var sy = cy + (rSec * Math.sin(secAng)).toNumber();
        dc.setColor(Cfg.lerp(_bg, _acc, 0.35), CLEAR);
        dc.fillCircle(sx, sy, (8 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.fillCircle(sx, sy, (4 * s).toNumber());

        // Twin 24h markers on bezel: LOCAL (accent1) & AWAY (accent2)
        var locA = _localFrac * TWO_PI + PI * 0.5;
        var lx = cx + (r24 * Math.cos(locA)).toNumber();
        var ly = cy + (r24 * Math.sin(locA)).toNumber();
        dc.setColor(Cfg.lerp(_bg, _acc, 0.30 + 0.15 * breath), CLEAR);
        dc.fillCircle(lx, ly, ((11.0 + 3.0 * breath) * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.fillCircle(lx, ly, (7 * s).toNumber());

        var awayA = _dualFrac * TWO_PI + PI * 0.5;
        var ax = cx + (r24 * Math.cos(awayA)).toNumber();
        var ay = cy + (r24 * Math.sin(awayA)).toNumber();
        dc.setColor(Cfg.lerp(_bg, _acc2, 0.35), CLEAR);
        dc.fillCircle(ax, ay, (10 * s).toNumber());
        dc.setColor(_acc2, CLEAR);
        dc.fillCircle(ax, ay, (6 * s).toNumber());

        // Cardinal 24h indicators inside top/bottom
        dc.setColor(_muted, CLEAR);
        dc.drawText(cx, (62 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "12", JUST);
        dc.drawText(cx, (392 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "00", JUST);

        // Date header
        if (_showDate) {
            dc.setColor(Cfg.lerp(WHITE, _acc, 0.25), CLEAR);
            dc.drawText(cx, (118 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // Bold primary local time
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx, (186 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        if (_ampmStr.length() > 0) {
            dc.setColor(_acc, CLEAR);
            dc.drawText(cx, (236 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _ampmStr, JUST);
        }

        // Secondary timezone pill card
        var pw = (212 * s).toNumber();
        var ph = (52 * s).toNumber();
        var py = (282 * s).toNumber();
        dc.setColor(_surface, CLEAR);
        dc.fillRoundedRectangle(cx - pw / 2, py - ph / 2, pw, ph, ph / 2);
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, _acc2, 0.45), CLEAR);
        dc.drawRoundedRectangle(cx - pw / 2, py - ph / 2, pw, ph, ph / 2);

        dc.setColor(_acc2, CLEAR);
        dc.drawText(cx - (66 * s).toNumber(), py - (7 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _dualName, JUST);
        dc.setColor(_muted, CLEAR);
        dc.drawText(cx - (66 * s).toNumber(), py + (9 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _dualGmt, JUST);
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx + (34 * s).toNumber(), py, pick(_dualFont, Graphics.FONT_SMALL), _dualStr, JUST);

        // Bottom metric
        if (_bottomField > 0) {
            dc.setColor(_acc, CLEAR);
            dc.drawText(cx, (342 * s).toNumber(), pick(_valFont, Graphics.FONT_XTINY), _botVal, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx, (361 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _botLbl, JUST);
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
            dc.drawText(cx + dx, cy + (58 * s).toNumber() + dy, pick(_dualFont, Graphics.FONT_SMALL),
                        _dualName + " " + _dualStr, JUST);
        }
    }
}
