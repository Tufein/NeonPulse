import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Eclipse: ultra-high-contrast big-time digital face framed by a luminous crescent corona.
// Engineered for maximum outdoor/glance legibility and calm AMOLED minimalism.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 80; // 12.5 fps
    private const SHIMMER_MS = 5000;
    private const TWO_PI = 6.283185307179586;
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
    private var _botFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Cached settings & colors
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x090A0D;
    private var _muted as Number = 0x868E9B;
    private var _acc as Number = 0xF5F7FA;
    private var _acc2 as Number = 0x94A3B8;
    private var _glowMid as Number = 0;
    private var _whiteAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showGlow as Boolean = true;
    private var _bottomField as Number = 1;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "00:00";
    private var _ampmStr as String = "";
    private var _dateStr as String = "";
    private var _botVal as String = "100%";
    private var _botLbl as String = "BAT";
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
        _muted = Cfg.MUTED_COLOR;
        _acc = Cfg.accent();
        _acc2 = Cfg.accent2();
        _glowMid = Cfg.lerp(_bg, _acc, 0.34);
        _whiteAod = Cfg.dim(WHITE, 0.50);
        _accAod = Cfg.dim(_acc, 0.35);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showGlow = Cfg.flag("ShowGlow", true);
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
        _timeFont = vfont(true, 134.0, w);
        _dateFont = vfont(true, 22.0, w);
        _botFont = vfont(true, 24.0, w);
        _lblFont = vfont(false, 13.0, w);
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
                _ampmStr = (h >= 12) ? "PM" : "AM";
                h = h % 12;
                if (h == 0) { h = 12; }
                _timeStr = h.format("%d") + ":" + ct.min.format("%02d");
            } else {
                _ampmStr = "";
                _timeStr = h.format("%02d") + ":" + ct.min.format("%02d");
            }
            if (_showDate) { _dateStr = Metrics.dateLabel(_dateFormat); }
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            _lowBat = Metrics.lowBattery();
            if (_bottomField > 0) {
                var d = Metrics.field(_bottomField);
                _botVal = d[0];
                _botLbl = d[1];
            } else {
                _botVal = "";
                _botLbl = "";
            }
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
        if (subMs < 0 || subMs > 1000) { subMs = 0; }
        var pulse = 1.0 - (subMs.toFloat() / 1000.0);
        pulse = pulse * pulse;

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var sp = (animMs % SHIMMER_MS).toFloat() / SHIMMER_MS.toFloat();
        var breath = (0.5 - 0.5 * Math.cos(sp * TWO_PI)).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Crescent eclipse corona at upper rim (offset circle occluder creates authentic eclipse curve)
        var rCorona = (196 * s).toNumber();
        var yCorona = cy + (10 * s).toNumber();
        if (_showGlow) {
            dc.setColor(Cfg.lerp(_bg, _acc, 0.12 + 0.08 * breath), CLEAR);
            dc.fillCircle(cx, yCorona - (14 * s).toNumber(), rCorona);
            dc.setColor(_glowMid, CLEAR);
            dc.fillCircle(cx, yCorona - (10 * s).toNumber(), rCorona - (2 * s).toNumber());
        }
        dc.setColor(_acc, CLEAR);
        dc.fillCircle(cx, yCorona - (6 * s).toNumber(), rCorona - (5 * s).toNumber());
        // Inner dark occluder shifted down creates luminous crescent crown
        dc.setColor(_bg, CLEAR);
        dc.fillCircle(cx, yCorona + (8 * s).toNumber(), rCorona - (6 * s).toNumber());

        // Subtle crisp perimeter arc shimmer
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(Cfg.lerp(_bg, _acc2, 0.25 + 0.35 * breath), CLEAR);
        dc.drawArc(cx, cy, (206 * s).toNumber(), Graphics.ARC_CLOCKWISE, 150, 30);

        // Date high & super clear
        if (_showDate) {
            dc.setColor(WHITE, CLEAR);
            dc.drawText(cx, (116 * s).toNumber(), pick(_dateFont, Graphics.FONT_SMALL), _dateStr, JUST);
        }

        // Ultra-high-contrast big time
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx, (226 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        if (_ampmStr.length() > 0) {
            dc.setColor(_acc2, CLEAR);
            dc.drawText(cx, (296 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _ampmStr, JUST);
        }

        // Hairline divider with breathing center pulse dot
        var divY = (324 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, _muted, 0.35), CLEAR);
        dc.drawLine(cx - (110 * s).toNumber(), divY, cx + (110 * s).toNumber(), divY);
        var dotR = ((3.0 + 3.0 * pulse) * s).toNumber();
        dc.setColor(Cfg.lerp(_bg, _acc, 0.35 + 0.65 * pulse), CLEAR);
        dc.fillCircle(cx, divY, dotR);

        // Single bold bottom data metric
        if (_bottomField > 0) {
            var valCol = (_bottomField == 1 && _lowBat) ? 0xFF4D6A : _acc;
            dc.setColor(valCol, CLEAR);
            dc.drawText(cx, (362 * s).toNumber(), pick(_botFont, Graphics.FONT_SMALL), _botVal, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx, (388 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _botLbl, JUST);
        }
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        refreshCaches(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_aodContent == 0) {
            dc.setPenWidth((3 * s).toNumber());
            dc.setColor(_accAod, CLEAR);
            dc.drawArc(cx + dx, cy + dy, (194 * s).toNumber(), Graphics.ARC_CLOCKWISE, 145, 35);
        }
        dc.setColor(_whiteAod, CLEAR);
        dc.drawText(cx + dx, cy + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
    }
}
