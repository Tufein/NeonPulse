import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Ember: retro-neon synthwave watch face with a horizontal-sliced glowing horizon sun,
// scrolling perspective neon grid floor, optional CRT scanlines, and second pulse bar.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps retro neon scroll
    private const GRID_PERIOD_MS = 1800;
    private const BREATH_MS = 3200;
    private const TWO_PI = 6.283185307179586;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xFFF4FA;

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
    private var _bg as Number = 0x0D0814;
    private var _muted as Number = 0x9988B0;
    private var _acc as Number = 0xFF3CAC;
    private var _acc2 as Number = 0x00E5FF;
    private var _gridCol as Number = 0;
    private var _scanCol as Number = 0;
    private var _whiteAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showScanlines as Boolean = true;
    private var _field1 as Number = 2;
    private var _field2 as Number = 1;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "00:00";
    private var _dateStr as String = "";
    private var _f1Val as String = "";
    private var _f1Lbl as String = "";
    private var _f2Val as String = "";
    private var _f2Lbl as String = "";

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
        _gridCol = Cfg.lerp(_bg, _acc, 0.34);
        _scanCol = Cfg.lerp(_bg, 0x000000, 0.45);
        _whiteAod = Cfg.dim(WHITE, 0.46);
        _accAod = Cfg.dim(_acc, 0.40);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showScanlines = Cfg.flag("ShowScanlines", true);
        _field1 = Cfg.num("Field1", 2);
        _field2 = Cfg.num("Field2", 1);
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
        _dateFont = vfont(true, 15.0, w);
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
        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0 || subMs > 1000) { subMs = 0; }
        var secPulse = 1.0 - subMs.toFloat() / 1000.0;
        secPulse = secPulse * secPulse;

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var scroll = (animMs % GRID_PERIOD_MS).toFloat() / GRID_PERIOD_MS.toFloat();
        var breath = (0.5 - 0.5 * Math.cos(((animMs % BREATH_MS).toFloat() / BREATH_MS.toFloat()) * TWO_PI)).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Horizon baseline
        var horizonY = (274 * s).toNumber();
        var sunCy = (182 * s).toNumber();
        var sunR = (104 * s).toNumber();

        // Retro synthwave sun glow halo + gradient horizontal bands
        dc.setColor(Cfg.lerp(_bg, _acc, 0.14 + 0.08 * breath), CLEAR);
        dc.fillCircle(cx, sunCy, sunR + ((22.0 + 6.0 * breath) * s).toNumber());
        dc.setColor(Cfg.lerp(_bg, _acc, 0.28 + 0.06 * breath), CLEAR);
        dc.fillCircle(cx, sunCy, sunR + (8 * s).toNumber());

        for (var dy = -sunR; dy <= sunR; dy += 2) {
            var y = sunCy + dy;
            if (y >= horizonY) { continue; }
            // Synthwave horizontal cutouts on lower half of sun
            if (dy > 10 * s && ((dy / (12 * s)).toNumber() % 2 == 0)) { continue; }
            var frac = dy.toFloat() / sunR.toFloat();
            var halfW = Math.sqrt(1.0 - frac * frac).toFloat() * sunR;
            var colT = (frac + 1.0) * 0.5;
            dc.setColor(Cfg.lerp(_acc2, _acc, colT), CLEAR);
            dc.setPenWidth(2);
            dc.drawLine(cx - halfW.toNumber(), y, cx + halfW.toNumber(), y);
        }

        // Perspective neon floor grid below horizon
        dc.setPenWidth(1);
        var maxR = 212.0 * s;
        // Converging radial perspective lines clipped safely inside circle
        for (var k = -4; k <= 4; k++) {
            var xBot = cx + (k * 46.0 * s);
            var yBot = horizonY + (132.0 * s);
            var dxB = xBot - cx;
            var dyB = yBot - cy;
            var d = Math.sqrt(dxB * dxB + dyB * dyB);
            if (d > maxR) {
                var sc = maxR / d;
                xBot = cx + dxB * sc;
                yBot = cy + dyB * sc;
            }
            var xTop = cx + (k * 16.0 * s);
            dc.setColor(_gridCol, CLEAR);
            dc.drawLine(xTop.toNumber(), horizonY, xBot.toNumber(), yBot.toNumber());
        }

        // Scrolling horizontal grid bars accelerating toward bottom
        for (var row = 0; row < 6; row++) {
            var t = (row.toFloat() + scroll) / 6.0;
            var ry = horizonY + ((t * t) * 148.0 * s).toNumber();
            var dyC = ry - cy;
            var rem = maxR * maxR - dyC * dyC;
            if (rem <= 0) { continue; }
            var hw = Math.sqrt(rem).toNumber();
            dc.setColor(Cfg.lerp(_bg, _acc2, 0.25 + 0.55 * t), CLEAR);
            dc.drawLine(cx - hw, ry, cx + hw, ry);
        }

        // Glowing horizon pulse line
        dc.setPenWidth((3 * s).toNumber());
        dc.setColor(Cfg.lerp(_acc, WHITE, 0.45 * secPulse), CLEAR);
        var hRem = maxR * maxR - (horizonY - cy) * (horizonY - cy);
        var hHalf = (hRem > 0) ? Math.sqrt(hRem).toNumber() : (180 * s).toNumber();
        dc.drawLine(cx - hHalf, horizonY, cx + hHalf, horizonY);

        // Date above sun
        if (_showDate) {
            dc.setColor(_acc2, CLEAR);
            dc.drawText(cx, (52 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // Crisp neon time floating over horizon with dark shadow backing for instant legibility
        var tf = pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT);
        dc.setColor(_bg, CLEAR);
        dc.drawText(cx + (2 * s).toNumber(), (216 * s).toNumber(), tf, _timeStr, JUST);
        dc.setColor(Cfg.lerp(_bg, _acc, 0.45), CLEAR);
        dc.drawText(cx - (2 * s).toNumber(), (212 * s).toNumber(), tf, _timeStr, JUST);
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx, (214 * s).toNumber(), tf, _timeStr, JUST);

        // Sleek retro outer bezel ring
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(Cfg.lerp(_bg, _acc, 0.45 + 0.25 * secPulse), CLEAR);
        dc.drawCircle(cx, cy, (212 * s).toNumber());

        // Optional subtle CRT scanlines across dial
        if (_showScanlines) {
            dc.setPenWidth(1);
            dc.setColor(_scanCol, CLEAR);
            for (var sy = (24 * s).toNumber(); sy < w - (24 * s).toNumber(); sy += 8) {
                var dyy = sy - cy;
                var rr = maxR * maxR - dyy * dyy;
                if (rr > 0) {
                    var shw = Math.sqrt(rr).toNumber();
                    dc.drawLine(cx - shw, sy, cx + shw, sy);
                }
            }
        }

        // Lower telemetry readouts sitting cleanly on dark backing pills over grid
        var pyBot = (354 * s).toNumber();
        var pw = (96 * s).toNumber();
        var ph = (48 * s).toNumber();
        if (_field1 > 0) {
            var lx = cx - (62 * s).toNumber();
            dc.setColor(_bg, CLEAR);
            dc.fillRoundedRectangle(lx - pw / 2, pyBot - ph / 2, pw, ph, (10 * s).toNumber());
            dc.setPenWidth(1);
            dc.setColor(Cfg.lerp(_bg, _acc2, 0.55), CLEAR);
            dc.drawRoundedRectangle(lx - pw / 2, pyBot - ph / 2, pw, ph, (10 * s).toNumber());
            dc.setColor(_acc2, CLEAR);
            dc.drawText(lx, pyBot - (8 * s).toNumber(), pick(_valFont, Graphics.FONT_XTINY), _f1Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(lx, pyBot + (12 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f1Lbl, JUST);
        }
        if (_field2 > 0) {
            var rx = cx + (62 * s).toNumber();
            dc.setColor(_bg, CLEAR);
            dc.fillRoundedRectangle(rx - pw / 2, pyBot - ph / 2, pw, ph, (10 * s).toNumber());
            dc.setPenWidth(1);
            dc.setColor(Cfg.lerp(_bg, _acc, 0.55), CLEAR);
            dc.drawRoundedRectangle(rx - pw / 2, pyBot - ph / 2, pw, ph, (10 * s).toNumber());
            dc.setColor(_acc, CLEAR);
            dc.drawText(rx, pyBot - (8 * s).toNumber(), pick(_valFont, Graphics.FONT_XTINY), _f2Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(rx, pyBot + (12 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f2Lbl, JUST);
        }
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        refreshCaches(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_aodContent == 0) {
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(_accAod, CLEAR);
            dc.drawLine(cx - (120 * s).toNumber() + dx, cy + (48 * s).toNumber() + dy,
                        cx + (120 * s).toNumber() + dx, cy + (48 * s).toNumber() + dy);
        }
        dc.setColor(_whiteAod, CLEAR);
        dc.drawText(cx + dx, cy - (6 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
    }
}
