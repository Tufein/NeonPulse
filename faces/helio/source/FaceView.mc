import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Helio: hybrid analog-digital face anchored by a warm upper daylight arc,
// real sunrise/sunset markers, glowing sun disc, sweeping tapered hands, and weather pill.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps
    private const CORONA_MS = 3800;
    private const TWO_PI = 6.283185307179586;
    private const PI = 3.141592653589793;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xFAF5EC;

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
    private var _digFont as VectorFont? = null;
    private var _tempFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Cached settings & colors
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x100D0A;
    private var _surface as Number = 0x1B1510;
    private var _muted as Number = 0x998C7C;
    private var _acc as Number = 0xF6B756;
    private var _acc2 as Number = 0xFFDE9A;
    private var _trackCol as Number = 0;
    private var _horizonCol as Number = 0;
    private var _tickCol as Number = 0;
    private var _whiteAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _field1 as Number = 2;
    private var _field2 as Number = 1;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings & daylight info
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _lastSunMin as Number = -1;
    private var _sunFrac as Float = 0.55;
    private var _riseStr as String = "06:00";
    private var _setStr as String = "20:00";
    private var _timeStr as String = "00:00";
    private var _dateStr as String = "";
    private var _tempStr as String = "--";
    private var _f1Val as String = "";
    private var _f1Lbl as String = "";
    private var _f2Val as String = "";
    private var _f2Lbl as String = "";

    // Reusable 4-vertex tapered hand polygon buffer
    private var _handPts as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        _handPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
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
        _lastSunMin = -1;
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
        _trackCol = Cfg.lerp(_bg, _acc, 0.16);
        _horizonCol = Cfg.lerp(_bg, _muted, 0.36);
        _tickCol = Cfg.lerp(_bg, WHITE, 0.28);
        _whiteAod = Cfg.dim(WHITE, 0.45);
        _accAod = Cfg.dim(_acc, 0.40);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showSeconds = Cfg.flag("ShowSeconds", true);
        _field1 = Cfg.num("Field1", 2);
        _field2 = Cfg.num("Field2", 1);
        _aodContent = Cfg.num("AodContent", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _cfgReady = true;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
        _lastSunMin = -1;
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _digFont = vfont(true, 30.0, w);
        _tempFont = vfont(true, 22.0, w);
        _valFont = vfont(true, 18.0, w);
        _lblFont = vfont(false, 11.0, w);
        _aodFont = vfont(true, 34.0, w);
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
            if (_showDate) {
                _dateStr = Metrics.dateLabel(_dateFormat);
            }
        }
        if (key != _lastSunMin) {
            _lastSunMin = key;
            var dl = Metrics.daylightInfo(is24);
            _sunFrac = dl[0] as Float;
            _riseStr = dl[1] as String;
            _setStr = dl[2] as String;
            _tempStr = Metrics.temperatureStr();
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

    private function drawTaperedHand(dc as Dc, cx as Number, cy as Number, angleRad as Float,
                                     len as Float, tail as Float, wBase as Float, wTip as Float,
                                     col as Number) as Void {
        var ca = Math.cos(angleRad).toFloat();
        var sa = Math.sin(angleRad).toFloat();
        var px = -sa;
        var py = ca;
        var p0 = _handPts[0];
        var p1 = _handPts[1];
        var p2 = _handPts[2];
        var p3 = _handPts[3];
        p0[0] = cx - ca * tail + px * wBase;
        p0[1] = cy - sa * tail + py * wBase;
        p1[0] = cx + ca * len + px * wTip;
        p1[1] = cy + sa * len + py * wTip;
        p2[0] = cx + ca * len - px * wTip;
        p2[1] = cy + sa * len - py * wTip;
        p3[0] = cx - ca * tail - px * wBase;
        p3[1] = cy - sa * tail - py * wBase;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_handPts as Array<Point2D>);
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
        var cp = (animMs % CORONA_MS).toFloat() / CORONA_MS.toFloat();
        var corona = (0.5 - 0.5 * Math.cos(cp * TWO_PI)).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Subtle outer minute ticks
        var rTickOut = (212 * s).toNumber();
        var rTickMaj = (199 * s).toNumber();
        var rTickMin = (205 * s).toNumber();
        for (var i = 0; i < 60; i += 5) {
            var a = (i / 60.0) * TWO_PI - PI * 0.5;
            var ca = Math.cos(a);
            var sa = Math.sin(a);
            var isMajor = (i % 15 == 0);
            dc.setPenWidth(isMajor ? (3 * s).toNumber() : (2 * s).toNumber());
            dc.setColor(isMajor ? _acc : _tickCol, CLEAR);
            var r0 = isMajor ? rTickMaj : rTickMin;
            dc.drawLine(cx + (r0 * ca).toNumber(), cy + (r0 * sa).toNumber(),
                        cx + (rTickOut * ca).toNumber(), cy + (rTickOut * sa).toNumber());
        }

        // Upper daylight solar arc (centered at (cx, cy + 4*s), r = 154*s, 175°..5°)
        var arcR = (154 * s).toNumber();
        var arcCy = cy + (4 * s).toNumber();
        var horizonY = arcCy - (12 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_horizonCol, CLEAR);
        dc.drawLine(cx - (168 * s).toNumber(), horizonY, cx + (168 * s).toNumber(), horizonY);

        dc.setPenWidth((6 * s).toNumber());
        dc.setColor(_trackCol, CLEAR);
        dc.drawArc(cx, arcCy, arcR, Graphics.ARC_CLOCKWISE, 175, 5);
        var span = 170.0 * _sunFrac;
        if (span >= 1.0) {
            var endDeg = 175.0 - span;
            dc.setPenWidth((14 * s).toNumber());
            dc.setColor(Cfg.lerp(_bg, _acc, 0.14 + 0.08 * corona), CLEAR);
            dc.drawArc(cx, arcCy, arcR, Graphics.ARC_CLOCKWISE, 175, endDeg.toNumber());
            dc.setPenWidth((6 * s).toNumber());
            dc.setColor(_acc, CLEAR);
            dc.drawArc(cx, arcCy, arcR, Graphics.ARC_CLOCKWISE, 175, endDeg.toNumber());
        }

        // Sun marker with breathing corona
        var sunAng = (175.0 - 170.0 * _sunFrac) * PI / 180.0;
        var sx = cx + (arcR * Math.cos(sunAng)).toNumber();
        var sy = arcCy - (arcR * Math.sin(sunAng)).toNumber();
        dc.setColor(Cfg.lerp(_bg, _acc, 0.22 + 0.12 * corona), CLEAR);
        dc.fillCircle(sx, sy, ((14.0 + 4.0 * corona) * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.fillCircle(sx, sy, (8 * s).toNumber());
        dc.setColor(_acc2, CLEAR);
        dc.fillCircle(sx, sy, (4 * s).toNumber());

        // Sunrise & sunset labels flanking horizon
        dc.setColor(_muted, CLEAR);
        dc.drawText(cx - (130 * s).toNumber(), horizonY + (18 * s).toNumber(),
                    pick(_lblFont, Graphics.FONT_XTINY), _riseStr, JUST);
        dc.drawText(cx + (130 * s).toNumber(), horizonY + (18 * s).toNumber(),
                    pick(_lblFont, Graphics.FONT_XTINY), _setStr, JUST);

        // Temperature hero badge inside upper dome
        var tw = (76 * s).toNumber();
        var th = (34 * s).toNumber();
        var ty = (128 * s).toNumber();
        dc.setColor(_surface, CLEAR);
        dc.fillRoundedRectangle(cx - tw / 2, ty - th / 2, tw, th, th / 2);
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, _acc, 0.35), CLEAR);
        dc.drawRoundedRectangle(cx - tw / 2, ty - th / 2, tw, th, th / 2);
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx, ty, pick(_tempFont, Graphics.FONT_SMALL), _tempStr, JUST);

        // Date tucked under temperature
        if (_showDate) {
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx, (166 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // Digital time pill + 2 bottom fields below center hub
        var digY = (302 * s).toNumber();
        var dw = (104 * s).toNumber();
        var dh = (40 * s).toNumber();
        dc.setColor(_surface, CLEAR);
        dc.fillRoundedRectangle(cx - dw / 2, digY - dh / 2, dw, dh, (12 * s).toNumber());
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, _acc, 0.28), CLEAR);
        dc.drawRoundedRectangle(cx - dw / 2, digY - dh / 2, dw, dh, (12 * s).toNumber());
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx, digY, pick(_digFont, Graphics.FONT_MEDIUM), _timeStr, JUST);

        // 2 bottom data readouts
        if (_field1 > 0) {
            dc.setColor(_acc, CLEAR);
            dc.drawText(cx - (66 * s).toNumber(), (354 * s).toNumber(), pick(_valFont, Graphics.FONT_XTINY), _f1Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx - (66 * s).toNumber(), (373 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f1Lbl, JUST);
        }
        if (_field2 > 0) {
            dc.setColor(WHITE, CLEAR);
            dc.drawText(cx + (66 * s).toNumber(), (354 * s).toNumber(), pick(_valFont, Graphics.FONT_XTINY), _f2Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx + (66 * s).toNumber(), (373 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f2Lbl, JUST);
        }

        // Analog hands (hour, minute, smooth sweeping seconds)
        var hrAng = (((ct.hour % 12) + ct.min / 60.0) / 12.0) * TWO_PI - PI * 0.5;
        var minAng = ((ct.min + smoothSec / 60.0) / 60.0) * TWO_PI - PI * 0.5;
        drawTaperedHand(dc, cx, cy, hrAng.toFloat(), 108.0 * s, 20.0 * s, 5.5 * s, 2.2 * s, WHITE);
        drawTaperedHand(dc, cx, cy, minAng.toFloat(), 158.0 * s, 24.0 * s, 4.2 * s, 1.8 * s, _acc2);

        if (_showSeconds) {
            var secAng = (smoothSec / 60.0) * TWO_PI - PI * 0.5;
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(_acc, CLEAR);
            dc.drawLine(cx - (26.0 * s * Math.cos(secAng)).toNumber(),
                        cy - (26.0 * s * Math.sin(secAng)).toNumber(),
                        cx + (182.0 * s * Math.cos(secAng)).toNumber(),
                        cy + (182.0 * s * Math.sin(secAng)).toNumber());
        }

        dc.setColor(_acc, CLEAR);
        dc.fillCircle(cx, cy, (7 * s).toNumber());
        dc.setColor(_bg, CLEAR);
        dc.fillCircle(cx, cy, (3 * s).toNumber());
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        refreshCaches(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        var ox = cx + dx;
        var oy = cy + dy;

        if (_aodContent == 0) {
            dc.setPenWidth((3 * s).toNumber());
            dc.setColor(_accAod, CLEAR);
            dc.drawArc(ox, oy + (4 * s).toNumber(), (154 * s).toNumber(), Graphics.ARC_CLOCKWISE, 175, 5);
            var hrAng = (((ct.hour % 12) + ct.min / 60.0) / 12.0) * TWO_PI - PI * 0.5;
            var minAng = (ct.min / 60.0) * TWO_PI - PI * 0.5;
            drawTaperedHand(dc, ox, oy, hrAng.toFloat(), 102.0 * s, 14.0 * s, 4.5 * s, 2.0 * s, _whiteAod);
            drawTaperedHand(dc, ox, oy, minAng.toFloat(), 148.0 * s, 16.0 * s, 3.4 * s, 1.5 * s, _accAod);
            var bw = (98 * s).toNumber();
            var bh = (40 * s).toNumber();
            var ty = oy + (74 * s).toNumber();
            dc.setColor(Graphics.COLOR_BLACK, CLEAR);
            dc.fillRoundedRectangle(ox - bw / 2, ty - bh / 2, bw, bh, (10 * s).toNumber());
            dc.setColor(_whiteAod, CLEAR);
            dc.drawText(ox, ty, pick(_aodFont, Graphics.FONT_MEDIUM), _timeStr, JUST);
        } else {
            dc.setColor(_whiteAod, CLEAR);
            dc.drawText(ox, oy, pick(_aodFont, Graphics.FONT_LARGE), _timeStr, JUST);
        }
    }
}
