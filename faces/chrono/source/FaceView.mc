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
    private var _digTimeFont as VectorFont? = null;
    private var _digSecFont as VectorFont? = null;
    private var _digCardValFont as VectorFont? = null;
    private var _digModeFont as VectorFont? = null;
    private var _aodDigFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _dial as Number = 0xF1E8D5;
    private var _subDial as Number = 0xE2D5BC;
    private var _subRim as Number = 0x9A8460;
    private var _ink as Number = 0x1A1714;
    private var _muted as Number = 0x4A3F32;
    private var _subInk as Number = 0x1A1714;
    private var _subMuted as Number = 0x4A3F32;
    private var _baton as Number = 0xB58834;
    private var _handL as Number = 0x24467A;
    private var _handD as Number = 0x102546;
    private var _tip as Number = 0xC82E26;
    private var _aodWhite as Number = 0;
    private var _aodAcc as Number = 0;
    private var _aodTickDim as Number = 0;
    private var _guillocheCol as Number = 0;
    private var _bevelCol as Number = 0;
    private var _dialStyle as Number = 0;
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
    private var _is24 as Boolean = true;
    private var _timeStr as String = "10:09";
    private var _modeStr as String = "24H";
    private var _secStr as String = "00";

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
        _aodTickDim = Cfg.dim(_aodWhite, 0.55);
        _guillocheCol = Cfg.lerp(_dial, _subRim, 0.13);
        _bevelCol = Cfg.lerp(_subDial, _subRim, 0.35);
        _dialStyle = Cfg.num("DialStyle", 0);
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
        _subValFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoMedium", "RobotoRegular"], :size => (22.0 * w / 454.0).toNumber() });
        _subLblFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold", "RobotoRegular"], :size => (15.5 * w / 454.0).toNumber() });
        _dateFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold", "RobotoRegular"], :size => (18.0 * w / 454.0).toNumber() });
        _trackFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold", "RobotoRegular"], :size => (15.5 * w / 454.0).toNumber() });
        _digTimeFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoBold", "RobotoRegular"], :size => (78.0 * w / 454.0).toNumber() });
        _digSecFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoMedium", "RobotoRegular"], :size => (32.0 * w / 454.0).toNumber() });
        _digCardValFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoBold", "RobotoRegular"], :size => (28.0 * w / 454.0).toNumber() });
        _digModeFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold", "RobotoRegular"], :size => (15.0 * w / 454.0).toNumber() });
        _aodDigFont = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular", "RobotoRegular"], :size => (78.0 * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function refreshCaches(ct as System.ClockTime) as Void {
        var key = ct.hour * 60 + ct.min;
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            _dateStr = Metrics.dateLabel(_dateFormat);
            _is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
            if (_is24) {
                _rightTxt = ct.hour.format("%02d") + "H";
                _timeStr = ct.hour.format("%02d") + ":" + ct.min.format("%02d");
                _modeStr = "24H";
            } else {
                var h12 = ct.hour % 12;
                if (h12 == 0) { h12 = 12; }
                _rightTxt = h12.format("%d") + ((ct.hour >= 12) ? "P" : "A");
                _timeStr = h12.format("%d") + ":" + ct.min.format("%02d");
                _modeStr = (ct.hour >= 12) ? "PM" : "AM";
            }
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            _secStr = ct.sec.format("%02d");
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
                _leftLbl = "STEPS";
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
                _botLbl = "STEPS";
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
        var rimPen = (2 * s).toNumber();
        if (rimPen < 2) { rimPen = 2; }
        dc.setColor(_subDial, CLEAR);
        dc.fillCircle(sx, sy, sr);
        dc.setPenWidth(rimPen);
        dc.setColor(_subRim, CLEAR);
        dc.drawCircle(sx, sy, sr);
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_subDial, _subRim, 0.35), CLEAR);
        dc.drawCircle(sx, sy, sr - (4 * s).toNumber());

        // 12 precision sub-ticks
        for (var i = 0; i < 12; i++) {
            var a = (i.toFloat() / 12.0) * TWO_PI - PI * 0.5;
            var major = (i % 3 == 0);
            var r0 = (major ? (sr - 9.0 * s) : (sr - 6.0 * s));
            dc.setPenWidth(major ? rimPen : 1);
            dc.setColor(major ? _subInk : _subMuted, CLEAR);
            dc.drawLine(sx + (r0 * Math.cos(a)).toNumber(), sy + (r0 * Math.sin(a)).toNumber(),
                        sx + ((sr - 2.0 * s) * Math.cos(a)).toNumber(), sy + ((sr - 2.0 * s) * Math.sin(a)).toNumber());
        }

        // Miniature blued/accent pointer hand
        var ha = frac * TWO_PI - PI * 0.5;
        dc.setPenWidth(rimPen);
        dc.setColor(_tip, CLEAR);
        dc.drawLine(sx - (6.0 * s * Math.cos(ha)).toNumber(), sy - (6.0 * s * Math.sin(ha)).toNumber(),
                    sx + ((sr - 11.0 * s) * Math.cos(ha)).toNumber(), sy + ((sr - 11.0 * s) * Math.sin(ha)).toNumber());
        dc.setColor(_subInk, CLEAR);
        dc.fillCircle(sx, sy, (3 * s).toNumber());

        // Face-coloured knockout plates keep the pointer clear of the label and value.
        dc.setColor(_subDial, CLEAR);
        dc.fillRoundedRectangle(sx - (30 * s).toNumber(), sy - (28 * s).toNumber(), (60 * s).toNumber(), (16 * s).toNumber(), (4 * s).toNumber());
        dc.fillRoundedRectangle(sx - (32 * s).toNumber(), sy + (9 * s).toNumber(), (64 * s).toNumber(), (21 * s).toNumber(), (4 * s).toNumber());
        dc.setColor(_subMuted, CLEAR);
        dc.drawText(sx, sy - (19 * s).toNumber(), pick(_subLblFont, Graphics.FONT_XTINY), lbl, JUST);
        dc.setColor(_subInk, CLEAR);
        dc.drawText(sx, sy + (19 * s).toNumber(), pick(_subValFont, Graphics.FONT_XTINY), txt, JUST);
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
            if (_dialStyle == 1) {
                drawLowPowerDigital(dc, cx, cy, s, ct);
            } else {
                drawLowPower(dc, cx, cy, s, ct);
            }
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

        if (_dialStyle == 1) {
            drawDigitalFace(dc, cx, cy, s, ct, smoothSec);
            return;
        }

        // Delicate sunburst guilloche radial rays across enamel dial
        dc.setPenWidth(1);
        dc.setColor(_guillocheCol, CLEAR);
        for (var g = 0; g < 36; g++) {
            var ga = (g.toFloat() / 36.0) * TWO_PI;
            dc.drawLine(cx + (22.0 * s * Math.cos(ga)).toNumber(), cy + (22.0 * s * Math.sin(ga)).toNumber(),
                        cx + (196.0 * s * Math.cos(ga)).toNumber(), cy + (196.0 * s * Math.sin(ga)).toNumber());
        }

        // Precision outer railway minute track
        if (_showTicks) {
            var trackPen = (2 * s).toNumber();
            if (trackPen < 2) { trackPen = 2; }
            dc.setPenWidth(trackPen);
            dc.setColor(_subRim, CLEAR);
            dc.drawCircle(cx, cy, (211 * s).toNumber());
            dc.drawCircle(cx, cy, (198 * s).toNumber());
            for (var i = 0; i < 60; i++) {
                var a = (i.toFloat() / 60.0) * TWO_PI - PI * 0.5;
                var maj = (i % 5 == 0);
                dc.setPenWidth(maj ? trackPen : 1);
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
        dc.drawText(cx, (88 * s).toNumber(), pick(_trackFont, Graphics.FONT_XTINY), "CHRONOGRAPH", JUST);
        if (_showDate) {
            var dw = (124 * s).toNumber();
            var dh = (28 * s).toNumber();
            var dy = (125 * s).toNumber();
            var framePen = (2 * s).toNumber();
            if (framePen < 2) { framePen = 2; }
            dc.setColor(_subDial, CLEAR);
            dc.fillRectangle(cx - dw / 2, dy - dh / 2, dw, dh);
            dc.setPenWidth(framePen);
            dc.setColor(_baton, CLEAR);
            dc.drawRectangle(cx - dw / 2, dy - dh / 2, dw, dh);
            dc.setColor(_ink, CLEAR);
            dc.drawText(cx, dy, pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // Three Tri-Compax Recessed Subdials (Left: Sec/HR/Bat/Steps, Right: 24h, Bottom: Day/BB/Steps)
        var sr = (52 * s).toNumber();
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

    private function drawTelemetryCard(dc as Dc, x as Number, y as Number, cw as Number, ch as Number,
                                       s as Float, frac as Float, txt as String, lbl as String,
                                       barCol as Number, cornerCol as Number) as Void {
        var cx = x + cw / 2;
        var cardPen = (2 * s).toNumber();
        if (cardPen < 2) { cardPen = 2; }
        dc.setColor(_subDial, CLEAR);
        dc.fillRectangle(x, y, cw, ch);
        dc.setPenWidth(cardPen);
        dc.setColor(_subRim, CLEAR);
        dc.drawRectangle(x, y, cw, ch);
        dc.setPenWidth(1);
        dc.setColor(_bevelCol, CLEAR);
        dc.drawRectangle(x + (3 * s).toNumber(), y + (3 * s).toNumber(), cw - (6 * s).toNumber(), ch - (6 * s).toNumber());

        // Top corner accents
        dc.setColor(cornerCol, CLEAR);
        dc.fillRectangle(x, y, (8 * s).toNumber(), (2 * s).toNumber());
        dc.fillRectangle(x + cw - (8 * s).toNumber(), y, (8 * s).toNumber(), (2 * s).toNumber());

        dc.setColor(_subMuted, CLEAR);
        dc.drawText(cx, y + (19 * s).toNumber(), pick(_subLblFont, Graphics.FONT_XTINY), lbl, JUST);
        dc.setColor(_subInk, CLEAR);
        dc.drawText(cx, y + (47 * s).toNumber(), pick(_digCardValFont, Graphics.FONT_SMALL), txt, JUST);

        // Precision horizontal meter bar
        var barPad = (16 * s).toNumber();
        var bx0 = x + barPad;
        var bw = cw - barPad * 2;
        var by = y + ch - (13 * s).toNumber();
        var pen = (4 * s).toNumber();
        if (pen < 2) { pen = 2; }
        dc.setPenWidth(pen);
        dc.setColor(_bevelCol, CLEAR);
        dc.drawLine(bx0, by, bx0 + bw, by);
        var clamped = Metrics.clamp(frac);
        var fillW = (bw * clamped).toNumber();
        if (fillW > 0) {
            dc.setColor(barCol, CLEAR);
            dc.drawLine(bx0, by, bx0 + fillW, by);
        }
    }

    private function drawDigitalFace(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float) as Void {
        var secFrac = Metrics.clamp(smoothSec / 60.0);

        // Subtle outer radial guilloche band (leaves enamel dial behind digits spotless)
        dc.setPenWidth(1);
        dc.setColor(_guillocheCol, CLEAR);
        for (var g = 0; g < 48; g++) {
            var ga = (g.toFloat() / 48.0) * TWO_PI;
            dc.drawLine(cx + (170.0 * s * Math.cos(ga)).toNumber(), cy + (170.0 * s * Math.sin(ga)).toNumber(),
                        cx + (196.0 * s * Math.cos(ga)).toNumber(), cy + (196.0 * s * Math.sin(ga)).toNumber());
        }

        // Precision outer railway minute track + sweeping chronograph bezel marker
        var dPen = (2 * s).toNumber();
        if (dPen < 2) { dPen = 2; }
        var secAng = secFrac * TWO_PI - PI * 0.5;
        if (_showTicks) {
            dc.setPenWidth(dPen);
            dc.setColor(_subRim, CLEAR);
            dc.drawCircle(cx, cy, (211 * s).toNumber());
            dc.drawCircle(cx, cy, (198 * s).toNumber());
            for (var i = 0; i < 60; i++) {
                var a = (i.toFloat() / 60.0) * TWO_PI - PI * 0.5;
                var maj = (i % 5 == 0);
                dc.setPenWidth(maj ? dPen : 1);
                dc.setColor(maj ? _ink : _muted, CLEAR);
                dc.drawLine(cx + (198.0 * s * Math.cos(a)).toNumber(), cy + (198.0 * s * Math.sin(a)).toNumber(),
                            cx + (211.0 * s * Math.cos(a)).toNumber(), cy + (211.0 * s * Math.sin(a)).toNumber());
            }
            var mx = cx + (204.5 * s * Math.cos(secAng)).toNumber();
            var my = cy + (204.5 * s * Math.sin(secAng)).toNumber();
            dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
            dc.setColor(_tip, CLEAR);
            dc.drawLine(cx + (196.0 * s * Math.cos(secAng)).toNumber(), cy + (196.0 * s * Math.sin(secAng)).toNumber(),
                        cx + (213.0 * s * Math.cos(secAng)).toNumber(), cy + (213.0 * s * Math.sin(secAng)).toNumber());
            dc.fillCircle(mx, my, (4.0 * s).toNumber());
            dc.setColor(_dial, CLEAR);
            dc.fillCircle(mx, my, (1.5 * s).toNumber());
        } else {
            dc.setPenWidth(dPen);
            dc.setColor(_subRim, CLEAR);
            dc.drawCircle(cx, cy, (206 * s).toNumber());
            var ox = cx + (206.0 * s * Math.cos(secAng)).toNumber();
            var oy = cy + (206.0 * s * Math.sin(secAng)).toNumber();
            dc.setColor(_tip, CLEAR);
            dc.fillCircle(ox, oy, (4.5 * s).toNumber());
        }

        // Subtle horological signature & beveled framed Date Aperture
        dc.setColor(_muted, CLEAR);
        dc.drawText(cx, (80 * s).toNumber(), pick(_trackFont, Graphics.FONT_XTINY), "CHRONOGRAPH", JUST);
        var cardAcc = ((((_subDial >> 16) & 0xFF) < 80) && (((_baton >> 16) & 0xFF) < 80)) ? _subInk : _baton;
        if (_showDate) {
            var dw = (124 * s).toNumber();
            var dh = (28 * s).toNumber();
            var dy = (116 * s).toNumber();
            dc.setColor(_subDial, CLEAR);
            dc.fillRectangle(cx - dw / 2, dy - dh / 2, dw, dh);
            dc.setPenWidth(dPen);
            dc.setColor(_baton, CLEAR);
            dc.drawRectangle(cx - dw / 2, dy - dh / 2, dw, dh);
            dc.setColor(_subInk, CLEAR);
            dc.drawText(cx, dy, pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // Central beveled Chronoscope Digital Time Aperture (contrasting Panda window on Silver Panda)
        var aw = (304 * s).toNumber();
        var ah = (90 * s).toNumber();
        var ax = cx - aw / 2;
        var ay = (152 * s).toNumber();
        dc.setColor(_subDial, CLEAR);
        dc.fillRectangle(ax, ay, aw, ah);
        dc.setPenWidth(dPen);
        dc.setColor(_baton, CLEAR);
        dc.drawRectangle(ax, ay, aw, ah);
        dc.setPenWidth(1);
        dc.setColor(_bevelCol, CLEAR);
        dc.drawRectangle(ax + (4 * s).toNumber(), ay + (4 * s).toNumber(), aw - (8 * s).toNumber(), ah - (8 * s).toNumber());

        // Corner watchmaker screw dots
        var scOff = (9 * s).toNumber();
        dc.setColor(cardAcc, CLEAR);
        dc.fillCircle(ax + scOff, ay + scOff, 1.8 * s);
        dc.fillCircle(ax + aw - scOff, ay + scOff, 1.8 * s);
        dc.fillCircle(ax + scOff, ay + ah - scOff, 1.8 * s);
        dc.fillCircle(ax + aw - scOff, ay + ah - scOff, 1.8 * s);

        // Vertical divider between HH:MM and mode/seconds register
        var divX = cx + (80 * s).toNumber();
        dc.setPenWidth(dPen);
        dc.setColor(_subRim, CLEAR);
        dc.drawLine(divX, ay + (12 * s).toNumber(), divX, ay + ah - (12 * s).toNumber());

        // Big digital time in main left zone
        dc.setColor(_subInk, CLEAR);
        dc.drawText(cx - (36 * s).toNumber(), ay + (39 * s).toNumber(), pick(_digTimeFont, Graphics.FONT_NUMBER_HOT), _timeStr, JUST);

        // Mode indicator (24H / AM / PM) & live crimson seconds in right register
        var regCx = divX + (ax + aw - divX) / 2;
        dc.setColor(_subMuted, CLEAR);
        dc.drawText(regCx, ay + (24 * s).toNumber(), pick(_digModeFont, Graphics.FONT_XTINY), _modeStr, JUST);
        dc.setColor(_tip, CLEAR);
        dc.drawText(regCx, ay + (57 * s).toNumber(), pick(_digSecFont, Graphics.FONT_SMALL), _secStr, JUST);

        // Smooth High-Power sweeping chronoscope rail along bottom of main time box
        var railX0 = ax + (14 * s).toNumber();
        var railW = (divX - (12 * s).toNumber()) - railX0;
        var railY = ay + ah - (11 * s).toNumber();
        var railPen = (3 * s).toNumber();
        if (railPen < 2) { railPen = 2; }
        dc.setPenWidth(railPen);
        dc.setColor(_bevelCol, CLEAR);
        dc.drawLine(railX0, railY, railX0 + railW, railY);
        var tipX = railX0 + (railW * secFrac).toNumber();
        if (tipX > railX0) {
            dc.setColor(_tip, CLEAR);
            dc.drawLine(railX0, railY, tipX, railY);
        }
        dc.setColor(_tip, CLEAR);
        dc.fillCircle(tipX, railY, 3.2 * s);

        // Twin recessed telemetry cards matching Chrono's SubLeft / SubBottom settings
        var cw = (132 * s).toNumber();
        var ch = (84 * s).toNumber();
        var cyCard = (262 * s).toNumber();
        var leftFrac = (_subLeft == 0) ? secFrac : _leftFrac;
        var leftBarCol = (_subLeft == 0) ? _tip : cardAcc;
        drawTelemetryCard(dc, cx - (142 * s).toNumber(), cyCard, cw, ch, s, leftFrac, _leftTxt, _leftLbl, leftBarCol, cardAcc);
        drawTelemetryCard(dc, cx + (10 * s).toNumber(), cyCard, cw, ch, s, _botFrac, _botTxt, _botLbl, cardAcc, cardAcc);

        // Compact 24H horizontal progress scale echoing the right-hand 24H Tri-Compax subdial
        var h24 = (ct.hour.toFloat() + ct.min.toFloat() / 60.0) / 24.0;
        var sx0 = cx - (68 * s).toNumber();
        var sx1 = cx + (68 * s).toNumber();
        var sy = (372 * s).toNumber();
        dc.setPenWidth(dPen);
        dc.setColor(_subRim, CLEAR);
        dc.drawLine(sx0, sy, sx1, sy);
        dc.drawLine(sx0, sy - (5 * s).toNumber(), sx0, sy + (5 * s).toNumber());
        dc.drawLine(cx, sy - (5 * s).toNumber(), cx, sy + (5 * s).toNumber());
        dc.drawLine(sx1, sy - (5 * s).toNumber(), sx1, sy + (5 * s).toNumber());
        var mx24 = sx0 + ((sx1 - sx0) * Metrics.clamp(h24)).toNumber();
        dc.setColor(_baton, CLEAR);
        dc.fillCircle(mx24, sy, 4.0 * s);
        dc.setColor(_dial, CLEAR);
        dc.fillCircle(mx24, sy, 1.5 * s);
        dc.setColor(_muted, CLEAR);
        dc.drawText(sx0 - (20 * s).toNumber(), sy, pick(_subLblFont, Graphics.FONT_XTINY), "00", JUST);
        dc.drawText(sx1 + (20 * s).toNumber(), sy, pick(_subLblFont, Graphics.FONT_XTINY), "24", JUST);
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
                dc.setColor(maj ? _aodAcc : _aodTickDim, CLEAR);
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

    private function drawLowPowerDigital(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        var key = ct.hour * 60 + ct.min;
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            _dateStr = Metrics.dateLabel(_dateFormat);
            _is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
            if (_is24) {
                _rightTxt = ct.hour.format("%02d") + "H";
                _timeStr = ct.hour.format("%02d") + ":" + ct.min.format("%02d");
                _modeStr = "24H";
            } else {
                var h12 = ct.hour % 12;
                if (h12 == 0) { h12 = 12; }
                _rightTxt = h12.format("%d") + ((ct.hour >= 12) ? "P" : "A");
                _timeStr = h12.format("%d") + ":" + ct.min.format("%02d");
                _modeStr = (ct.hour >= 12) ? "PM" : "AM";
            }
        }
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
                dc.setColor(maj ? _aodAcc : _aodTickDim, CLEAR);
                dc.drawLine(hcx + ((maj ? 176.0 : 184.0) * s * Math.cos(a)).toNumber(),
                            hcy + ((maj ? 176.0 : 184.0) * s * Math.sin(a)).toNumber(),
                            hcx + (196.0 * s * Math.cos(a)).toNumber(),
                            hcy + (196.0 * s * Math.sin(a)).toNumber());
            }
            if (!_is24) {
                dc.setColor(_aodAcc, CLEAR);
                dc.drawText(hcx, hcy - (52 * s).toNumber(), pick(_digModeFont, Graphics.FONT_XTINY), _modeStr, JUST);
            }
            dc.setColor(_aodWhite, CLEAR);
            dc.drawText(hcx, hcy - (4 * s).toNumber(), pick(_aodDigFont, Graphics.FONT_NUMBER_HOT), _timeStr, JUST);
            if (_showDate) {
                dc.setPenWidth(1);
                dc.setColor(_aodTickDim, CLEAR);
                dc.drawLine(hcx - (42 * s).toNumber(), hcy + (36 * s).toNumber(),
                            hcx + (42 * s).toNumber(), hcy + (36 * s).toNumber());
                dc.setColor(_aodAcc, CLEAR);
                dc.drawText(hcx, hcy + (56 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
            }
        } else {
            dc.setColor(_aodWhite, CLEAR);
            dc.drawText(hcx, hcy, pick(_aodDigFont, Graphics.FONT_NUMBER_HOT), _timeStr, JUST);
        }
    }
}
