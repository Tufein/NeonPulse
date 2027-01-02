import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;

// Layout is designed for the 454x454 round AMOLED of the Fenix 8 51mm and scales to other sizes.
// All coordinates below are in 454px units and multiplied by s.
// Angles follow Garmin's convention: 0 = 3 o'clock, counter-clockwise positive.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps sweeping analog seconds
    private const TWO_PI = 6.283185307179586;
    private const HALF_PI = 1.5707963267948966;

    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;
    private var _dialStyle as Number = 0; // 0 = Analog (v2 default), 1 = Digital
    private var _handPoly as Array<Array<Numeric>>;
    // Per-frame copy of the glow setting, read by several drawing helpers.
    private var _glow as Boolean = true;

    // Cached settings snapshot: refreshSettings() reads every Property once;
    // drawing helpers read these fields and never touch Properties per frame.
    private var _showDate as Boolean = true;
    private var _showSeconds as Boolean = true;
    private var _showUnits as Boolean = true;
    private var _widgetRing as Boolean = true;
    private var _tickStyle as Number = 0;
    private var _secStyle as Number = 0;
    private var _topStyle as Number = 0;
    private var _timeFormat as Number = 0;
    private var _dateFormat as Number = 0;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;
    private var _lowBattWarn as Boolean = true;
    private var _phoneAlert as Boolean = true;
    private var _timeBig as Boolean = false;
    private var _labelScaleIdx as Number = 1;
    private var _topScaleIdx as Number = 1;
    private var _labelScaleF as Float = 1.0;
    private var _topScaleF as Float = 1.0;
    private var _arcScaleF as Float = 1.0;
    private var _bgColor as Number = 0x000000;
    private var _colTop as Number = 0xFFFFFF;
    private var _colRight as Number = 0xFFFFFF;
    private var _colLeft1 as Number = 0xFFFFFF;
    private var _colLeft2 as Number = 0xFFFFFF;
    private var _colLeft3 as Number = 0xFFFFFF;
    private var _colBottom as Number = 0xFFFFFF;
    private var _colW1 as Number = 0xFFFFFF;
    private var _colW2 as Number = 0xFFFFFF;
    private var _colW3 as Number = 0xFFFFFF;
    private var _colTime as Number = 0xFFFFFF;
    private var _colDate as Number = 0xFFFFFF;
    private var _colTick as Number = 0xFFFFFF;
    private var _colTickHi as Number = 0xFFFFFF;
    private var _colSec as Number = 0xFFFFFF;
    private var _topField as Number = 0;
    private var _rightField as Number = 0;
    private var _bottomField as Number = 0;
    private var _gaugeFields as Array<Number>;
    private var _gaugeCols as Array<Number>;
    private var _wFields as Array<Number>;
    private var _wCols as Array<Number>;

    // Cached per-minute clock text + side-text widths + tick trig/icon buffers
    private var _clockMinKey as Number = -1;
    private var _is24 as Boolean = true;
    private var _dateStrCache as String = "";
    private var _sideKey as String = "";
    private var _sideWidths as Array<Float>;
    private var _tickCos as Array<Float>;
    private var _tickSin as Array<Float>;
    private var _iconPts3 as Array<Array<Numeric>>;
    private var _iconPts4 as Array<Array<Numeric>>;
    private var _iconPts6 as Array<Array<Numeric>>;
    private const WARN_COLOR = 0xFF3B5C;

    // Vector fonts, rebuilt when a text size setting changes.
    private var _fontKey as Number = -1;
    private var _arcFont as VectorFont? = null;    // drawRadialText needs a vector font
    private var _widValFont as VectorFont? = null;
    private var _widLblFont as VectorFont? = null;
    private var _topValFont as VectorFont? = null;
    private var _topLblFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;

    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;

    function initialize() {
        WatchFace.initialize();
        _secAnchorMs = System.getTimer();
        _handPoly = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _gaugeFields = [0, 0, 0, 0, 0, 0];
        _gaugeCols = [0, 0, 0, 0, 0, 0];
        _wFields = [0, 0, 0];
        _wCols = [0, 0, 0];
        _sideWidths = [] as Array<Float>;
        _tickCos = [] as Array<Float>;
        _tickSin = [] as Array<Float>;
        for (var ti = 0; ti < 60; ti++) {
            var ta = Math.toRadians((90 - ti * 6).toFloat());
            _tickCos.add(Math.cos(ta).toFloat());
            _tickSin.add(Math.sin(ta).toFloat());
        }
        _iconPts3 = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _iconPts4 = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _iconPts6 = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        refreshSettings();
    }

    function onShow() as Void {
        _visible = true;
        refreshSettings();
        if (!_lowPower && _dialStyle == 0) {
            startAnim();
        }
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
        if (_visible && _dialStyle == 0) {
            startAnim();
        }
        WatchUi.requestUpdate();
    }

    function onAnimTick() as Void {
        if (!_visible || _lowPower || _dialStyle != 0) {
            stopAnim();
            return;
        }
        WatchUi.requestUpdate();
    }

    private function startAnim() as Void {
        if (_timerRunning || !_visible || _lowPower || _dialStyle != 0) { return; }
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
        if (was && _animTimer != null) {
            (_animTimer as Timer.Timer).stop();
        }
    }

    public function refreshSettings() as Void {
        _dialStyle = Cfg.num("DialStyle", 0);
        _glow = Cfg.flag("Glow", true);
        _showDate = Cfg.flag("ShowDate", true);
        _showSeconds = Cfg.flag("ShowSeconds", true);
        _showUnits = Cfg.flag("ShowUnits", true);
        _widgetRing = Cfg.flag("WidgetRing", true);
        _tickStyle = Cfg.num("TickStyle", 0);
        _secStyle = Cfg.num("SecStyle", 0);
        _topStyle = Cfg.num("TopStyle", 0);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _dateFormat = Cfg.num("DateFormat", 0);
        _aodContent = Cfg.num("AodContent", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _lowBattWarn = Cfg.flag("LowBatteryWarn", true);
        _phoneAlert = Cfg.flag("PhoneAlert", true);
        _timeBig = (Cfg.num("TimeSize", 0) == 1);
        _labelScaleIdx = Cfg.num("LabelSize", 1);
        _topScaleIdx = Cfg.num("TopTextSize", 1);
        _labelScaleF = Cfg.scale("LabelSize");
        _topScaleF = Cfg.scale("TopTextSize");
        _arcScaleF = Cfg.arcScale();
        _bgColor = Cfg.background();
        _colTop = Cfg.color("TopColor");
        _colRight = Cfg.color("RightColor");
        _colLeft1 = Cfg.color("Left1Color");
        _colLeft2 = Cfg.color("Left2Color");
        _colLeft3 = Cfg.color("Left3Color");
        _colBottom = Cfg.color("BottomColor");
        _colW1 = Cfg.color("W1Color");
        _colW2 = Cfg.color("W2Color");
        _colW3 = Cfg.color("W3Color");
        _colTime = Cfg.color("TimeColor");
        _colDate = Cfg.dateTint(Cfg.color("DateColor"));
        _colTick = Cfg.color("TickColor");
        _colTickHi = Cfg.dim(Cfg.lerp(_colTick, 0xFFFFFF, 0.30), 0.85);
        _colSec = Cfg.color("SecColor");
        _topField = Cfg.num("TopField", 0);
        _rightField = Cfg.num("RightField", 0);
        _bottomField = Cfg.num("BottomField", 0);
        _gaugeFields = [_topField, _rightField, Cfg.num("Left1Field", 0), Cfg.num("Left2Field", 0), Cfg.num("Left3Field", 0), _bottomField];
        _gaugeCols = [_colTop, _colRight, _colLeft1, _colLeft2, _colLeft3, _colBottom];
        _wFields = [Cfg.num("W1Field", 0), Cfg.num("W2Field", 0), Cfg.num("W3Field", 0)];
        _wCols = [_colW1, _colW2, _colW3];
        _clockMinKey = -1;
        _sideKey = "";
        if (_dialStyle == 0 && _visible && !_lowPower) {
            startAnim();
        } else {
            stopAnim();
        }
    }

    // ---- fonts -------------------------------------------------------------

    private function loadFonts(w as Number) as Void {
        var key = w * 100 + _labelScaleIdx * 10 + _topScaleIdx;
        if (key == _fontKey) { return; }
        _fontKey = key;
        if (!(Graphics has :getVectorFont)) { return; }
        var ls = _labelScaleF;
        var wls = (ls > 1.0) ? 1.0 : ls;
        var lblSize = (ls > 1.0) ? 17.0 : (17.5 * wls);
        var ts = _topScaleF;
        _arcFont = vfont(true, 20 * ls, w);
        _widValFont = vfont(true, 25 * ls, w);
        _widLblFont = vfont(true, lblSize, w);
        _dateFont = vfont(true, 24 * ls, w);
        _topValFont = vfont(true, 34 * ts, w);
        _topLblFont = vfont(true, 18 * ts, w);
    }

    // Roboto Condensed vector font; size is in pixels on the 454px screen.
    private function vfont(bold as Boolean, size as Float, w as Number) as VectorFont? {
        var faces = bold ? ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"]
                         : ["RobotoCondensedRegular", "RobotoCondensedBold", "RobotoRegular"];
        return Graphics.getVectorFont({ :face => faces, :size => (size * w / 454).toNumber() });
    }

    // Vector font when available, otherwise the given system font.
    private function pick(v as VectorFont?, fallback as FontType) as FontType {
        return (v != null) ? v : fallback;
    }

    // ---- main face ---------------------------------------------------------

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var cx = w / 2;
        var cy = dc.getHeight() / 2;
        var s = w / 454.0;
        loadFonts(w);
        Metrics.beginRefresh();

        var ct = System.getClockTime();
        var minKey = ct.hour * 60 + ct.min;
        if (minKey != _clockMinKey) {
            _clockMinKey = minKey;
            _is24 = (_timeFormat == 0) ? Metrics.is24Hour() : (_timeFormat == 2);
            if (_showDate) { _dateStrCache = buildDateString(); }
        }

        if (_lowPower) {
            stopAnim();
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
            dc.clear();
            if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
            drawLowPower(dc, cx, cy, s);
            return;
        }
        if (_dialStyle == 0) {
            if (_visible && !_timerRunning) { startAnim(); }
        } else {
            stopAnim();
        }
        dc.setColor(Graphics.COLOR_WHITE, _bgColor);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        var nowMs = System.getTimer();
        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0 || subMs > 1200) { subMs = 0; }
        var smoothSec = ct.sec.toFloat() + (subMs.toFloat() / 1000.0);

        drawTicks(dc, cx, cy, s, ct.sec);

        var aw = _arcScaleF;
        if (_topStyle != 1) { gauge(dc, cx, cy, s, _gaugeFields[0], _gaugeCols[0], 200, 135, 90, true, 10 * aw); }
        gauge(dc, cx, cy, s, _gaugeFields[1], _gaugeCols[1], 200, -30, 60, false, 10 * aw);
        gauge(dc, cx, cy, s, _gaugeFields[2], _gaugeCols[2], 200, 210, 60, true, 8 * aw);
        gauge(dc, cx, cy, s, _gaugeFields[3], _gaugeCols[3], 186, 210, 60, true, 8 * aw);
        gauge(dc, cx, cy, s, _gaugeFields[4], _gaugeCols[4], 172, 210, 60, true, 8 * aw);
        gauge(dc, cx, cy, s, _gaugeFields[5], _gaugeCols[5], 200, 220, 100, false, 10 * aw);

        if (_topStyle != 2) { drawTopText(dc, cx, s); }
        if (Metrics.charging()) {
            drawChargeBadge(dc, cx, (50 * s).toNumber(), s);
        } else if (_phoneAlert && !Metrics.phoneConnected()) {
            drawPhoneBadge(dc, cx, (50 * s).toNumber(), s);
        }
        drawSideText(dc, cx, cy, s);

        if (_dialStyle == 0) {
            // Draw inner analog ring & ticks BEFORE lower widgets so widgets sit cleanly on top
            if (_showDate) {
                dc.setColor(_colDate, CLEAR);
                dc.drawText(cx, (148 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStrCache, JUST);
            }
            drawAnalogRing(dc, cx, cy, s);
            var wyA = cy + (82 * s).toNumber();
            var wrA = (41 * s).toNumber();
            var wdxA = (94 * s).toNumber();
            drawWidget(dc, cx - wdxA, wyA, wrA, s, 0);
            drawWidget(dc, cx, wyA, wrA, s, 1);
            drawWidget(dc, cx + wdxA, wyA, wrA, s, 2);

            drawAnalogHands(dc, cx, cy, s, ct, smoothSec, false);
        } else {
            if (_showDate) {
                dc.setColor(_colDate, CLEAR);
                dc.drawText(cx, (138 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStrCache, JUST);
            }
            drawTime(dc, cx, cy, s, ct, _colTime,
                _timeBig ? Graphics.FONT_NUMBER_MEDIUM : Graphics.FONT_NUMBER_MILD, 0, 0);

            var wy = cy + (88 * s).toNumber();
            var wr = (46 * s).toNumber();
            var wdx = (104 * s).toNumber();
            drawWidget(dc, cx - wdx, wy, wr, s, 0);
            drawWidget(dc, cx, wy, wr, s, 1);
            drawWidget(dc, cx + wdx, wy, wr, s, 2);
        }
    }

    private function drawSkeletonHand(dc as Dc, cx as Number, cy as Number, angRad as Float,
                                      len as Float, tail as Float, hwBase as Float, hwTip as Float,
                                      col as Number, innerCol as Number, glow as Boolean) as Void {
        var ca = Math.cos(angRad).toFloat();
        var sa = Math.sin(angRad).toFloat();
        var pxv = -sa;
        var pyv = ca;
        var bx = cx.toFloat() - ca * tail;
        var by = cy.toFloat() - sa * tail;
        var tx = cx.toFloat() + ca * len;
        var ty = cy.toFloat() + sa * len;
        var p0 = _handPoly[0]; p0[0] = bx + pxv * hwBase; p0[1] = by + pyv * hwBase;
        var p1 = _handPoly[1]; p1[0] = tx + pxv * hwTip;  p1[1] = ty + pyv * hwTip;
        var p2 = _handPoly[2]; p2[0] = tx - pxv * hwTip;  p2[1] = ty - pyv * hwTip;
        var p3 = _handPoly[3]; p3[0] = bx - pxv * hwBase; p3[1] = by - pyv * hwBase;
        if (glow) {
            dc.setPenWidth(8);
            dc.setColor(Cfg.dim(col, 0.16), CLEAR);
            dc.drawLine(bx.toNumber(), by.toNumber(), tx.toNumber(), ty.toNumber());
        }
        if (!glow) {
            // crisp dark outline pass keeps the hand readable over busy arcs
            dc.setPenWidth((hwBase + 2.0).toNumber() < 3 ? 3 : (hwBase + 2.0).toNumber());
            dc.setColor(0x000000, CLEAR);
            dc.drawLine(bx.toNumber(), by.toNumber(), tx.toNumber(), ty.toNumber());
        }
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_handPoly as Array<Point2D>);
        // Luminous skeleton slot along mid-shaft
        var s0x = (cx.toFloat() + ca * (len * 0.22)).toNumber();
        var s0y = (cy.toFloat() + sa * (len * 0.22)).toNumber();
        var s1x = (cx.toFloat() + ca * (len * 0.78)).toNumber();
        var s1y = (cy.toFloat() + sa * (len * 0.78)).toNumber();
        dc.setPenWidth((hwBase * 0.65).toNumber() < 2 ? 2 : (hwBase * 0.65).toNumber());
        dc.setColor(innerCol, CLEAR);
        dc.drawLine(s0x, s0y, s1x, s1y);
    }

    private function drawAnalogRing(dc as Dc, cx as Number, cy as Number, s as Float) as Void {
        var timeCol = _colTime;
        dc.setPenWidth(1);
        dc.setColor(Cfg.dim(_colTick, 0.70), CLEAR);
        dc.drawCircle(cx, cy, (148 * s).toNumber());
        for (var h = 0; h < 12; h++) {
            if (h == 0 && _topStyle != 2) { continue; } // keep top battery readout clear
            var ca = _tickCos[h * 5];
            var sa = _tickSin[h * 5];
            var hIn = (h % 3 == 0 ? 128.0 : 137.0) * s;
            var hOut = 148.0 * s;
            dc.setPenWidth(((h % 3 == 0 ? 3 : 2) * s).toNumber() < 1 ? 1 : ((h % 3 == 0 ? 3 : 2) * s).toNumber());
            dc.setColor(h % 3 == 0 ? Cfg.dim(timeCol, 0.90) : Cfg.dim(_colTick, 0.85), CLEAR);
            dc.drawLine(
                (cx.toFloat() + ca * hIn).toNumber(),
                (cy.toFloat() - sa * hIn).toNumber(),
                (cx.toFloat() + ca * hOut).toNumber(),
                (cy.toFloat() - sa * hOut).toNumber()
            );
        }
    }

    private function drawAnalogHands(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float, aod as Boolean) as Void {
        var bgCol = aod ? 0x000000 : _bgColor;
        var timeCol = aod ? Cfg.dim(_colTime, 0.55) : _colTime;
        var topCol = aod ? Cfg.dim(_colTop, 0.45) : _colTop;
        var secCol = _colSec;
        var doGlow = _glow && !aod;

        var secFrac = aod ? 0.0 : (smoothSec / 60.0);
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawSkeletonHand(dc, cx, cy, hrFrac * TWO_PI - HALF_PI, 88.0 * s, 18.0 * s, 7.0 * s, 2.5 * s, timeCol, bgCol, doGlow);
        drawSkeletonHand(dc, cx, cy, minFrac * TWO_PI - HALF_PI, 128.0 * s, 22.0 * s, 5.2 * s, 1.8 * s, aod ? timeCol : topCol, bgCol, doGlow);

        if (!aod && _showSeconds) {
            var sAng = secFrac * TWO_PI - HALF_PI;
            var sc = Math.cos(sAng).toFloat();
            var ss = Math.sin(sAng).toFloat();
            var sx0 = (cx.toFloat() - sc * 28.0 * s).toNumber();
            var sy0 = (cy.toFloat() - ss * 28.0 * s).toNumber();
            var sx1 = (cx.toFloat() + sc * 140.0 * s).toNumber();
            var sy1 = (cy.toFloat() + ss * 140.0 * s).toNumber();
            if (doGlow) {
                dc.setPenWidth((6 * s).toNumber() < 3 ? 3 : (6 * s).toNumber());
                dc.setColor(Cfg.dim(secCol, 0.20), CLEAR);
                dc.drawLine(sx0, sy0, sx1, sy1);
            }
            dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
            dc.setColor(secCol, CLEAR);
            dc.drawLine(sx0, sy0, sx1, sy1);
            if (_secStyle == 1) {
                if (doGlow) {
                    dc.setColor(Cfg.dim(secCol, 0.28), CLEAR);
                    dc.fillCircle(sx1, sy1, (8 * s).toNumber());
                }
                dc.setColor(secCol, CLEAR);
                dc.fillCircle(sx1, sy1, (4 * s).toNumber());
            }
        }

        // Hub cap
        dc.setColor(aod ? Cfg.dim(topCol, 0.7) : topCol, CLEAR);
        dc.fillCircle(cx, cy, (7 * s).toNumber());
        dc.setColor(bgCol, CLEAR);
        dc.fillCircle(cx, cy, (3 * s).toNumber());
    }

    // ---- drawing helpers -----------------------------------------------------

    private function norm(a as Number) as Number {
        return ((a % 360) + 360) % 360;
    }

    private function px(cx as Number, deg as Float, r as Float) as Float {
        return (cx + Math.cos(Math.toRadians(deg)) * r).toFloat();
    }

    private function py(cy as Number, deg as Float, r as Float) as Float {
        return (cy - Math.sin(Math.toRadians(deg)) * r).toFloat();
    }

    private function lowBattery() as Boolean {
        return _lowBattWarn && !Metrics.charging() && Metrics.batteryPct() <= 20;
    }

    // Slot color, switched to the warning red while the battery is low.
    private function fieldColVal(col as Number, isBattery as Boolean) as Number {
        if (isBattery && lowBattery()) { return WARN_COLOR; }
        return col;
    }

    // Wide dim underlay that reads as a neon glow on the AMOLED panel.
    private function glowArc(dc as Dc, cx as Number, cy as Number, r as Number, startDeg as Number,
                             endDeg as Number, attr as Graphics.ArcDirection, pen as Number, col as Number) as Void {
        dc.setPenWidth((pen * 2.2).toNumber());
        dc.setColor(Cfg.dim(col, 0.12), CLEAR);
        dc.drawArc(cx, cy, r, attr, norm(startDeg), norm(endDeg));
        var cap = pen * 1.15;
        dc.fillCircle(px(cx, startDeg.toFloat(), r.toFloat()), py(cy, startDeg.toFloat(), r.toFloat()), cap);
        dc.fillCircle(px(cx, endDeg.toFloat(), r.toFloat()), py(cy, endDeg.toFloat(), r.toFloat()), cap);
    }

    // Arc with rounded ends: dim full-length track, bright fill for the metric's fraction.
    private function arcRounded(dc as Dc, cx as Number, cy as Number, r as Number, startDeg as Number,
                                span as Number, cw as Boolean, pen as Number, col as Number, frac as Float) as Void {
        var attr = cw ? Graphics.ARC_CLOCKWISE : Graphics.ARC_COUNTER_CLOCKWISE;
        var dir = cw ? -1 : 1;
        var endDeg = startDeg + dir * span;
        var cap = pen / 2.0;

        if (_glow) { glowArc(dc, cx, cy, r, startDeg, endDeg, attr, pen, col); }

        dc.setPenWidth(pen);
        dc.setColor(Cfg.dim(col, 0.2), CLEAR);
        dc.drawArc(cx, cy, r, attr, norm(startDeg), norm(endDeg));
        dc.fillCircle(px(cx, startDeg.toFloat(), r.toFloat()), py(cy, startDeg.toFloat(), r.toFloat()), cap);
        dc.fillCircle(px(cx, endDeg.toFloat(), r.toFloat()), py(cy, endDeg.toFloat(), r.toFloat()), cap);

        if (frac > 0.01) {
            var fillEnd = startDeg + dir * span * frac;
            dc.setColor(Cfg.lerp(col, 0xFFFFFF, 0.12), CLEAR);
            if (span * frac >= 1.0) {
                dc.drawArc(cx, cy, r, attr, norm(startDeg), norm(fillEnd.toNumber()));
            }
            dc.fillCircle(px(cx, startDeg.toFloat(), r.toFloat()), py(cy, startDeg.toFloat(), r.toFloat()), cap);
            dc.fillCircle(px(cx, fillEnd.toFloat(), r.toFloat()), py(cy, fillEnd.toFloat(), r.toFloat()), cap);
        }
    }

    private function gauge(dc as Dc, cx as Number, cy as Number, s as Float, fieldId as Number, col as Number,
                           radius as Number, startDeg as Number, span as Number,
                           cw as Boolean, pen as Float) as Void {
        if (fieldId == 0) { return; }
        var m = Metrics.get(fieldId);
        var p = (pen * s).toNumber();
        if (p < 2) { p = 2; }
        arcRounded(dc, cx, cy, (radius * s).toNumber(), startDeg, span, cw, p,
            fieldColVal(col, fieldId == 1), m[0] as Float);
    }

    private function drawTicks(dc as Dc, cx as Number, cy as Number, s as Float, sec as Number) as Void {
        var style = _tickStyle; // 0 all minutes, 1 hours only, 2 none
        var tick = _colTickHi;
        var showSec = _showSeconds;
        var outer = 226 * s;
        for (var i = 0; i < 60; i++) {
            var hour = (i % 5 == 0);
            if (style == 2 || (style == 1 && !hour)) { continue; }
            if (showSec && i == sec) { continue; } // the seconds marker replaces this tick
            var inner = (hour ? 212 : 219) * s;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            dc.setColor(hour ? tick : Cfg.dim(tick, 0.85), CLEAR);
            dc.setPenWidth(((hour ? 4 : 3) * s).toNumber());
            dc.drawLine((cx.toFloat() + ca * inner).toNumber(), (cy.toFloat() - sa * inner).toNumber(),
                        (cx.toFloat() + ca * outer).toNumber(), (cy.toFloat() - sa * outer).toNumber());
        }
        if (showSec) {
            var caS = _tickCos[sec];
            var saS = _tickSin[sec];
            var col = _colSec;
            var sr = 219 * s;
            dc.setColor(col, CLEAR);
            if (_secStyle == 1) { // pulse dot
                if (_glow) {
                    dc.setColor(Cfg.dim(col, 0.25), CLEAR);
                    dc.fillCircle((cx.toFloat() + caS * sr).toNumber(), (cy.toFloat() - saS * sr).toNumber(), 9 * s);
                    dc.setColor(col, CLEAR);
                }
                dc.fillCircle((cx.toFloat() + caS * sr).toNumber(), (cy.toFloat() - saS * sr).toNumber(), 5 * s);
            } else {
                dc.setPenWidth((5 * s).toNumber());
                dc.drawLine((cx.toFloat() + caS * 207 * s).toNumber(), (cy.toFloat() - saS * 207 * s).toNumber(),
                            (cx.toFloat() + caS * outer).toNumber(), (cy.toFloat() - saS * outer).toNumber());
            }
        }
    }

    // Text bent along the circle, falling back to plain text if unsupported.
    private function radial(dc as Dc, cx as Number, cy as Number, text as String,
                            angle as Number, radius as Number, cw as Boolean) as Void {
        var vf = _arcFont;
        if (vf != null && (dc has :drawRadialText)) {
            dc.drawRadialText(cx, cy, vf, text, Graphics.TEXT_JUSTIFY_CENTER, angle, radius,
                cw ? Graphics.RADIAL_TEXT_DIRECTION_CLOCKWISE : Graphics.RADIAL_TEXT_DIRECTION_COUNTER_CLOCKWISE);
        } else {
            var a = angle.toFloat();
            dc.drawText(px(cx, a, radius.toFloat()), py(cy, a, radius.toFloat()), Graphics.FONT_XTINY, text, JUST);
        }
    }

    // Value of the top arc (battery by default) with its unit/status underneath.
    private function drawTopText(dc as Dc, cx as Number, s as Float) as Void {
        var id = _topField;
        if (id == 0) { return; }
        var m = Metrics.get(id);
        var col = fieldColVal(_colTop, id == 1);
        var ts = _topScaleF;
        var units = _showUnits;
        var vy = units ? 82 : 88;
        dc.setColor(col, CLEAR);
        dc.drawText(cx, (vy * s).toNumber(), pick(_topValFont, Graphics.FONT_TINY), m[1] as String, JUST);
        if (units) {
            dc.setColor(Cfg.labelTint(col), CLEAR);
            dc.drawText(cx, ((82 + 24 * ts) * s).toNumber(), pick(_topLblFont, Graphics.FONT_XTINY), m[2] as String, JUST);
        }
    }

    // Small circle with a lightning bolt, shown at 12 o'clock while charging.
    private function drawChargeBadge(dc as Dc, x as Number, y as Number, s as Float) as Void {
        var col = _colTop;
        var r = 13 * s;
        dc.setColor(Cfg.dim(col, 0.25), CLEAR);
        dc.fillCircle(x, y, r);
        dc.setColor(col, CLEAR);
        dc.setPenWidth((2 * s).toNumber());
        dc.drawCircle(x, y, r);
        drawIcon(dc, 6, x, y, 8 * s);
    }

    // Small circle with a slashed handset, shown at 12 o'clock when the phone is away.
    private function drawPhoneBadge(dc as Dc, x as Number, y as Number, s as Float) as Void {
        var col = _colTop;
        var r = 13 * s;
        dc.setColor(Cfg.dim(col, 0.25), CLEAR);
        dc.fillCircle(x, y, r);
        dc.setColor(col, CLEAR);
        dc.setPenWidth((2 * s).toNumber());
        dc.drawCircle(x, y, r);
        drawIcon(dc, 10, x, y, 8 * s);
    }

    private function drawSideText(dc as Dc, cx as Number, cy as Number, s as Float) as Void {
        var units = _showUnits;
        // Right: value + unit running downward.
        var id = _rightField;
        if (id != 0) {
            var m = Metrics.get(id);
            dc.setColor(fieldColVal(_colRight, id == 1), CLEAR);
            radial(dc, cx, cy, units ? (m[1] as String) + " " + (m[2] as String) : (m[1] as String), 0, (170 * s).toNumber(), true);
        }
        // Left: up to three values in a row along the rim (outer arc lowest), each in its
        // arc color. Spaced by their real widths and centered at 168 deg so they stay clear
        // of the date above and the widget row below. Widths cached per text set (RC-7).
        var texts = [] as Array<String>;
        var cols = [] as Array<Number>;
        for (var i = 0; i < 3; i++) {
            var lid = _gaugeFields[2 + i];
            if (lid == 0) { continue; }
            texts.add(Metrics.get(lid)[1] as String);
            cols.add(fieldColVal(_gaugeCols[2 + i], lid == 1));
        }
        if (texts.size() > 0) {
            var lr = (157 * s).toNumber();
            var wf = pick(_arcFont, Graphics.FONT_XTINY);
            var gap = 12 * s;
            var sideKey = "";
            for (var ti = 0; ti < texts.size(); ti++) { sideKey += texts[ti] + "|"; }
            var widths = _sideWidths;
            var total = gap * (texts.size() - 1);
            if (sideKey.equals(_sideKey) && widths.size() == texts.size()) {
                for (var wi = 0; wi < texts.size(); wi++) { total += widths[wi]; }
            } else {
                widths = [] as Array<Float>;
                for (var j = 0; j < texts.size(); j++) {
                    var tw = dc.getTextWidthInPixels(texts[j], wf).toFloat();
                    widths.add(tw);
                    total += tw;
                }
                _sideWidths = widths;
                _sideKey = sideKey;
            }
            var degPerPx = 180.0 / (Math.PI * lr);
            var a = 168.0 + total * degPerPx / 2.0; // clockwise text runs from high to low angle
            for (var k = 0; k < texts.size(); k++) {
                var half = widths[k] * degPerPx / 2.0;
                dc.setColor(cols[k], CLEAR);
                radial(dc, cx, cy, texts[k], (a - half).toNumber(), lr, true);
                a -= 2.0 * half + gap * degPerPx;
            }
        }
        // Bottom: unit + value reading left to right.
        var bid = _bottomField;
        if (bid != 0) {
            var bm = Metrics.get(bid);
            dc.setColor(fieldColVal(_colBottom, bid == 1), CLEAR);
            radial(dc, cx, cy, units ? (bm[2] as String) + "  " + (bm[1] as String) : (bm[1] as String), 270, (170 * s).toNumber(), false);
        }
    }

    private function buildDateString() as String {
        var fmt = _dateFormat; // 0 "SUN 1 NOV", 1 "1 NOV", 2 "01/11"
        if (fmt == 2) {
            var n = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            return (n.day as Number).format("%02d") + "/" + (n.month as Number).format("%02d");
        }
        var i = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        if (fmt == 1) {
            return (i.day + " " + i.month).toUpper();
        }
        return (i.day_of_week + " " + i.day + " " + i.month).toUpper();
    }

    private function drawTime(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime, color as Number,
                              font as FontType, dx as Number, dy as Number) as Void {
        var t = ct;
        var h = t.hour;
        if (!_is24) {
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        dc.setColor(color, CLEAR);
        dc.drawText(cx + dx, cy - (20 * s).toNumber() + dy, font,
            h.format("%d") + ":" + t.min.format("%02d"), JUST);
    }

    // Round widget: progress ring (or plain ring), small icon, value and label.
    private function drawWidget(dc as Dc, x as Number, y as Number, r as Number, s as Float, idx as Number) as Void {
        var id = _wFields[idx];
        if (id == 0) { return; }
        var col = fieldColVal(_wCols[idx], id == 2); // widget 2 is battery
        var wd = Metrics.widget(id);
        var frac = wd[2] as Float;
        var pen = (4 * s).toNumber();

        if (_widgetRing) {
            if (_glow) {
                dc.setPenWidth((pen * 2.6).toNumber());
                dc.setColor(Cfg.dim(col, 0.14), CLEAR);
                dc.drawCircle(x, y, r);
            }
            dc.setPenWidth(pen);
            if (frac < 0.0) {
                dc.setColor(Cfg.dim(col, 0.55), CLEAR);
                dc.drawCircle(x, y, r);
            } else {
                dc.setColor(Cfg.dim(col, 0.2), CLEAR);
                dc.drawCircle(x, y, r);
                if (frac > 0.01) {
                    arcRounded(dc, x, y, r, 90, (360 * frac).toNumber(), true, pen, col, 1.0);
                }
            }
        }
        var units = _showUnits;
        var ls = _labelScaleF;
        var wls = (ls > 1.0) ? 1.0 : ls; // keep ring text inside the fixed 41px widget circle
        var tiny = (r < 43 * s);
        var iconY = tiny ? (16 + 5 * wls) : (18 + 6 * wls);
        var iconH = tiny ? ((wls > 1.1 ? 5.0 : 5.5) * s) : ((wls > 1.1 ? 6.0 : 6.8) * s);
        var valY = units ? (tiny ? 0 : -1) : 6;
        var lblY = tiny ? (7 + 12 * wls) : (9 + 12 * wls);
        drawIconColored(dc, id, x, y - (iconY * s).toNumber(), iconH, col);
        dc.setColor(col, CLEAR);
        dc.drawText(x, y + (valY * s).toNumber(), pick(_widValFont, Graphics.FONT_XTINY), wd[0] as String, JUST);
        if (units) {
            dc.setColor(Cfg.labelTint(col), CLEAR);
            dc.drawText(x, y + (lblY * s).toNumber(), pick(_widLblFont, Graphics.FONT_XTINY), wd[1] as String, JUST);
        }
    }

    private function drawIconColored(dc as Dc, id as Number, x as Number, y as Number, h as Float, col as Number) as Void {
        dc.setColor(col, CLEAR);
        drawIcon(dc, id, x, y, h);
    }

    // Tiny line-art icons, h = half height. ids follow the widget list.
    private function drawIcon(dc as Dc, id as Number, x as Number, y as Number, h as Float) as Void {
        var pw = (h / 3.5).toNumber();
        if (pw < 1) { pw = 1; }
        dc.setPenWidth(pw);
        if (id == 1) { // thermometer
            dc.drawRoundedRectangle(x - h * 0.3, y - h, h * 0.6, h * 1.3, h * 0.3);
            dc.fillCircle(x, y + h * 0.55, h * 0.45);
        } else if (id == 2) { // battery
            dc.drawRectangle(x - h, y - h * 0.5, h * 1.8, h);
            dc.fillRectangle(x + h * 0.8, y - h * 0.25, h * 0.3, h * 0.5);
            dc.fillRectangle(x - h * 0.75, y - h * 0.28, h * 1.1, h * 0.56);
        } else if (id == 3) { // heart
            dc.fillCircle(x - h * 0.45, y - h * 0.25, h * 0.5);
            dc.fillCircle(x + h * 0.45, y - h * 0.25, h * 0.5);
            var hp = _iconPts3;
            hp[0][0] = x - h * 0.93; hp[0][1] = y - h * 0.05;
            hp[1][0] = x + h * 0.93; hp[1][1] = y - h * 0.05;
            hp[2][0] = x; hp[2][1] = y + h;
            dc.fillPolygon(hp as Array<Point2D>);
        } else if (id == 4) { // steps: two footprints
            dc.fillEllipse(x - h * 0.4, y - h * 0.15, h * 0.3, h * 0.55);
            dc.fillEllipse(x + h * 0.4, y + h * 0.15, h * 0.3, h * 0.55);
        } else if (id == 5) { // calories: flame
            dc.fillCircle(x, y + h * 0.35, h * 0.6);
            var fp = _iconPts3;
            fp[0][0] = x - h * 0.58; fp[0][1] = y + h * 0.25;
            fp[1][0] = x + h * 0.58; fp[1][1] = y + h * 0.25;
            fp[2][0] = x + h * 0.1; fp[2][1] = y - h;
            dc.fillPolygon(fp as Array<Point2D>);
        } else if (id == 6) { // body battery / charging: lightning bolt
            var bp = _iconPts6;
            bp[0][0] = x + h * 0.2; bp[0][1] = y - h;
            bp[1][0] = x - h * 0.6; bp[1][1] = y + h * 0.15;
            bp[2][0] = x - h * 0.05; bp[2][1] = y + h * 0.15;
            bp[3][0] = x - h * 0.2; bp[3][1] = y + h;
            bp[4][0] = x + h * 0.6; bp[4][1] = y - h * 0.15;
            bp[5][0] = x + h * 0.05; bp[5][1] = y - h * 0.15;
            dc.fillPolygon(bp as Array<Point2D>);
        } else if (id == 7) { // floors: stairs
            var st = h * 0.66;
            dc.fillRectangle(x - h, y + h - st, st, st);
            dc.fillRectangle(x - h + st, y + h - 2 * st, st, 2 * st);
            dc.fillRectangle(x - h + 2 * st, y - h, st, 3 * st);
        } else if (id == 8) { // notifications: bell
            var blp = _iconPts4;
            blp[0][0] = x - h * 0.55; blp[0][1] = y + h * 0.5;
            blp[1][0] = x + h * 0.55; blp[1][1] = y + h * 0.5;
            blp[2][0] = x + h * 0.45; blp[2][1] = y - h * 0.4;
            blp[3][0] = x - h * 0.45; blp[3][1] = y - h * 0.4;
            dc.fillPolygon(blp as Array<Point2D>);
            dc.fillCircle(x, y - h * 0.4, h * 0.45);
            dc.fillRectangle(x - h * 0.85, y + h * 0.45, h * 1.7, h * 0.2);
            dc.fillCircle(x, y + h * 0.85, h * 0.2);
        } else if (id == 9) { // stress: zig-zag line
            dc.drawLine(x - h, y, x - h * 0.5, y);
            dc.drawLine(x - h * 0.5, y, x - h * 0.2, y - h * 0.8);
            dc.drawLine(x - h * 0.2, y - h * 0.8, x + h * 0.2, y + h * 0.8);
            dc.drawLine(x + h * 0.2, y + h * 0.8, x + h * 0.5, y);
            dc.drawLine(x + h * 0.5, y, x + h, y);
        } else if (id == 10) { // phone: handset with a slash
            dc.drawRoundedRectangle(x - h * 0.45, y - h * 0.9, h * 0.9, h * 1.8, h * 0.25);
            dc.drawLine(x - h * 0.9, y + h * 0.9, x + h * 0.9, y - h * 0.9);
        }
    }

    // Always-on display: black background, dimmed hands (analog) or time (digital),
    // shifted each minute to limit AMOLED burn-in.
    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float) as Void {
        var ct = System.getClockTime();
        var m = ct.min;
        var dx = 0;
        var dy = 0;
        if (_burnInShift) {
            dx = (((m % 5) - 2) * 4 * s).toNumber();
            dy = ((((m / 5) % 5) - 2) * 4 * s).toNumber();
        }
        var aod = _aodContent; // 0 time/date/battery, 1 time/battery, 2 time only
        if (_dialStyle == 0) {
            var acx = cx + dx;
            var acy = cy + dy;
            // Subtle dimmed cardinal ticks in AOD
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(Cfg.dim(_colTick, 0.35), CLEAR);
            for (var q = 0; q < 4; q++) {
                var qa = q * HALF_PI;
                var qc = Math.cos(qa).toFloat();
                var qs = Math.sin(qa).toFloat();
                dc.drawLine((acx + qc * 138 * s).toNumber(), (acy + qs * 138 * s).toNumber(),
                            (acx + qc * 150 * s).toNumber(), (acy + qs * 150 * s).toNumber());
            }
            if (aod == 0 && _showDate) {
                dc.setColor(Cfg.dim(_colDate, 0.55), CLEAR);
                dc.drawText(acx, acy - (68 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStrCache, JUST);
            }
            if (aod != 2) {
                var batt = Metrics.batteryPct();
                dc.setColor(Cfg.dim(_colTop, 0.42), CLEAR);
                dc.drawText(acx, acy + (72 * s).toNumber(), pick(_widValFont, Graphics.FONT_XTINY), batt + "%", JUST);
            }
            drawAnalogHands(dc, acx, acy, s, ct, 0.0, true);
            return;
        }
        drawTime(dc, cx, cy, s, ct, Cfg.dim(_colTime, 0.6),
            _timeBig ? Graphics.FONT_NUMBER_MEDIUM : Graphics.FONT_NUMBER_MILD, dx, dy);
        if (aod == 0 && _showDate) {
            dc.setColor(Cfg.dim(_colDate, 0.55), CLEAR);
            dc.drawText(cx + dx, (138 * s).toNumber() + dy, pick(_dateFont, Graphics.FONT_XTINY), _dateStrCache, JUST);
        }
        if (aod != 2) {
            var batt2 = Metrics.batteryPct();
            dc.setColor(Cfg.dim(_colTop, 0.45), CLEAR);
            dc.drawText(cx + dx, cy + (80 * s).toNumber() + dy, pick(_widValFont, Graphics.FONT_XTINY), batt2 + "%", JUST);
        }
    }

}
