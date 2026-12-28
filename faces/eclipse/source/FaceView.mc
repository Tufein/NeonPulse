import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Eclipse: Swiss editorial 50/50 high-contrast duotone split face with zero glow and zero rings.
// Huge inverted stacked hours/minutes across the light-dark horizon, plus a sharp kinetic gliding
// eclipse slider tracking seconds across the equator.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps crisp kinetic glide
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const LEFT_VC = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RIGHT_VC = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Fonts
    private var _fontW as Number = -1;
    private var _bigFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _topBg as Number = 0xF3F2EE;
    private var _botBg as Number = 0x0B0B0D;
    private var _inkTop as Number = 0x0B0B0D;
    private var _inkBot as Number = 0xF3F2EE;
    private var _acc as Number = 0xE03A2E;
    private var _mutedTop as Number = 0x696862;
    private var _mutedBot as Number = 0x8A8A90;
    private var _aodWhite as Number = 0;
    private var _aodAcc as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showEclipseBar as Boolean = true;
    private var _bottomField as Number = 1;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _hrStr as String = "10";
    private var _minStr as String = "09";
    private var _ampmStr as String = "";
    private var _dateStr as String = "SUN 22 NOV";
    private var _secStr as String = "00";
    private var _botVal as String = "86%";
    private var _botLbl as String = "BAT";

    function initialize() {
        WatchFace.initialize();
        _secAnchorMs = System.getTimer();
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
        _secAnchorMs = System.getTimer();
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
        _topBg = pal[0];
        _botBg = pal[1];
        _inkTop = pal[2];
        _inkBot = pal[3];
        _acc = pal[4];
        _mutedTop = pal[5];
        _mutedBot = pal[6];
        _aodWhite = Cfg.dim(0xF3F2EE, 0.48);
        _aodAcc = Cfg.dim(_acc, 0.45);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showEclipseBar = Cfg.flag("ShowEclipseBar", true);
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
        _bigFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular", "RobotoCondensedBold"], :size => (124.0 * w / 454.0).toNumber() });
        _dateFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (16.0 * w / 454.0).toNumber() });
        _secFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold"], :size => (20.0 * w / 454.0).toNumber() });
        _valFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (20.0 * w / 454.0).toNumber() });
        _lblFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoCondensedRegular"], :size => (13.0 * w / 454.0).toNumber() });
        _aodFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoMedium"], :size => (108.0 * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function updateTime(ct as System.ClockTime) as Void {
        var key = ct.hour * 60 + ct.min;
        if (key == _lastTimeKey) { return; }
        _lastTimeKey = key;
        var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
        var h = ct.hour;
        if (!is24) {
            _ampmStr = (h >= 12) ? "PM" : "AM";
            h = h % 12;
            if (h == 0) { h = 12; }
            _hrStr = h.format("%02d");
        } else {
            _ampmStr = "";
            _hrStr = h.format("%02d");
        }
        _minStr = ct.min.format("%02d");
        if (_showDate) {
            _dateStr = Metrics.dateLabel(_dateFormat);
        }
    }

    private function refreshMetrics(ct as System.ClockTime) as Void {
        if (ct.sec == _lastMetricSec) { return; }
        _lastMetricSec = ct.sec;
        _secStr = ct.sec.format("%02d");
        if (_bottomField > 0) {
            var d = Metrics.field(_bottomField);
            _botVal = d[0];
            _botLbl = d[1];
        } else {
            _botVal = "";
            _botLbl = "";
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
        updateTime(ct);
        refreshMetrics(ct);
        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0 || subMs > 1200) { subMs = 0; }
        var smoothSec = ct.sec.toFloat() + Metrics.clamp(subMs.toFloat() / 1000.0);
        var secFrac = Metrics.clamp(smoothSec / 60.0);

        // 50/50 High-contrast Swiss duotone split
        dc.setColor(_inkTop, _topBg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        dc.setColor(_botBg, CLEAR);
        dc.fillRectangle(0, cy, w, w - cy);

        // Subtle Swiss registration crosshairs on left/right equator margin
        var railL = (42 * s).toNumber();
        var railR = (412 * s).toNumber();
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.drawLine(railL, cy, railL + ((railR - railL).toFloat() * secFrac).toNumber(), cy);

        // Top editorial metadata (centered neatly inside upper arc)
        if (_showDate) {
            dc.setColor(_mutedTop, CLEAR);
            dc.drawText(cx, (62 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // Massive inverted Swiss Hours (upper light/bold zone)
        dc.setColor(_inkTop, CLEAR);
        dc.drawText(cx, (144 * s).toNumber(), pick(_bigFont, Graphics.FONT_NUMBER_THAI_HOT), _hrStr, JUST);
        if (_ampmStr.length() > 0) {
            dc.setColor(_mutedTop, CLEAR);
            dc.drawText((352 * s).toNumber(), (116 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _ampmStr, LEFT_VC);
        }

        // Massive inverted Swiss Minutes (lower jet-black zone)
        dc.setColor(_inkBot, CLEAR);
        dc.drawText(cx, (308 * s).toNumber(), pick(_bigFont, Graphics.FONT_NUMBER_THAI_HOT), _minStr, JUST);

        // Crisp live seconds readout anchored cleanly on right side above/below equator
        dc.setColor(_acc, CLEAR);
        dc.drawText((396 * s).toNumber(), (204 * s).toNumber(), pick(_secFont, Graphics.FONT_SMALL), _secStr, RIGHT_VC);

        // Kinetic gliding eclipse aperture disc moving cleanly across the 50/50 split line
        if (_showEclipseBar) {
            var span = (railR - railL).toFloat();
            var orbX = railL + (span * secFrac).toNumber();
            var orbR = (13 * s).toNumber();
            // Outer Swiss dark/light disc
            dc.setColor(_inkTop, CLEAR);
            dc.fillCircle(orbX, cy, orbR);
            // Offset eclipsing crescent disc (creates a true shifting crescent across 0..60s)
            var shift = ((0.5 - secFrac) * 14.0 * s).toNumber();
            dc.setColor(_topBg, CLEAR);
            dc.fillCircle(orbX + shift, cy, (10 * s).toNumber());
            // Precision Swiss red/accent hairline rim
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(_acc, CLEAR);
            dc.drawCircle(orbX, cy, orbR);
        }

        // Minimal bottom Swiss metric readout (single clean line)
        if (_bottomField > 0) {
            dc.setColor(_mutedBot, CLEAR);
            dc.drawText(cx, (392 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _botLbl + "  " + _botVal, JUST);
        }
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateTime(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_aodContent == 0) {
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(_aodAcc, CLEAR);
            dc.drawLine(cx - (126 * s).toNumber() + dx, cy + dy, cx + (126 * s).toNumber() + dx, cy + dy);
        }
        dc.setColor(_aodWhite, CLEAR);
        dc.drawText(cx + dx, cy - (66 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _hrStr, JUST);
        dc.drawText(cx + dx, cy + (66 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _minStr, JUST);
    }
}
