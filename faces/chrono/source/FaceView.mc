import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;

// Chrono: heritage mechanical dress chronograph with champagne enamel / British racing green /
// silver panda dials, railway minute track, sunburst etching, 3 recessed Tri-Compax subdials,
// framed date aperture, two-tone faceted Dauphine hands, and sweeping central chronograph needle.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps high-beat mechanical sweep
    private const TWO_PI = 6.283185307179586;
    private const PI = 3.141592653589793;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const DAY_SHORT = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Fonts
    private var _fontW as Number = -1;
    private var _subValFont as VectorFont? = null;
    private var _subLblFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _trackFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _dial as Number = 0xF1E8D5;
    private var _subDial as Number = 0xE2D5BC;
    private var _subRim as Number = 0xB8A482;
    private var _ink as Number = 0x1A1714;
    private var _muted as Number = 0x6E6252;
    private var _subInk as Number = 0x1A1714;
    private var _subMuted as Number = 0x6E6252;
    private var _baton as Number = 0xB58834;
    private var _handL as Number = 0x24467A;
    private var _handD as Number = 0x102546;
    private var _tip as Number = 0xC82E26;
    private var _aodWhite as Number = 0;
    private var _aodAcc as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 1;
    private var _showTicks as Boolean = true;
    private var _subLeft as Number = 0;
    private var _subBottom as Number = 0;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached values (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _dateStr as String = "22 NOV";
    private var _leftFrac as Float = 0.0;
    private var _leftTxt as String = "24";
    private var _leftLbl as String = "SEC";
    private var _botFrac as Float = 0.0;
    private var _botTxt as String = "SUN";
    private var _botLbl as String = "DAY";
    private var _rightTxt as String = "10H";

    // Reusable 3-point facet triangles for Dauphine hands & baton polygon
    private var _triA as Array<Array<Numeric>>;
    private var _triB as Array<Array<Numeric>>;
    private var _batonPts as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        _triA = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _triB = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _batonPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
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
        _dial = pal[0];
        _subDial = pal[1];
        _subRim = pal[2];
        _ink = pal[3];
        _muted = pal[4];
        _subInk = pal[5];
        _subMuted = pal[6];
        _baton = pal[7];
        _handL = pal[8];
        _handD = pal[9];
        _tip = pal[10];
        _aodWhite = Cfg.dim(0xF5EFE3, 0.46);
        _aodAcc = Cfg.dim(pal[11], 0.44);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 1);
        _showTicks = Cfg.flag("ShowTicks", true);
        _subLeft = Cfg.num("SubLeft", 0);
        _subBottom = Cfg.num("SubBottom", 0);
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
        _subValFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (15.0 * w / 454.0).toNumber() });
        _subLblFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoCondensedRegular"], :size => (10.0 * w / 454.0).toNumber() });
        _dateFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (14.0 * w / 454.0).toNumber() });
        _trackFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoCondensedRegular"], :size => (11.0 * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function refreshCaches(ct as System.ClockTime) as Void {
        var key = ct.hour * 60 + ct.min;
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            _dateStr = Metrics.dateLabel(_dateFormat);
            var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
            if (is24) {
                _rightTxt = ct.hour.format("%02d") + "H";
            } else {
                var h12 = ct.hour % 12;
                if (h12 == 0) { h12 = 12; }
                _rightTxt = h12.format("%d") + ((ct.hour >= 12) ? "P" : "A");
            }
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            if (_subLeft == 1) {
                var hr = Metrics.heartRate();
                _leftFrac = Metrics.hrFrac(190);
                _leftTxt = (hr != null) ? hr.toString() : "--";
                _leftLbl = "BPM";
            } else if (_subLeft == 2) {
                var pct = Metrics.batteryPct();
                _leftFrac = Metrics.clamp(pct / 100.0);
                _leftTxt = pct.toString() + "%";
                _leftLbl = "BAT";
            } else if (_subLeft == 3) {
                var info = ActivityMonitor.getInfo();
                var st = (info.steps != null) ? (info.steps as Number) : 0;
                _leftFrac = Metrics.stepsFrac(0);
                _leftTxt = Metrics.formatStepsShort(st);
                _leftLbl = "STP";
            } else {
                _leftFrac = ct.sec.toFloat() / 60.0;
                _leftTxt = ct.sec.format("%02d");
                _leftLbl = "SEC";
            }

            if (_subBottom == 1) {
                var bb = Metrics.bodyBattery();
                _botFrac = (bb != null) ? Metrics.clamp(bb.toFloat() / 100.0) : 0.0;
                _botTxt = (bb != null) ? bb.toString() : "--";
                _botLbl = "BODY";
            } else if (_subBottom == 2) {
                var info2 = ActivityMonitor.getInfo();
                var st2 = (info2.steps != null) ? (info2.steps as Number) : 0;
                _botFrac = Metrics.stepsFrac(0);
                _botTxt = Metrics.formatStepsShort(st2);
                _botLbl = "STP";
            } else {
                var gi = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
                var dow = (gi.day_of_week as Number) - 1;
                if (dow < 0 || dow > 6) { dow = 0; }
                _botFrac = dow.toFloat() / 7.0;
                _botTxt = DAY_SHORT[dow] as String;
                _botLbl = "DAY";
            }
        }
    }

    private function drawBaton(dc as Dc, cx as Number, cy as Number, ang as Float,
                               rIn as Float, rOut as Float, hw as Float, col as Number) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;
        var b0 = _batonPts[0]; b0[0] = cx + ca * rIn + px * hw;  b0[1] = cy + sa * rIn + py * hw;
        var b1 = _batonPts[1]; b1[0] = cx + ca * rOut + px * hw; b1[1] = cy + sa * rOut + py * hw;
        var b2 = _batonPts[2]; b2[0] = cx + ca * rOut - px * hw; b2[1] = cy + sa * rOut - py * hw;
        var b3 = _batonPts[3]; b3[0] = cx + ca * rIn - px * hw;  b3[1] = cy + sa * rIn - py * hw;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_batonPts as Array<Point2D>);
    }

    private function drawDauphine(dc as Dc, cx as Number, cy as Number, ang as Float,
                                  len as Float, tail as Float, hw as Float,
                                  colL as Number, colD as Number) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;
        var tx = cx + ca * len; var ty = cy + sa * len;
        var bx = cx - ca * tail; var by = cy - sa * tail;

        var a0 = _triA[0]; a0[0] = bx; a0[1] = by;
        var a1 = _triA[1]; a1[0] = cx + px * hw; a1[1] = cy + py * hw;
        var a2 = _triA[2]; a2[0] = tx; a2[1] = ty;
        dc.setColor(colL, CLEAR);
        dc.fillPolygon(_triA as Array<Point2D>);

        var b0 = _triB[0]; b0[0] = bx; b0[1] = by;
        var b1 = _triB[1]; b1[0] = cx - px * hw; b1[1] = cy - py * hw;
        var b2 = _triB[2]; b2[0] = tx; b2[1] = ty;
        dc.setColor(colD, CLEAR);
        dc.fillPolygon(_triB as Array<Point2D>);
    }

    private function drawSubdial(dc as Dc, sx as Number, sy as Number, sr as Number, s as Float,
                                 frac as Float, txt as String, lbl as String) as Void {
        // Recessed stepped subdial disc
        dc.setColor(_subDial, CLEAR);
        dc.fillCircle(sx, sy, sr);
        dc.setPenWidth(1);
        dc.setColor(_subRim, CLEAR);
        dc.drawCircle(sx, sy, sr);
        dc.setColor(Cfg.lerp(_subDial, _subRim, 0.35), CLEAR);
        dc.drawCircle(sx, sy, sr - (4 * s).toNumber());

        // 12 precision sub-ticks
        for (var i = 0; i < 12; i++) {
            var a = (i.toFloat() / 12.0) * TWO_PI - PI * 0.5;
            var major = (i % 3 == 0);
            var r0 = (major ? (sr - 9.0 * s) : (sr - 6.0 * s));
            dc.setColor(major ? _subInk : _subMuted, CLEAR);
            dc.drawLine(sx + (r0 * Math.cos(a)).toNumber(), sy + (r0 * Math.sin(a)).toNumber(),
                        sx + ((sr - 2.0 * s) * Math.cos(a)).toNumber(), sy + ((sr - 2.0 * s) * Math.sin(a)).toNumber());
        }

        // Miniature blued/accent pointer hand
        var ha = frac * TWO_PI - PI * 0.5;
        dc.setPenWidth((2 * s).toNumber() < 2 ? 2 : (2 * s).toNumber());
        dc.setColor(_tip, CLEAR);
        dc.drawLine(sx - (6.0 * s * Math.cos(ha)).toNumber(), sy - (6.0 * s * Math.sin(ha)).toNumber(),
                    sx + ((sr - 11.0 * s) * Math.cos(ha)).toNumber(), sy + ((sr - 11.0 * s) * Math.sin(ha)).toNumber());
        dc.setColor(_subInk, CLEAR);
        dc.fillCircle(sx, sy, (3 * s).toNumber());

        // Crisp label & value inside subdial
        dc.setColor(_subMuted, CLEAR);
        dc.drawText(sx, sy - (14 * s).toNumber(), pick(_subLblFont, Graphics.FONT_XTINY), lbl, JUST);
        dc.setColor(_subInk, CLEAR);
        dc.drawText(sx, sy + (15 * s).toNumber(), pick(_subValFont, Graphics.FONT_XTINY), txt, JUST);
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

        dc.setColor(_ink, _dial);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Delicate sunburst guilloche radial rays across enamel dial
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_dial, _subRim, 0.16), CLEAR);
        for (var g = 0; g < 36; g++) {
            var ga = (g.toFloat() / 36.0) * TWO_PI;
            dc.drawLine(cx + (22.0 * s * Math.cos(ga)).toNumber(), cy + (22.0 * s * Math.sin(ga)).toNumber(),
                        cx + (196.0 * s * Math.cos(ga)).toNumber(), cy + (196.0 * s * Math.sin(ga)).toNumber());
        }

        // Precision outer railway minute track
        if (_showTicks) {
            dc.setPenWidth(1);
            dc.setColor(_subRim, CLEAR);
            dc.drawCircle(cx, cy, (211 * s).toNumber());
            dc.drawCircle(cx, cy, (198 * s).toNumber());
            for (var i = 0; i < 60; i++) {
                var a = (i.toFloat() / 60.0) * TWO_PI - PI * 0.5;
                var maj = (i % 5 == 0);
                dc.setPenWidth(maj ? (2 * s).toNumber() : 1);
                dc.setColor(maj ? _ink : _muted, CLEAR);
                dc.drawLine(cx + (198.0 * s * Math.cos(a)).toNumber(), cy + (198.0 * s * Math.sin(a)).toNumber(),
                            cx + (211.0 * s * Math.cos(a)).toNumber(), cy + (211.0 * s * Math.sin(a)).toNumber());
            }
        }

        // 12 Applied metallic baton hour indices (double baton at 12)
        for (var h = 0; h < 12; h++) {
            var ha = (h.toFloat() / 12.0) * TWO_PI - PI * 0.5;
            if (h == 0) {
                drawBaton(dc, cx - (4 * s).toNumber(), cy, ha, 170.0 * s, 192.0 * s, 2.6 * s, _baton);
                drawBaton(dc, cx + (4 * s).toNumber(), cy, ha, 170.0 * s, 192.0 * s, 2.6 * s, _baton);
            } else {
                var major = (h % 3 == 0);
                drawBaton(dc, cx, cy, ha, (major ? 172.0 : 178.0) * s, 192.0 * s, (major ? 3.4 : 2.2) * s, _baton);
            }
        }

        // Subtle horological signature & beveled framed Date Aperture at 12 o'clock
        dc.setColor(_muted, CLEAR);
        dc.drawText(cx, (92 * s).toNumber(), pick(_trackFont, Graphics.FONT_XTINY), "CHRONOGRAPH", JUST);
        if (_showDate) {
            var dw = (76 * s).toNumber();
            var dh = (24 * s).toNumber();
            var dy = (122 * s).toNumber();
            dc.setColor(_subDial, CLEAR);
            dc.fillRectangle(cx - dw / 2, dy - dh / 2, dw, dh);
            dc.setPenWidth(1);
            dc.setColor(_baton, CLEAR);
            dc.drawRectangle(cx - dw / 2, dy - dh / 2, dw, dh);
            dc.setColor(_ink, CLEAR);
            dc.drawText(cx, dy, pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // Three Tri-Compax Recessed Subdials (Left: Sec/HR/Bat/Steps, Right: 24h, Bottom: Day/BB/Steps)
        var sr = (48 * s).toNumber();
        var leftF = (_subLeft == 0) ? (smoothSec / 60.0) : _leftFrac;
        drawSubdial(dc, cx - (84 * s).toNumber(), cy, sr, s, leftF, _leftTxt, _leftLbl);
        var h24 = (ct.hour.toFloat() + ct.min.toFloat() / 60.0) / 24.0;
        drawSubdial(dc, cx + (84 * s).toNumber(), cy, sr, s, h24, _rightTxt, "24H");
        drawSubdial(dc, cx, cy + (84 * s).toNumber(), sr, s, _botFrac, _botTxt, _botLbl);

        // Two-tone Faceted Dauphine Hour & Minute Hands
        var hrAng = (((ct.hour % 12).toFloat() + ct.min.toFloat() / 60.0) / 12.0) * TWO_PI - PI * 0.5;
        var minAng = ((ct.min.toFloat() + smoothSec / 60.0) / 60.0) * TWO_PI - PI * 0.5;
        drawDauphine(dc, cx, cy, hrAng, 108.0 * s, 20.0 * s, 9.5 * s, _handL, _handD);
        drawDauphine(dc, cx, cy, minAng, 166.0 * s, 24.0 * s, 7.5 * s, _handL, _handD);

        // High-beat Central Sweeping Chronograph Seconds Needle with lollipop counterweight
        var secAng = (smoothSec / 60.0) * TWO_PI - PI * 0.5;
        var cs = Math.cos(secAng).toFloat();
        var ss = Math.sin(secAng).toFloat();
        dc.setPenWidth((2 * s).toNumber() < 2 ? 2 : (2 * s).toNumber());
        dc.setColor(_tip, CLEAR);
        dc.drawLine(cx - (34.0 * s * cs).toNumber(), cy - (34.0 * s * ss).toNumber(),
                    cx + (188.0 * s * cs).toNumber(), cy + (188.0 * s * ss).toNumber());
        dc.fillCircle(cx - (26.0 * s * cs).toNumber(), cy - (26.0 * s * ss).toNumber(), (5 * s).toNumber());
        dc.setColor(_dial, CLEAR);
        dc.fillCircle(cx - (26.0 * s * cs).toNumber(), cy - (26.0 * s * ss).toNumber(), (2 * s).toNumber());

        // Center pinion cap
        dc.setColor(_handD, CLEAR);
        dc.fillCircle(cx, cy, (8 * s).toNumber());
        dc.setColor(_baton, CLEAR);
        dc.fillCircle(cx, cy, (4 * s).toNumber());
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        var hcx = cx + dx;
        var hcy = cy + dy;

        if (_aodContent == 0) {
            for (var h = 0; h < 12; h++) {
                var a = (h.toFloat() / 12.0) * TWO_PI - PI * 0.5;
                var maj = (h % 3 == 0);
                dc.setPenWidth(maj ? (3 * s).toNumber() : (2 * s).toNumber());
                dc.setColor(maj ? _aodAcc : Cfg.dim(_aodWhite, 0.55), CLEAR);
                dc.drawLine(hcx + ((maj ? 176.0 : 184.0) * s * Math.cos(a)).toNumber(),
                            hcy + ((maj ? 176.0 : 184.0) * s * Math.sin(a)).toNumber(),
                            hcx + (196.0 * s * Math.cos(a)).toNumber(),
                            hcy + (196.0 * s * Math.sin(a)).toNumber());
            }
        }
        var hrAng = (((ct.hour % 12).toFloat() + ct.min.toFloat() / 60.0) / 12.0) * TWO_PI - PI * 0.5;
        var minAng = (ct.min.toFloat() / 60.0) * TWO_PI - PI * 0.5;
        drawDauphine(dc, hcx, hcy, hrAng, 102.0 * s, 16.0 * s, 7.5 * s, _aodWhite, _aodWhite);
        drawDauphine(dc, hcx, hcy, minAng, 156.0 * s, 20.0 * s, 6.0 * s, _aodAcc, _aodAcc);
        dc.setColor(_aodWhite, CLEAR);
        dc.fillCircle(hcx, hcy, (5 * s).toNumber());
    }
}
