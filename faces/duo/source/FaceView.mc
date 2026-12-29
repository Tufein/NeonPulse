import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Duo: Solari airport split-flap departure board world clock (zero circular rings!).
// Features a linear 24-hour day/night timeline bar with HOME & 2nd-city pins, 4 individual hinged
// mechanical flip-flap digit tiles, a perforated boarding tear line, dual-timezone readout,
// and an animated mechanical shutter-flip seconds mini-tile.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps crisp mechanical flap motion
    private const FLIP_MS = 220;
    private const TWO_PI = 6.283185307179586;
    private const HALF_PI = 1.5707963267948966;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const LEFT_VC = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Fonts
    private var _fontW as Number = -1;
    private var _tileFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
    private var _dualFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _tinyFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x121417;
    private var _tileBot as Number = 0x1E2229;
    private var _tileTop as Number = 0x282E37;
    private var _hinge as Number = 0x0B0D10;
    private var _acc as Number = 0xFFB020;
    private var _dayCol as Number = 0xF0BE4C;
    private var _nightCol as Number = 0x2B3D6B;
    private var _ink as Number = 0xF5F2EA;
    private var _muted as Number = 0xB0B9C7;
    private var _aodWhite as Number = 0;
    private var _aodAcc as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _tzOffset as Number = 12;
    private var _tzLabel as Number = 0;
    private var _bottomField as Number = 1;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;
    private var _dialStyle as Number = 0;
    private var _handPoly as Array<Array<Numeric>> = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];

    // Cached strings (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _d0 as String = "1";
    private var _d1 as String = "0";
    private var _d2 as String = "0";
    private var _d3 as String = "9";
    private var _timeFull as String = "10:09";
    private var _ampmStr as String = "";
    private var _dateStr as String = "SUN 22 NOV";
    private var _secStr as String = "00";
    private var _dualTime as String = "09:09";
    private var _dualName as String = "UTC";
    private var _dualGmt as String = "UTC+0";
    private var _dualHrFrac as Float = 0.38;
    private var _dualIsDay as Boolean = true;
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
        _bg = pal[0];
        _tileBot = pal[1];
        _tileTop = pal[2];
        _hinge = pal[3];
        _acc = pal[4];
        _dayCol = pal[5];
        _nightCol = pal[6];
        _ink = pal[7];
        _muted = pal[8];
        _aodWhite = Cfg.dim(0xF5F2EA, 0.48);
        _aodAcc = Cfg.dim(pal[9], 0.44);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _tzOffset = Cfg.num("TzOffset", 12);
        _tzLabel = Cfg.num("TzLabel", 0);
        _bottomField = Cfg.num("BottomField", 1);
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
        _tileFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold"], :size => (74.0 * w / 454.0).toNumber() });
        _secFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold"], :size => (30.0 * w / 454.0).toNumber() });
        _dualFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold"], :size => (32.0 * w / 454.0).toNumber() });
        _lblFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (16.0 * w / 454.0).toNumber() });
        _tinyFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold", "RobotoRegular"], :size => (14.0 * w / 454.0).toNumber() });
        _aodFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (72.0 * w / 454.0).toNumber() });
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
        } else {
            _ampmStr = "";
        }
        var hs = h.format("%02d");
        var ms = ct.min.format("%02d");
        _d0 = hs.substring(0, 1) as String;
        _d1 = hs.substring(1, 2) as String;
        _d2 = ms.substring(0, 1) as String;
        _d3 = ms.substring(1, 2) as String;
        _timeFull = hs + ":" + ms;
        if (_showDate) {
            _dateStr = Metrics.dateLabel(_dateFormat);
        }
        var dt = Metrics.dualTimeInfo(_tzOffset, _tzLabel, is24);
        _dualTime = dt[0] as String;
        _dualName = dt[1] as String;
        _dualGmt = dt[2] as String;
        _dualHrFrac = dt[3] as Float;
        _dualIsDay = (_dualHrFrac >= 0.25 && _dualHrFrac < 0.75);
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

    private function drawFlapTile(dc as Dc, x as Number, y as Number, tw as Number, th as Number,
                                  s as Float, digit as String, font as FontType, inkCol as Number) as Void {
        var rad = (8 * s).toNumber();
        var midY = y + th / 2;
        // Full rounded tile base (lower half tone)
        dc.setColor(_tileBot, CLEAR);
        dc.fillRoundedRectangle(x, y, tw, th, rad);
        // Slightly lighter upper flap half
        dc.setColor(_tileTop, CLEAR);
        dc.fillRoundedRectangle(x, y, tw, th / 2 + rad / 2, rad);
        dc.fillRectangle(x, midY - rad / 2, tw, rad / 2);
        // Subtle crisp outline
        dc.setPenWidth(1);
        dc.setColor(_hinge, CLEAR);
        dc.drawRoundedRectangle(x, y, tw, th, rad);
        // Digit centered in tile
        dc.setColor(inkCol, CLEAR);
        dc.drawText(x + tw / 2, midY, font, digit, JUST);
        // Mechanical Solari horizontal split-hinge slit + side pivot notches
        dc.setColor(_hinge, CLEAR);
        dc.fillRectangle(x, midY - 1, tw, (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        dc.fillRectangle(x, midY - (5 * s).toNumber(), (4 * s).toNumber(), (10 * s).toNumber());
        dc.fillRectangle(x + tw - (4 * s).toNumber(), midY - (5 * s).toNumber(), (4 * s).toNumber(), (10 * s).toNumber());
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

        dc.setColor(_ink, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        if (_dialStyle == 0) {
            drawAnalogDuo(dc, cx, cy, s, ct, smoothSec, false);
            return;
        }

        // TOP: Linear 24-hour World Day/Night Timeline Ribbon (no circular ring!)
        if (_showDate) {
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx, (50 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _dateStr + (_ampmStr.length() > 0 ? ("  " + _ampmStr) : ""), JUST);
        }
        var barX = (92 * s).toNumber();
        var barY = (76 * s).toNumber();
        var barW = (270 * s).toNumber();
        var barH = (16 * s).toNumber();
        var qW = barW / 4;
        dc.setColor(_nightCol, CLEAR);
        dc.fillRoundedRectangle(barX, barY, barW, barH, (4 * s).toNumber());
        dc.setColor(_dayCol, CLEAR);
        dc.fillRectangle(barX + qW, barY, barW - qW * 2, barH);
        dc.setPenWidth(1);
        dc.setColor(_hinge, CLEAR);
        dc.drawRoundedRectangle(barX, barY, barW, barH, (4 * s).toNumber());

        // HOME pin (white/ink) and 2nd-city pin (accent) along linear 24h world strip
        var homeFrac = (ct.hour.toFloat() + ct.min.toFloat() / 60.0) / 24.0;
        var hx = barX + (barW.toFloat() * homeFrac).toNumber();
        var dx2 = barX + (barW.toFloat() * _dualHrFrac).toNumber();
        dc.setPenWidth((3 * s).toNumber());
        dc.setColor(_ink, CLEAR);
        dc.drawLine(hx, barY - (4 * s).toNumber(), hx, barY + barH + (4 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.drawLine(dx2, barY - (5 * s).toNumber(), dx2, barY + barH + (5 * s).toNumber());
        dc.fillCircle(dx2, barY - (7 * s).toNumber(), (3 * s).toNumber());

        dc.setColor(_muted, CLEAR);
        dc.drawText(barX, (107 * s).toNumber(), pick(_tinyFont, Graphics.FONT_XTINY), "00", JUST);
        dc.drawText(cx, (107 * s).toNumber(), pick(_tinyFont, Graphics.FONT_XTINY), "12", JUST);
        dc.drawText(barX + barW, (107 * s).toNumber(), pick(_tinyFont, Graphics.FONT_XTINY), "24", JUST);

        // CENTER HERO: 4 Mechanical Solari Split-Flap Digit Tiles
        var tw = (76 * s).toNumber();
        var th = (104 * s).toNumber();
        var ty = (128 * s).toNumber();
        var gSmall = (8 * s).toNumber();
        var gMid = (22 * s).toNumber();
        var totalW = tw * 4 + gSmall * 2 + gMid;
        var x0 = cx - totalW / 2;
        var fTile = pick(_tileFont, Graphics.FONT_NUMBER_THAI_HOT);
        drawFlapTile(dc, x0, ty, tw, th, s, _d0, fTile, _ink);
        drawFlapTile(dc, x0 + tw + gSmall, ty, tw, th, s, _d1, fTile, _ink);
        drawFlapTile(dc, x0 + tw * 2 + gSmall + gMid, ty, tw, th, s, _d2, fTile, _ink);
        drawFlapTile(dc, x0 + tw * 3 + gSmall * 2 + gMid, ty, tw, th, s, _d3, fTile, _ink);

        // Animated mechanical pulse colon between HH and MM flaps
        var blink = (subMs < 520);
        dc.setColor(blink ? _acc : Cfg.lerp(_bg, _acc, 0.28), CLEAR);
        dc.fillCircle(cx, ty + (36 * s).toNumber(), (4 * s).toNumber());
        dc.fillCircle(cx, ty + (68 * s).toNumber(), (4 * s).toNumber());

        // Perforated Boarding-Pass Tear Line + smooth seconds departure progress wire
        var tearY = (254 * s).toNumber();
        var tearL = (56 * s).toNumber();
        var tearR = (398 * s).toNumber();
        var secPx = tearL + ((tearR - tearL).toFloat() * (smoothSec / 60.0)).toNumber();
        dc.setPenWidth((2 * s).toNumber());
        for (var dx = tearL; dx < tearR; dx += (14 * s).toNumber()) {
            dc.setColor((dx <= secPx) ? _acc : Cfg.lerp(_bg, _muted, 0.35), CLEAR);
            dc.drawLine(dx, tearY, dx + (7 * s).toNumber(), tearY);
        }

        // LOWER DECK: Left = Secondary World City Boarding Card, Right = Animated Mechanical Flip Seconds Tile
        var cardY = (274 * s).toNumber();
        var cardH = (76 * s).toNumber();
        var leftX = (64 * s).toNumber();
        var leftW = (242 * s).toNumber();
        dc.setColor(_tileBot, CLEAR);
        dc.fillRoundedRectangle(leftX, cardY, leftW, cardH, (10 * s).toNumber());
        dc.setPenWidth(1);
        dc.setColor(_hinge, CLEAR);
        dc.drawRoundedRectangle(leftX, cardY, leftW, cardH, (10 * s).toNumber());

        // IATA code badge + day/night icon + offset
        var tagW = (64 * s).toNumber();
        var tagH = (26 * s).toNumber();
        dc.setColor(_acc, CLEAR);
        dc.fillRoundedRectangle(leftX + (12 * s).toNumber(), cardY + (13 * s).toNumber(), tagW, tagH, (4 * s).toNumber());
        dc.setColor(_bg, CLEAR);
        dc.drawText(leftX + (12 * s).toNumber() + tagW / 2, cardY + (26 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _dualName, JUST);

        // Day sun / Night crescent icon next to IATA badge
        var icX = leftX + (26 * s).toNumber();
        var icY = cardY + (56 * s).toNumber();
        if (_dualIsDay) {
            dc.setColor(_dayCol, CLEAR);
            dc.fillCircle(icX, icY, (6 * s).toNumber());
        } else {
            dc.setColor(_dayCol, CLEAR);
            dc.fillCircle(icX, icY, (6 * s).toNumber());
            dc.setColor(_tileBot, CLEAR);
            dc.fillCircle(icX + (3 * s).toNumber(), icY - (2 * s).toNumber(), (5 * s).toNumber());
        }
        dc.setColor(_muted, CLEAR);
        dc.drawText(leftX + (40 * s).toNumber(), icY, pick(_tinyFont, Graphics.FONT_XTINY), _dualGmt, LEFT_VC);

        // Secondary city time
        dc.setColor(_ink, CLEAR);
        dc.drawText(leftX + (176 * s).toNumber(), cardY + cardH / 2, pick(_dualFont, Graphics.FONT_MEDIUM), _dualTime, JUST);

        // Right: Animated Mechanical Split-Flap Seconds Mini-Card (with true 220ms hinge-flip shutter!)
        var sx = leftX + leftW + (12 * s).toNumber();
        var sw = (72 * s).toNumber();
        drawFlapTile(dc, sx, cardY, sw, cardH, s, _secStr, pick(_secFont, Graphics.FONT_SMALL), _acc);
        if (subMs < FLIP_MS) {
            // Animated collapsing shutter flap sweeping across the middle hinge!
            var fp = subMs.toFloat() / FLIP_MS.toFloat();
            var midS = cardY + cardH / 2;
            var flapH = ((1.0 - (fp * 2.0 - 1.0).abs()) * (cardH * 0.44)).toNumber();
            if (flapH > 2) {
                dc.setColor(Cfg.lerp(_tileTop, _hinge, 0.45), CLEAR);
                if (fp < 0.5) {
                    dc.fillRectangle(sx + 2, midS - flapH, sw - 4, flapH);
                } else {
                    dc.fillRectangle(sx + 2, midS, sw - 4, flapH);
                }
            }
        }

        // Bottom clean boarding metric
        if (_bottomField > 0) {
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx, (384 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _botLbl + "  " + _botVal, JUST);
        }
    }

    private function drawFacetHand(dc as Dc, cx as Number, cy as Number, angRad as Float,
                                   len as Float, tail as Float, hw as Float, col as Number) as Void {
        var ca = Math.cos(angRad).toFloat();
        var sa = Math.sin(angRad).toFloat();
        var pxv = -sa;
        var pyv = ca;
        var p0 = _handPoly[0]; p0[0] = cx.toFloat() - ca * tail;                p0[1] = cy.toFloat() - sa * tail;
        var p1 = _handPoly[1]; p1[0] = cx.toFloat() + ca * (len * 0.25) + pxv * hw; p1[1] = cy.toFloat() + sa * (len * 0.25) + pyv * hw;
        var p2 = _handPoly[2]; p2[0] = cx.toFloat() + ca * len;                 p2[1] = cy.toFloat() + sa * len;
        var p3 = _handPoly[3]; p3[0] = cx.toFloat() + ca * (len * 0.25) - pxv * hw; p3[1] = cy.toFloat() + sa * (len * 0.25) - pyv * hw;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_handPoly as Array<Point2D>);
    }

    private function drawAnalogDuo(dc as Dc, cx as Number, cy as Number, s as Float,
                                   ct as System.ClockTime, smoothSec as Float, aod as Boolean) as Void {
        var rBezel = 194.0 * s;
        var rInner = 166.0 * s;
        var hrCol = aod ? _aodWhite : _ink;
        var accCol = aod ? _aodAcc : _acc;

        if (!aod) {
            // Bi-color 24-hour GMT bezel ring (12=noon at top in day color, 00=midnight at bottom in navy)
            dc.setPenWidth((22 * s).toNumber());
            dc.setColor(_nightCol, CLEAR);
            dc.drawArc(cx, cy, rBezel.toNumber(), Graphics.ARC_CLOCKWISE, 0, 180);
            dc.setColor(_dayCol, CLEAR);
            dc.drawArc(cx, cy, rBezel.toNumber(), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);

            // 24-hour GMT numerals around outer bezel (00=bottom, 12=top, 06=left, 18=right)
            var fTiny = pick(_tinyFont, Graphics.FONT_XTINY);
            var hMarks = [0, 6, 12, 18];
            for (var m = 0; m < hMarks.size(); m++) {
                var hv = hMarks[m] as Number;
                var ha = ((hv.toFloat() + 12.0) / 24.0) * TWO_PI - HALF_PI;
                var hx = (cx.toFloat() + Math.cos(ha).toFloat() * rBezel).toNumber();
                var hy = (cy.toFloat() + Math.sin(ha).toFloat() * rBezel).toNumber();
                if (hv == 6 || hv == 18) {
                    dc.setColor(_tileBot, CLEAR);
                    dc.fillCircle(hx, hy, (14 * s).toNumber());
                    dc.setColor(_ink, CLEAR);
                } else if (hv == 12) {
                    dc.setColor(0x0D1117, CLEAR);
                } else {
                    dc.setColor(0xF5F7FA, CLEAR);
                }
                dc.drawText(hx, hy, fTiny, hv.format("%02d"), JUST);
            }

            // Inner 12-hour Solari index ticks
            for (var i = 0; i < 12; i++) {
                var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
                var ca = Math.cos(a).toFloat();
                var sa = Math.sin(a).toFloat();
                var tIn = rInner - ((i % 3 == 0) ? 14.0 : 8.0) * s;
                dc.setPenWidth(((i % 3 == 0 ? 4 : 2) * s).toNumber() < 1 ? 1 : ((i % 3 == 0 ? 4 : 2) * s).toNumber());
                dc.setColor(i == 0 ? _acc : _ink, CLEAR);
                dc.drawLine((cx.toFloat() + ca * tIn).toNumber(), (cy.toFloat() + sa * tIn).toNumber(),
                            (cx.toFloat() + ca * rInner).toNumber(), (cy.toFloat() + sa * rInner).toNumber());
            }

            // Upper Solari date plaque
            if (_showDate) {
                dc.setColor(_muted, CLEAR);
                dc.drawText(cx, (124 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _dateStr, JUST);
            }

            // Lower hinged Solari boarding plaque with IATA badge + second-city time + metric
            var pw = (192 * s).toNumber();
            var ph = (64 * s).toNumber();
            var px = cx - pw / 2;
            var py = (286 * s).toNumber();
            dc.setColor(_tileBot, CLEAR);
            dc.fillRoundedRectangle(px, py, pw, ph, (8 * s).toNumber());
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_hinge, CLEAR);
            dc.drawRoundedRectangle(px, py, pw, ph, (8 * s).toNumber());
            // Hinge line
            dc.fillRectangle(px, py + ph / 2, pw, 2);

            dc.setColor(_acc, CLEAR);
            dc.drawText(px + (46 * s).toNumber(), py + (16 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _dualName, JUST);
            dc.setColor(_ink, CLEAR);
            dc.drawText(px + (132 * s).toNumber(), py + (16 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _dualTime, JUST);
            if (_bottomField > 0) {
                dc.setColor(_muted, CLEAR);
                dc.drawText(cx, py + (48 * s).toNumber(), pick(_tinyFont, Graphics.FONT_XTINY), _botLbl + "  " + _botVal, JUST);
            }
        } else {
            // Minimalist AOD cardinal ticks
            for (var q = 0; q < 4; q++) {
                var qa = q * HALF_PI;
                var qc = Math.cos(qa).toFloat();
                var qs = Math.sin(qa).toFloat();
                dc.setPenWidth(2);
                dc.setColor(_aodWhite, CLEAR);
                dc.drawLine((cx.toFloat() + qc * 138.0 * s).toNumber(), (cy.toFloat() + qs * 138.0 * s).toNumber(),
                            (cx.toFloat() + qc * 150.0 * s).toNumber(), (cy.toFloat() + qs * 150.0 * s).toNumber());
            }
        }

        // GMT 24-hour arrow hand pointing to 2nd timezone on 24h day/night bezel!
        var gmtAng = ((_dualHrFrac + 0.5) * TWO_PI) - HALF_PI;
        var gc = Math.cos(gmtAng).toFloat();
        var gs = Math.sin(gmtAng).toFloat();
        var gx1 = (cx.toFloat() + gc * (aod ? 124.0 * s : 162.0 * s)).toNumber();
        var gy1 = (cy.toFloat() + gs * (aod ? 124.0 * s : 162.0 * s)).toNumber();
        dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        dc.setColor(accCol, CLEAR);
        dc.drawLine(cx, cy, gx1, gy1);
        // Hollow triangle GMT tip marker
        dc.fillCircle(gx1, gy1, (6 * s).toNumber());
        dc.setColor(aod ? 0x000000 : _bg, CLEAR);
        dc.fillCircle(gx1, gy1, (3 * s).toNumber());

        // Main local hour & minute faceted hands
        var secFrac = aod ? 0.0 : (smoothSec / 60.0);
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawFacetHand(dc, cx, cy, hrFrac * TWO_PI - HALF_PI, aod ? 88.0 * s : 96.0 * s, 16.0 * s, 7.5 * s, hrCol);
        drawFacetHand(dc, cx, cy, minFrac * TWO_PI - HALF_PI, aod ? 126.0 * s : 142.0 * s, 20.0 * s, 5.5 * s, hrCol);

        // Sweeping airport-orange seconds needle with lollipop tip
        if (!aod) {
            var sAng = secFrac * TWO_PI - HALF_PI;
            var sc = Math.cos(sAng).toFloat();
            var ss = Math.sin(sAng).toFloat();
            var sx1 = (cx.toFloat() + sc * 154.0 * s).toNumber();
            var sy1 = (cy.toFloat() + ss * 154.0 * s).toNumber();
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_acc, CLEAR);
            dc.drawLine((cx.toFloat() - sc * 28.0 * s).toNumber(), (cy.toFloat() - ss * 28.0 * s).toNumber(), sx1, sy1);
            dc.fillCircle((cx.toFloat() + sc * 124.0 * s).toNumber(), (cy.toFloat() + ss * 124.0 * s).toNumber(), (5 * s).toNumber());
            dc.setColor(_ink, CLEAR);
            dc.fillCircle((cx.toFloat() + sc * 124.0 * s).toNumber(), (cy.toFloat() + ss * 124.0 * s).toNumber(), (2.5 * s).toNumber());
        }

        dc.setColor(accCol, CLEAR);
        dc.fillCircle(cx, cy, (7 * s).toNumber());
        dc.setColor(aod ? 0x000000 : _bg, CLEAR);
        dc.fillCircle(cx, cy, (3 * s).toNumber());
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateTime(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_dialStyle == 0) {
            drawAnalogDuo(dc, cx + dx, cy + dy, s, ct, 0.0, true);
            if (_aodContent == 0) {
                dc.setColor(_aodAcc, CLEAR);
                dc.drawText(cx + dx, cy + (76 * s).toNumber() + dy, pick(_lblFont, Graphics.FONT_SMALL), _dualName + "  " + _dualTime, JUST);
            }
            return;
        }
        dc.setColor(_aodWhite, CLEAR);
        dc.drawText(cx + dx, cy - (14 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeFull, JUST);
        if (_aodContent == 0) {
            dc.setColor(_aodAcc, CLEAR);
            dc.drawText(cx + dx, cy + (46 * s).toNumber() + dy, pick(_lblFont, Graphics.FONT_SMALL), _dualName + "  " + _dualTime, JUST);
        }
    }
}
