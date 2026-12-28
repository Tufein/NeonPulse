import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Helio: warm sunlit ceramic-dial horizon hybrid with sunlit sky hemisphere, rotating geometric sun orb
// tracking sunrise-to-sunset, matte lower stone deck, faceted Dauphine analog hands, and sweeping seconds.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps sweeping seconds + rotating sun rays
    private const TWO_PI = 6.283185307179586;
    private const PI = 3.141592653589793;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const LEFT_VC = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RIGHT_VC = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;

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
    private var _tempFont as VectorFont? = null;
    private var _digFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _sky as Number = 0xEFE5D1;
    private var _skyHalo as Number = 0xF7CFA0;
    private var _sun as Number = 0xD95929;
    private var _card as Number = 0xE2D4BA;
    private var _cardLine as Number = 0xC2B193;
    private var _ink as Number = 0x1E1813;
    private var _muted as Number = 0x6E5E4F;
    private var _handL as Number = 0x2C231D;
    private var _handD as Number = 0x15110E;
    private var _secCol as Number = 0xD94526;
    private var _aodWhite as Number = 0;
    private var _aodAcc as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _field1 as Number = 2;
    private var _field2 as Number = 1;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "10:09";
    private var _dateStr as String = "SUN 22 NOV";
    private var _tempStr as String = "--";
    private var _sunFrac as Float = 0.55;
    private var _riseStr as String = "06:00";
    private var _setStr as String = "20:00";
    private var _f1Val as String = "--";
    private var _f1Lbl as String = "STEPS";
    private var _f2Val as String = "--";
    private var _f2Lbl as String = "BAT";

    // Reusable 3-point facet triangles for 3D Dauphine hands
    private var _triA as Array<Array<Numeric>>;
    private var _triB as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        var now = System.getTimer();
        _animAnchorMs = now;
        _secAnchorMs = now;
        _triA = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _triB = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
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
        _skyHalo = pal[1];
        _sun = pal[2];
        _card = pal[3];
        _cardLine = pal[4];
        _ink = pal[5];
        _muted = pal[6];
        _handL = pal[7];
        _handD = pal[8];
        _secCol = pal[9];
        _aodWhite = Cfg.dim(0xF5EFE4, 0.46);
        _aodAcc = Cfg.dim(pal[10], 0.44);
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
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _tempFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (26.0 * w / 454.0).toNumber() });
        _digFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold"], :size => (28.0 * w / 454.0).toNumber() });
        _valFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold"], :size => (21.0 * w / 454.0).toNumber() });
        _lblFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoCondensedRegular"], :size => (12.0 * w / 454.0).toNumber() });
        _aodFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (48.0 * w / 454.0).toNumber() });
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
            var dl = Metrics.daylightInfo(is24);
            _sunFrac = dl[0] as Float;
            _riseStr = dl[1] as String;
            _setStr = dl[2] as String;
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            _tempStr = Metrics.temperatureStr();
            if (_field1 > 0) {
                var d1 = Metrics.field(_field1);
                _f1Val = d1[0];
                _f1Lbl = d1[1];
            } else {
                _f1Val = ""; _f1Lbl = "";
            }
            if (_field2 > 0) {
                var d2 = Metrics.field(_field2);
                _f2Val = d2[0];
                _f2Lbl = d2[1];
            } else {
                _f2Val = ""; _f2Lbl = "";
            }
        }
    }

    private function drawDauphineHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                      len as Float, tail as Float, halfW as Float,
                                      colLight as Number, colDark as Number) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;
        var tipX = cx + ca * len;
        var tipY = cy + sa * len;
        var tailX = cx - ca * tail;
        var tailY = cy - sa * tail;

        var a0 = _triA[0]; a0[0] = tailX; a0[1] = tailY;
        var a1 = _triA[1]; a1[0] = cx + px * halfW; a1[1] = cy + py * halfW;
        var a2 = _triA[2]; a2[0] = tipX; a2[1] = tipY;
        dc.setColor(colLight, CLEAR);
        dc.fillPolygon(_triA as Array<Point2D>);

        var b0 = _triB[0]; b0[0] = tailX; b0[1] = tailY;
        var b1 = _triB[1]; b1[0] = cx - px * halfW; b1[1] = cy - py * halfW;
        var b2 = _triB[2]; b2[0] = tipX; b2[1] = tipY;
        dc.setColor(colDark, CLEAR);
        dc.fillPolygon(_triB as Array<Point2D>);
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

        // Upper sunlit ceramic sky
        dc.setColor(_ink, _sky);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Sun position along arched daylight sky path (166 deg left -> 14 deg right)
        var sunDeg = 166.0 - 152.0 * _sunFrac;
        var sunRad = -sunDeg * PI / 180.0;
        var sunR = 136.0 * s;
        var sunX = cx + (sunR * Math.cos(sunRad)).toNumber();
        var sunY = cy + (sunR * Math.sin(sunRad)).toNumber();

        // Warm concentric sunlit dome wash around the sun
        dc.setColor(Cfg.lerp(_sky, _skyHalo, 0.55), CLEAR);
        dc.fillCircle(sunX, sunY, (86 * s).toNumber());
        dc.setColor(_skyHalo, CLEAR);
        dc.fillCircle(sunX, sunY, (46 * s).toNumber());

        // Subtle dashed solar trajectory arc
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(Cfg.lerp(_sky, _cardLine, 0.72), CLEAR);
        for (var i = 0; i <= 18; i++) {
            var a1 = -(166.0 - i.toFloat() * (152.0 / 18.0)) * PI / 180.0;
            var px = cx + (sunR * Math.cos(a1)).toNumber();
            var py = cy + (sunR * Math.sin(a1)).toNumber();
            dc.fillCircle(px, py, (2 * s).toNumber());
        }

        // Rotating 12-ray geometric sun emblem
        var raySpin = tSec * 0.42;
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(_sun, CLEAR);
        for (var r = 0; r < 12; r++) {
            var ra = raySpin + (r.toFloat() / 12.0) * TWO_PI;
            var rIn = 15.0 * s;
            var rOut = ((r % 2 == 0) ? 24.0 : 20.0) * s;
            dc.drawLine(sunX + (rIn * Math.cos(ra)).toNumber(), sunY + (rIn * Math.sin(ra)).toNumber(),
                        sunX + (rOut * Math.cos(ra)).toNumber(), sunY + (rOut * Math.sin(ra)).toNumber());
        }
        dc.fillCircle(sunX, sunY, (11 * s).toNumber());
        dc.setColor(Cfg.lerp(_sun, 0xFFF7E6, 0.35), CLEAR);
        dc.fillCircle(sunX, sunY, (6 * s).toNumber());

        // Matte stone lower hemisphere (clean architectural horizon split at cy)
        dc.setColor(_card, CLEAR);
        dc.fillRectangle(0, cy, w, w - cy);
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(_cardLine, CLEAR);
        dc.drawLine(0, cy, w, cy);

        // 12 precision architectural perimeter batons (inside r=210)
        for (var hIdx = 0; hIdx < 12; hIdx++) {
            var ha = (hIdx.toFloat() / 12.0) * TWO_PI - PI * 0.5;
            var major = (hIdx % 3 == 0);
            var r0 = (major ? 192.0 : 200.0) * s;
            var r1 = 212.0 * s;
            dc.setPenWidth(((major ? 4 : 2) * s).toNumber());
            dc.setColor(major ? _ink : _muted, CLEAR);
            dc.drawLine(cx + (r0 * Math.cos(ha)).toNumber(), cy + (r0 * Math.sin(ha)).toNumber(),
                        cx + (r1 * Math.cos(ha)).toNumber(), cy + (r1 * Math.sin(ha)).toNumber());
        }

        // Upper-center weather temperature & date cleanly floating in sunlit sky
        dc.setColor(_ink, CLEAR);
        dc.drawText(cx, (124 * s).toNumber(), pick(_tempFont, Graphics.FONT_SMALL), _tempStr, JUST);
        if (_showDate) {
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx, (152 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // Sunrise & sunset horizon annotations just below equator
        dc.setColor(_muted, CLEAR);
        dc.drawText((46 * s).toNumber(), (246 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "UP " + _riseStr, LEFT_VC);
        dc.drawText((408 * s).toNumber(), (246 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "DN " + _setStr, RIGHT_VC);

        // Recessed stone digital time aperture at 6 o'clock
        var boxW = (118 * s).toNumber();
        var boxH = (38 * s).toNumber();
        var boxY = (292 * s).toNumber();
        dc.setColor(_sky, CLEAR);
        dc.fillRoundedRectangle(cx - boxW / 2, boxY - boxH / 2, boxW, boxH, (8 * s).toNumber());
        dc.setPenWidth(1);
        dc.setColor(_cardLine, CLEAR);
        dc.drawRoundedRectangle(cx - boxW / 2, boxY - boxH / 2, boxW, boxH, (8 * s).toNumber());
        dc.setColor(_ink, CLEAR);
        dc.drawText(cx, boxY, pick(_digFont, Graphics.FONT_SMALL), _timeStr, JUST);

        // Two clean flanking lower data readouts
        if (_field1 > 0) {
            dc.setColor(_ink, CLEAR);
            dc.drawText((138 * s).toNumber(), (350 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _f1Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText((138 * s).toNumber(), (372 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f1Lbl, JUST);
        }
        if (_field2 > 0) {
            dc.setColor(_ink, CLEAR);
            dc.drawText((316 * s).toNumber(), (350 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _f2Val, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText((316 * s).toNumber(), (372 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f2Lbl, JUST);
        }

        // Faceted Dauphine analog hour & minute hands
        var hrAng = (((ct.hour % 12).toFloat() + ct.min.toFloat() / 60.0) / 12.0) * TWO_PI - PI * 0.5;
        var minAng = ((ct.min.toFloat() + smoothSec / 60.0) / 60.0) * TWO_PI - PI * 0.5;
        drawDauphineHand(dc, cx, cy, hrAng, 108.0 * s, 20.0 * s, 9.0 * s, _handL, _handD);
        drawDauphineHand(dc, cx, cy, minAng, 164.0 * s, 24.0 * s, 7.0 * s, _handL, _handD);

        // Sweeping coral-terracotta seconds needle
        if (_showSeconds) {
            var secAng = (smoothSec / 60.0) * TWO_PI - PI * 0.5;
            var cs = Math.cos(secAng).toFloat();
            var ss = Math.sin(secAng).toFloat();
            dc.setPenWidth((3 * s).toNumber());
            dc.setColor(_secCol, CLEAR);
            dc.drawLine(cx - (32.0 * s * cs).toNumber(), cy - (32.0 * s * ss).toNumber(),
                        cx + (182.0 * s * cs).toNumber(), cy + (182.0 * s * ss).toNumber());
            dc.fillCircle(cx - (26.0 * s * cs).toNumber(), cy - (26.0 * s * ss).toNumber(), (5 * s).toNumber());
        }

        // Center pinion cap
        dc.setColor(_handD, CLEAR);
        dc.fillCircle(cx, cy, (8 * s).toNumber());
        dc.setColor(_secCol, CLEAR);
        dc.fillCircle(cx, cy, (4 * s).toNumber());
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateCaches(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        var hcx = cx + dx;
        var hcy = cy + dy;

        if (_aodContent == 0) {
            var hrAng = (((ct.hour % 12).toFloat() + ct.min.toFloat() / 60.0) / 12.0) * TWO_PI - PI * 0.5;
            var minAng = (ct.min.toFloat() / 60.0) * TWO_PI - PI * 0.5;
            drawDauphineHand(dc, hcx, hcy, hrAng, 102.0 * s, 16.0 * s, 7.0 * s, _aodWhite, _aodWhite);
            drawDauphineHand(dc, hcx, hcy, minAng, 154.0 * s, 20.0 * s, 5.5 * s, _aodAcc, _aodAcc);
            dc.setColor(_aodWhite, CLEAR);
            dc.fillCircle(hcx, hcy, (5 * s).toNumber());
            dc.drawText(hcx, hcy + (96 * s).toNumber(), pick(_digFont, Graphics.FONT_SMALL), _timeStr, JUST);
        } else {
            dc.setColor(_aodWhite, CLEAR);
            dc.drawText(hcx, hcy, pick(_aodFont, Graphics.FONT_NUMBER_HOT), _timeStr, JUST);
        }
    }
}
