import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;

// Ember: authentic 1980s retro digital LCD / Ember VFD quartz instrument watch.
// Custom geometric vector 7-segment polygon numerals (HH:MM + SS) with optional ghosted unlit
// segments, 7-day inverted weekday bar, segmented LCD battery gauge, animated 10-block cadence bar,
// and two recessed lower LCD data panels.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps crisp LCD cadence & blinking colon
    private const TWO_PI = 6.283185307179586;
    private const HALF_PI = 1.5707963267948966;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const LEFT_VC = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RIGHT_VC = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;

    // 7-segment bitmasks: bit0=A(top), bit1=B(TR), bit2=C(BR), bit3=D(bot), bit4=E(BL), bit5=F(TL), bit6=G(mid)
    private const SEG_MASK = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F];
    private const DAY_CHARS = ["S", "M", "T", "W", "T", "F", "S"];

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Fonts
    private var _fontW as Number = -1;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _tinyFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _bezel as Number = 0x0E0A08;
    private var _lcdBg as Number = 0x1A110B;
    private var _frame as Number = 0x472C1A;
    private var _segOn as Number = 0xFF8C24;
    private var _segGhost as Number = 0x2E1D12;
    private var _ink as Number = 0xFFB870;
    private var _muted as Number = 0x99623D;
    private var _aodSeg as Number = 0;
    private var _aodMuted as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showGhost as Boolean = true;
    private var _field1 as Number = 2;
    private var _field2 as Number = 3;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;
    private var _dialStyle as Number = 0;
    private var _handPoly as Array<Array<Numeric>> = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];

    // Cached state (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _is24 as Boolean = true;
    private var _isPm as Boolean = false;
    private var _h0 as Number = 1;
    private var _h1 as Number = 0;
    private var _m0 as Number = 0;
    private var _m1 as Number = 9;
    private var _s0 as Number = 0;
    private var _s1 as Number = 0;
    private var _dow as Number = 0;
    private var _dateStr as String = "22 NOV";
    private var _batPct as Number = 86;
    private var _f1Val as String = "--";
    private var _f1Lbl as String = "STEPS";
    private var _f2Val as String = "--";
    private var _f2Lbl as String = "BPM";

    // Pre-allocated 6-point beveled LCD segment polygon (zero per-frame alloc)
    private var _segPoly as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        _secAnchorMs = System.getTimer();
        _segPoly = new Array<Array<Numeric>>[6];
        for (var i = 0; i < 6; i++) { _segPoly[i] = [0.0, 0.0]; }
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
        _bezel = pal[0];
        _lcdBg = pal[1];
        _frame = pal[2];
        _segOn = pal[3];
        _segGhost = pal[4];
        _ink = pal[5];
        _muted = pal[6];
        _aodSeg = Cfg.dim(pal[7], 0.44);
        _aodMuted = Cfg.dim(pal[7], 0.28);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showGhost = Cfg.flag("ShowGhost", true);
        _field1 = Cfg.num("Field1", 2);
        _field2 = Cfg.num("Field2", 3);
        _aodContent = Cfg.num("AodContent", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _dialStyle = Cfg.num("DialStyle", 0);
        _cfgReady = true;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _valFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoMedium"], :size => (23.0 * w / 454.0).toNumber() });
        _lblFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoRegular"], :size => (13.0 * w / 454.0).toNumber() });
        _tinyFont = Graphics.getVectorFont({ :face => ["RobotoCondensedRegular", "RobotoRegular"], :size => (11.0 * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function updateCaches(ct as System.ClockTime) as Void {
        var key = ct.hour * 60 + ct.min;
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            _is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
            var h = ct.hour;
            _isPm = (h >= 12);
            if (!_is24) {
                h = h % 12;
                if (h == 0) { h = 12; }
            }
            _h0 = h / 10;
            _h1 = h % 10;
            _m0 = ct.min / 10;
            _m1 = ct.min % 10;
            var gi = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            _dow = (gi.day_of_week as Number) - 1;
            if (_dow < 0 || _dow > 6) { _dow = 0; }
            if (_showDate) {
                _dateStr = Metrics.dateLabel(_dateFormat);
            }
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            _s0 = ct.sec / 10;
            _s1 = ct.sec % 10;
            _batPct = Metrics.batteryPct();
            if (_field1 > 0) {
                var d1 = Metrics.field(_field1);
                _f1Val = d1[0]; _f1Lbl = d1[1];
            } else { _f1Val = ""; _f1Lbl = ""; }
            if (_field2 > 0) {
                var d2 = Metrics.field(_field2);
                _f2Val = d2[0]; _f2Lbl = d2[1];
            } else { _f2Val = ""; _f2Lbl = ""; }
        }
    }

    // Draws a horizontal beveled LCD segment centered at (x0..x1, y) with thickness t
    private function drawHSeg(dc as Dc, x0 as Float, x1 as Float, y as Float, t as Float, col as Number) as Void {
        var ht = t * 0.5;
        var p0 = _segPoly[0]; p0[0] = x0;      p0[1] = y;
        var p1 = _segPoly[1]; p1[0] = x0 + ht; p1[1] = y - ht;
        var p2 = _segPoly[2]; p2[0] = x1 - ht; p2[1] = y - ht;
        var p3 = _segPoly[3]; p3[0] = x1;      p3[1] = y;
        var p4 = _segPoly[4]; p4[0] = x1 - ht; p4[1] = y + ht;
        var p5 = _segPoly[5]; p5[0] = x0 + ht; p5[1] = y + ht;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_segPoly as Array<Point2D>);
    }

    // Draws a vertical beveled LCD segment centered at (x, y0..y1) with thickness t
    private function drawVSeg(dc as Dc, x as Float, y0 as Float, y1 as Float, t as Float, col as Number) as Void {
        var ht = t * 0.5;
        var p0 = _segPoly[0]; p0[0] = x;      p0[1] = y0;
        var p1 = _segPoly[1]; p1[0] = x + ht; p1[1] = y0 + ht;
        var p2 = _segPoly[2]; p2[0] = x + ht; p2[1] = y1 - ht;
        var p3 = _segPoly[3]; p3[0] = x;      p3[1] = y1;
        var p4 = _segPoly[4]; p4[0] = x - ht; p4[1] = y1 - ht;
        var p5 = _segPoly[5]; p5[0] = x - ht; p5[1] = y0 + ht;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_segPoly as Array<Point2D>);
    }

    // Draws one custom geometric 7-segment LCD digit with optional ghosted unlit segments
    private function drawDigit(dc as Dc, x as Float, y as Float, dw as Float, dh as Float,
                               t as Float, digit as Number, onCol as Number, ghostCol as Number, showGhost as Boolean) as Void {
        var mask = (digit >= 0 && digit <= 9) ? (SEG_MASK[digit] as Number) : 0;
        var g = t * 0.28;
        var halfH = dh * 0.5;
        var xL = x + t * 0.5;
        var xR = x + dw - t * 0.5;
        var yT = y + t * 0.5;
        var yM = y + halfH;
        var yB = y + dh - t * 0.5;

        // A (top), G (mid), D (bot)
        if ((mask & 0x01) != 0) { drawHSeg(dc, xL + g, xR - g, yT, t, onCol); }
        else if (showGhost)     { drawHSeg(dc, xL + g, xR - g, yT, t, ghostCol); }
        if ((mask & 0x40) != 0) { drawHSeg(dc, xL + g, xR - g, yM, t, onCol); }
        else if (showGhost)     { drawHSeg(dc, xL + g, xR - g, yM, t, ghostCol); }
        if ((mask & 0x08) != 0) { drawHSeg(dc, xL + g, xR - g, yB, t, onCol); }
        else if (showGhost)     { drawHSeg(dc, xL + g, xR - g, yB, t, ghostCol); }

        // F (TL), B (TR), E (BL), C (BR)
        if ((mask & 0x20) != 0) { drawVSeg(dc, xL, yT + g, yM - g, t, onCol); }
        else if (showGhost)     { drawVSeg(dc, xL, yT + g, yM - g, t, ghostCol); }
        if ((mask & 0x02) != 0) { drawVSeg(dc, xR, yT + g, yM - g, t, onCol); }
        else if (showGhost)     { drawVSeg(dc, xR, yT + g, yM - g, t, ghostCol); }
        if ((mask & 0x10) != 0) { drawVSeg(dc, xL, yM + g, yB - g, t, onCol); }
        else if (showGhost)     { drawVSeg(dc, xL, yM + g, yB - g, t, ghostCol); }
        if ((mask & 0x04) != 0) { drawVSeg(dc, xR, yM + g, yB - g, t, onCol); }
        else if (showGhost)     { drawVSeg(dc, xR, yM + g, yB - g, t, ghostCol); }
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

        // Matte retro quartz casing background
        dc.setColor(_ink, _bezel);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Vintage watch case markings at top & bottom bezel
        dc.setColor(_muted, CLEAR);
        dc.drawText(cx, (62 * s).toNumber(), pick(_tinyFont, Graphics.FONT_XTINY), "EMBER  ·  QUARTZ LCD", JUST);
        dc.drawText(cx, (392 * s).toNumber(), pick(_tinyFont, Graphics.FONT_XTINY), "WATER RESIST  ·  ILLUMINATOR", JUST);

        // Recessed Rectangular LCD Glass Window (x=64..390, y=94..360 — corner dist=210px <= 218px!)
        var lx = (64 * s).toNumber();
        var ly = (94 * s).toNumber();
        var lw = (326 * s).toNumber();
        var lh = (266 * s).toNumber();
        dc.setColor(_lcdBg, CLEAR);
        dc.fillRoundedRectangle(lx, ly, lw, lh, (10 * s).toNumber());
        dc.setPenWidth((3 * s).toNumber());
        dc.setColor(_frame, CLEAR);
        dc.drawRoundedRectangle(lx, ly, lw, lh, (10 * s).toNumber());
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_lcdBg, _segOn, 0.22), CLEAR);
        dc.drawRoundedRectangle(lx + (5 * s).toNumber(), ly + (5 * s).toNumber(), lw - (10 * s).toNumber(), lh - (10 * s).toNumber(), (7 * s).toNumber());

        // TOP LCD STRIP (y=102..142): 7-day weekday indicator + 24H/PM badge + segmented battery
        var fLbl = pick(_lblFont, Graphics.FONT_XTINY);
        var fTiny = pick(_tinyFont, Graphics.FONT_XTINY);
        for (var d = 0; d < 7; d++) {
            var dx = lx + (18 * s).toNumber() + d * (23 * s).toNumber();
            var dy = ly + (24 * s).toNumber();
            if (d == _dow) {
                dc.setColor(_segOn, CLEAR);
                dc.fillRoundedRectangle(dx - (9 * s).toNumber(), dy - (11 * s).toNumber(), (18 * s).toNumber(), (22 * s).toNumber(), (3 * s).toNumber());
                dc.setColor(_lcdBg, CLEAR);
            } else {
                dc.setColor(_muted, CLEAR);
            }
            dc.drawText(dx, dy, fLbl, DAY_CHARS[d] as String, JUST);
        }

        // Top-right LCD battery bars + 24H/AM/PM micro indicator + date
        var batX = lx + lw - (56 * s).toNumber();
        var batY = ly + (14 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_segOn, CLEAR);
        dc.drawRectangle(batX, batY, (40 * s).toNumber(), (14 * s).toNumber());
        dc.fillRectangle(batX + (40 * s).toNumber(), batY + (4 * s).toNumber(), (3 * s).toNumber(), (6 * s).toNumber());
        var bSegs = (_batPct + 12) / 25;
        for (var bs = 0; bs < 4; bs++) {
            if (bs < bSegs) {
                dc.fillRectangle(batX + (3 * s).toNumber() + bs * (9 * s).toNumber(), batY + (3 * s).toNumber(), (7 * s).toNumber(), (8 * s).toNumber());
            }
        }
        var modeTxt = _is24 ? "24H" : (_isPm ? "PM" : "AM");
        dc.setColor(_ink, CLEAR);
        dc.drawText(lx + lw - (14 * s).toNumber(), ly + (38 * s).toNumber(), fTiny, _showDate ? (_dateStr + "  " + modeTxt) : modeTxt, RIGHT_VC);

        // LCD divider 1
        var div1Y = ly + (50 * s).toNumber();
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(_frame, CLEAR);
        dc.drawLine(lx + (10 * s).toNumber(), div1Y, lx + lw - (10 * s).toNumber(), div1Y);

        if (_dialStyle == 0) {
            var smoothSec = ct.sec.toFloat() + (subMs.toFloat() / 1000.0);
            drawAnalogEmber(dc, cx, ly, lw, s, ct, smoothSec, subMs, false);
            return;
        }

        // CENTER HERO: Custom Vector 7-Segment Polygon Digits (HH:MM + smaller SS!)
        var dw = 46.0 * s;
        var dh = 86.0 * s;
        var st = 8.2 * s;
        var digY = (ly + 64 * s);
        var xStart = (lx + 16 * s);
        var dGap = 10.0 * s;
        var colGap = 18.0 * s;

        drawDigit(dc, xStart, digY, dw, dh, st, _h0, _segOn, _segGhost, _showGhost);
        drawDigit(dc, xStart + dw + dGap, digY, dw, dh, st, _h1, _segOn, _segGhost, _showGhost);

        // Blinking retro square LCD colon
        var colX = (xStart + (dw + dGap) * 2.0 + 3.0 * s).toNumber();
        var colOn = (subMs < 500);
        if (colOn || _showGhost) {
            dc.setColor(colOn ? _segOn : _segGhost, CLEAR);
            var sq = (7 * s).toNumber();
            dc.fillRectangle(colX, (digY + 24.0 * s).toNumber(), sq, sq);
            dc.fillRectangle(colX, (digY + 54.0 * s).toNumber(), sq, sq);
        }

        var mx0 = xStart + (dw + dGap) * 2.0 + colGap;
        drawDigit(dc, mx0, digY, dw, dh, st, _m0, _segOn, _segGhost, _showGhost);
        drawDigit(dc, mx0 + dw + dGap, digY, dw, dh, st, _m1, _segOn, _segGhost, _showGhost);

        // Smaller live ticking 7-segment SECONDS digits tucked cleanly on right!
        var sdw = 23.0 * s;
        var sdh = 44.0 * s;
        var sst = 4.6 * s;
        var sx0 = mx0 + (dw + dGap) * 2.0 + 4.0 * s;
        var sdy = digY + (dh - sdh);
        drawDigit(dc, sx0, sdy, sdw, sdh, sst, _s0, _segOn, _segGhost, _showGhost);
        drawDigit(dc, sx0 + sdw + 5.0 * s, sdy, sdw, sdh, sst, _s1, _segOn, _segGhost, _showGhost);

        // Animated 10-block retro LCD sub-second pulse cadence bar (15 fps smooth motion!)
        var cadN = 10;
        var cadW = (24 * s).toNumber();
        var cadG = (5 * s).toNumber();
        var cadTot = cadN * cadW + (cadN - 1) * cadG;
        var cadX0 = cx - cadTot / 2;
        var cadY = ly + (164 * s).toNumber();
        var activeBlk = ((subMs * cadN) / 1000) % cadN;
        for (var k = 0; k < cadN; k++) {
            var litC = (k <= activeBlk);
            dc.setColor(litC ? _segOn : _segGhost, CLEAR);
            dc.fillRectangle(cadX0 + k * (cadW + cadG), cadY, cadW, (7 * s).toNumber());
        }

        // LCD divider 2
        var div2Y = ly + (182 * s).toNumber();
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(_frame, CLEAR);
        dc.drawLine(lx + (10 * s).toNumber(), div2Y, lx + lw - (10 * s).toNumber(), div2Y);
        dc.drawLine(cx, div2Y + (8 * s).toNumber(), cx, ly + lh - (10 * s).toNumber());

        // Bottom dual LCD telemetry panels
        var fVal = pick(_valFont, Graphics.FONT_SMALL);
        if (_field1 > 0) {
            dc.setColor(_muted, CLEAR);
            dc.drawText(lx + (18 * s).toNumber(), ly + (206 * s).toNumber(), fTiny, _f1Lbl, LEFT_VC);
            dc.setColor(_segOn, CLEAR);
            dc.drawText(lx + (18 * s).toNumber(), ly + (234 * s).toNumber(), fVal, _f1Val, LEFT_VC);
        }
        if (_field2 > 0) {
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx + (16 * s).toNumber(), ly + (206 * s).toNumber(), fTiny, _f2Lbl, LEFT_VC);
            dc.setColor(_segOn, CLEAR);
            dc.drawText(cx + (16 * s).toNumber(), ly + (234 * s).toNumber(), fVal, _f2Val, LEFT_VC);
        }
    }

    private function drawBlockHand(dc as Dc, cx as Number, cy as Number, angRad as Float,
                                   len as Float, tail as Float, hw as Float, col as Number) as Void {
        var ca = Math.cos(angRad).toFloat();
        var sa = Math.sin(angRad).toFloat();
        var pxv = -sa;
        var pyv = ca;
        var bx = cx.toFloat() - ca * tail;
        var by = cy.toFloat() - sa * tail;
        var tx = cx.toFloat() + ca * len;
        var ty = cy.toFloat() + sa * len;
        var p0 = _handPoly[0]; p0[0] = bx + pxv * hw; p0[1] = by + pyv * hw;
        var p1 = _handPoly[1]; p1[0] = tx + pxv * hw; p1[1] = ty + pyv * hw;
        var p2 = _handPoly[2]; p2[0] = tx - pxv * hw; p2[1] = ty - pyv * hw;
        var p3 = _handPoly[3]; p3[0] = bx - pxv * hw; p3[1] = by - pyv * hw;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_handPoly as Array<Point2D>);
    }

    private function drawAnalogEmber(dc as Dc, cx as Number, ly as Number, lw as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float, subMs as Number, aod as Boolean) as Void {
        var acy = aod ? ((227 * s).toNumber() + ly) : (ly + 114 * s).toNumber();
        var rDial = aod ? (122.0 * s) : (56.0 * s);
        var lx = cx - lw / 2;
        var handCol = aod ? _aodSeg : _segOn;
        var ghostCol = _segGhost;

        if (!aod) {
            // Left recessed square LCD analog chamber + right compact 7-seg digital sub-window!
            var dialCx = lx + (92 * s).toNumber();
            var dialCy = ly + (120 * s).toNumber();

            // Subtle LCD glass dial ring & beveled quartz hour blocks
            dc.setPenWidth(1);
            dc.setColor(_frame, CLEAR);
            dc.drawRoundedRectangle(dialCx - (66 * s).toNumber(), dialCy - (64 * s).toNumber(), (132 * s).toNumber(), (128 * s).toNumber(), (6 * s).toNumber());
            for (var i = 0; i < 12; i++) {
                var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
                var bx = (dialCx.toFloat() + Math.cos(a).toFloat() * rDial).toNumber();
                var by = (dialCy.toFloat() + Math.sin(a).toFloat() * rDial).toNumber();
                var sz = (i % 3 == 0 ? 5 : 3) * s;
                dc.setColor((i % 3 == 0) ? _segOn : (_showGhost ? ghostCol : _muted), CLEAR);
                dc.fillRectangle((bx - sz / 2).toNumber(), (by - sz / 2).toNumber(), sz.toNumber(), sz.toNumber());
            }

            // Right LCD 7-segment sub-window: digital HH:MM/SS + blinking colon!
            var subX = cx + (10 * s).toNumber();
            var dw = 26.0 * s; var dh = 46.0 * s; var st = 4.8 * s; var gap = 6.0 * s;
            drawDigit(dc, subX.toFloat(), (ly + 66 * s), dw, dh, st, _s0, _segOn, ghostCol, _showGhost);
            drawDigit(dc, (subX + dw + gap), (ly + 66 * s), dw, dh, st, _s1, _segOn, ghostCol, _showGhost);
            dc.setColor(_muted, CLEAR);
            dc.drawText(subX + (30 * s).toNumber(), ly + (126 * s).toNumber(), pick(_tinyFont, Graphics.FONT_XTINY), "SEC", JUST);

            var fVal = pick(_valFont, Graphics.FONT_SMALL);
            var fTiny = pick(_tinyFont, Graphics.FONT_XTINY);
            if (_field1 > 0) {
                dc.setColor(_muted, CLEAR);
                dc.drawText(subX + (4 * s).toNumber(), ly + (148 * s).toNumber(), fTiny, _f1Lbl, LEFT_VC);
                dc.setColor(_segOn, CLEAR);
                dc.drawText(subX + (4 * s).toNumber(), ly + (170 * s).toNumber(), fVal, _f1Val, LEFT_VC);
            }
            if (_field2 > 0) {
                dc.setColor(_muted, CLEAR);
                dc.drawText(lx + (18 * s).toNumber(), ly + (208 * s).toNumber(), fTiny, _f2Lbl, LEFT_VC);
                dc.setColor(_segOn, CLEAR);
                dc.drawText(lx + (18 * s).toNumber(), ly + (234 * s).toNumber(), fVal, _f2Val, LEFT_VC);
            }

            // Bottom cadence bar inside right/lower LCD strip
            var cadN = 8; var cadW = (14 * s).toNumber(); var cadG = (4 * s).toNumber();
            var cadX0 = cx + (12 * s).toNumber();
            var cadY = ly + (226 * s).toNumber();
            var activeBlk = ((subMs * cadN) / 1000) % cadN;
            for (var k = 0; k < cadN; k++) {
                dc.setColor((k <= activeBlk) ? _segOn : ghostCol, CLEAR);
                dc.fillRectangle(cadX0 + k * (cadW + cadG), cadY, cadW, (7 * s).toNumber());
            }

            // LCD divider line
            var div2Y = ly + (188 * s).toNumber();
            dc.setPenWidth(2);
            dc.setColor(_frame, CLEAR);
            dc.drawLine(lx + (10 * s).toNumber(), div2Y, lx + lw - (10 * s).toNumber(), div2Y);

            // Retro blocky beveled quartz hands inside left LCD dial chamber
            var secFrac = smoothSec / 60.0;
            var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
            var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

            drawBlockHand(dc, dialCx, dialCy, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 8.0 * s, 4.2 * s, handCol);
            drawBlockHand(dc, dialCx, dialCy, minFrac * TWO_PI - HALF_PI, rDial * 0.80, 10.0 * s, 3.0 * s, _ink);
            var sAng = secFrac * TWO_PI - HALF_PI;
            dc.setPenWidth(2);
            dc.setColor(_segOn, CLEAR);
            dc.drawLine((dialCx.toFloat() - Math.cos(sAng).toFloat() * 12.0 * s).toNumber(),
                        (dialCy.toFloat() - Math.sin(sAng).toFloat() * 12.0 * s).toNumber(),
                        (dialCx.toFloat() + Math.cos(sAng).toFloat() * (rDial - 4.0 * s)).toNumber(),
                        (dialCy.toFloat() + Math.sin(sAng).toFloat() * (rDial - 4.0 * s)).toNumber());
            var cap = (4 * s).toNumber();
            dc.setColor(_segOn, CLEAR);
            dc.fillRectangle(dialCx - cap, dialCy - cap, cap * 2, cap * 2);
            return;
        }

        // Pure OLED black AOD quartz analog hands (no second hand)
        for (var q = 0; q < 4; q++) {
            var qa = q * HALF_PI;
            var bxA = (cx.toFloat() + Math.cos(qa).toFloat() * rDial).toNumber();
            var byA = (acy.toFloat() + Math.sin(qa).toFloat() * rDial).toNumber();
            dc.setColor(_aodMuted, CLEAR);
            dc.fillRectangle(bxA - 4, byA - 4, 8, 8);
        }
        var minFracA = ct.min.toFloat() / 60.0;
        var hrFracA = ((ct.hour % 12).toFloat() + minFracA) / 12.0;
        drawBlockHand(dc, cx, acy, hrFracA * TWO_PI - HALF_PI, rDial * 0.56, 12.0 * s, 5.5 * s, handCol);
        drawBlockHand(dc, cx, acy, minFracA * TWO_PI - HALF_PI, rDial * 0.82, 16.0 * s, 3.8 * s, handCol);
        dc.setColor(handCol, CLEAR);
        dc.fillRectangle(cx - 5, acy - 5, 10, 10);
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateCaches(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_dialStyle == 0) {
            drawAnalogEmber(dc, cx + dx, dy, (326 * s).toNumber(), s, ct, 0.0, 0, true);
            if (_aodContent == 0) {
                dc.setColor(_aodMuted, CLEAR);
                dc.drawText(cx + dx, cy + (72 * s).toNumber() + dy, pick(_lblFont, Graphics.FONT_XTINY), _dateStr, JUST);
            }
            return;
        }
        // Crisp dimmed custom 7-segment digits on pure OLED black!
        var dw = 48.0 * s;
        var dh = 88.0 * s;
        var st = 8.0 * s;
        var gap = 12.0 * s;
        var cGap = 24.0 * s;
        var total = dw * 4.0 + gap * 2.0 + cGap;
        var x0 = (cx + dx).toFloat() - total * 0.5;
        var y0 = (cy + dy).toFloat() - dh * 0.5 - (10.0 * s);
        drawDigit(dc, x0, y0, dw, dh, st, _h0, _aodSeg, _aodMuted, false);
        drawDigit(dc, x0 + dw + gap, y0, dw, dh, st, _h1, _aodSeg, _aodMuted, false);
        var colX = (x0 + dw * 2.0 + gap + cGap * 0.5 - 3.5 * s).toNumber();
        dc.setColor(_aodSeg, CLEAR);
        dc.fillRectangle(colX, (y0 + 24.0 * s).toNumber(), (7 * s).toNumber(), (7 * s).toNumber());
        dc.fillRectangle(colX, (y0 + 56.0 * s).toNumber(), (7 * s).toNumber(), (7 * s).toNumber());
        var mx0 = x0 + dw * 2.0 + gap + cGap;
        drawDigit(dc, mx0, y0, dw, dh, st, _m0, _aodSeg, _aodMuted, false);
        drawDigit(dc, mx0 + dw + gap, y0, dw, dh, st, _m1, _aodSeg, _aodMuted, false);
        if (_aodContent == 0) {
            dc.setColor(_aodMuted, CLEAR);
            dc.drawText(cx + dx, cy + (66 * s).toNumber() + dy, pick(_lblFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }
    }
}
