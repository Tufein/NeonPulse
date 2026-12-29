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
        if (_dialStyle == 0 && _visible && !_lowPower) {
            startAnim();
        } else {
            stopAnim();
        }
    }

    // ---- fonts -------------------------------------------------------------

    private function loadFonts(w as Number) as Void {
        var key = Cfg.num("LabelSize", 1) * 10 + Cfg.num("TopTextSize", 1);
        if (key == _fontKey) { return; }
        _fontKey = key;
        if (!(Graphics has :getVectorFont)) { return; }
        var ls = Cfg.scale("LabelSize");
        var ts = Cfg.scale("TopTextSize");
        _arcFont = vfont(true, 18 * ls, w);
        _widValFont = vfont(true, 23 * ls, w);
        _widLblFont = vfont(true, 15.5 * ls, w);
        _dateFont = vfont(true, 24 * ls, w);
        _topValFont = vfont(true, 34 * ts, w);
        _topLblFont = vfont(true, 16 * ts, w);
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
        _glow = Cfg.flag("Glow", true);
        _dialStyle = Cfg.num("DialStyle", 0);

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
        dc.setColor(Graphics.COLOR_WHITE, Cfg.background());
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        var ct = System.getClockTime();
        var nowMs = System.getTimer();
        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0 || subMs > 1200) { subMs = 0; }
        var smoothSec = ct.sec.toFloat() + (subMs.toFloat() / 1000.0);

        drawTicks(dc, cx, cy, s);

        var aw = Cfg.arcScale();
        var topStyle = Cfg.num("TopStyle", 0); // 0 arc + value, 1 value only, 2 arc only
        if (topStyle != 1) { gauge(dc, cx, cy, s, "Top", 200, 135, 90, true, 10 * aw); }
        gauge(dc, cx, cy, s, "Right", 200, -30, 60, false, 10 * aw);
        gauge(dc, cx, cy, s, "Left1", 200, 210, 60, true, 8 * aw);
        gauge(dc, cx, cy, s, "Left2", 186, 210, 60, true, 8 * aw);
        gauge(dc, cx, cy, s, "Left3", 172, 210, 60, true, 8 * aw);
        gauge(dc, cx, cy, s, "Bottom", 200, 220, 100, false, 10 * aw);

        if (topStyle != 2) { drawTopText(dc, cx, s); }
        if (Metrics.charging()) {
            drawChargeBadge(dc, cx, (50 * s).toNumber(), s);
        } else if (Cfg.flag("PhoneAlert", true) && !System.getDeviceSettings().phoneConnected) {
            drawPhoneBadge(dc, cx, (50 * s).toNumber(), s);
        }
        drawSideText(dc, cx, cy, s);

        if (_dialStyle == 0) {
            // Draw inner analog ring & ticks BEFORE lower widgets so widgets sit cleanly on top
            if (Cfg.flag("ShowDate", true)) {
                dc.setColor(Cfg.dateTint(Cfg.color("DateColor")), CLEAR);
                dc.drawText(cx, (148 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), dateString(), JUST);
            }
            drawAnalogRing(dc, cx, cy, s);
            var wyA = cy + (82 * s).toNumber();
            var wrA = (41 * s).toNumber();
            var wdxA = (94 * s).toNumber();
            drawWidget(dc, cx - wdxA, wyA, wrA, s, "W1");
            drawWidget(dc, cx, wyA, wrA, s, "W2");
            drawWidget(dc, cx + wdxA, wyA, wrA, s, "W3");

            drawAnalogHands(dc, cx, cy, s, ct, smoothSec, false);
        } else {
            if (Cfg.flag("ShowDate", true)) {
                dc.setColor(Cfg.dateTint(Cfg.color("DateColor")), CLEAR);
                dc.drawText(cx, (138 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), dateString(), JUST);
            }
            var large = Cfg.num("TimeSize", 0) == 1;
            drawTime(dc, cx, cy, s, Cfg.color("TimeColor"),
                large ? Graphics.FONT_NUMBER_MEDIUM : Graphics.FONT_NUMBER_MILD, 0, 0);

            var wy = cy + (88 * s).toNumber();
            var wr = (46 * s).toNumber();
            var wdx = (104 * s).toNumber();
            drawWidget(dc, cx - wdx, wy, wr, s, "W1");
            drawWidget(dc, cx, wy, wr, s, "W2");
            drawWidget(dc, cx + wdx, wy, wr, s, "W3");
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
        var timeCol = Cfg.color("TimeColor");
        dc.setPenWidth(1);
        dc.setColor(Cfg.dim(Cfg.color("TickColor"), 0.40), CLEAR);
        dc.drawCircle(cx, cy, (148 * s).toNumber());
        for (var h = 0; h < 12; h++) {
            if (h == 0 && Cfg.num("TopStyle", 0) != 2) { continue; } // keep top battery readout clear
            var ha = (h.toFloat() / 12.0) * TWO_PI - HALF_PI;
            var hIn = (h % 3 == 0 ? 128.0 : 137.0) * s;
            var hOut = 148.0 * s;
            dc.setPenWidth(((h % 3 == 0 ? 3 : 2) * s).toNumber() < 1 ? 1 : ((h % 3 == 0 ? 3 : 2) * s).toNumber());
            dc.setColor(h % 3 == 0 ? Cfg.dim(timeCol, 0.85) : Cfg.dim(Cfg.color("TickColor"), 0.62), CLEAR);
            dc.drawLine(
                (cx.toFloat() + Math.cos(ha).toFloat() * hIn).toNumber(),
                (cy.toFloat() + Math.sin(ha).toFloat() * hIn).toNumber(),
                (cx.toFloat() + Math.cos(ha).toFloat() * hOut).toNumber(),
                (cy.toFloat() + Math.sin(ha).toFloat() * hOut).toNumber()
            );
        }
    }

    private function drawAnalogHands(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float, aod as Boolean) as Void {
        var bgCol = aod ? 0x000000 : Cfg.background();
        var timeCol = aod ? Cfg.dim(Cfg.color("TimeColor"), 0.55) : Cfg.color("TimeColor");
        var topCol = aod ? Cfg.dim(Cfg.color("TopColor"), 0.45) : Cfg.color("TopColor");
        var secCol = Cfg.color("SecColor");
        var doGlow = _glow && !aod;

        var secFrac = aod ? 0.0 : (smoothSec / 60.0);
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawSkeletonHand(dc, cx, cy, hrFrac * TWO_PI - HALF_PI, 88.0 * s, 18.0 * s, 7.0 * s, 2.5 * s, timeCol, bgCol, doGlow);
        drawSkeletonHand(dc, cx, cy, minFrac * TWO_PI - HALF_PI, 128.0 * s, 22.0 * s, 5.2 * s, 1.8 * s, aod ? timeCol : topCol, bgCol, doGlow);

        if (!aod && Cfg.flag("ShowSeconds", true)) {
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
            dc.setPenWidth((2 * s).toNumber() < 2 ? 2 : (2 * s).toNumber());
            dc.setColor(secCol, CLEAR);
            dc.drawLine(sx0, sy0, sx1, sy1);
            if (Cfg.num("SecStyle", 0) == 1) {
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
        return Cfg.flag("LowBatteryWarn", true) && !Metrics.charging()
            && System.getSystemStats().battery <= 20;
    }

    // Slot color, switched to the warning red while the battery is low.
    private function fieldColor(slot as String, isBattery as Boolean) as Number {
        if (isBattery && lowBattery()) { return WARN_COLOR; }
        return Cfg.color(slot);
    }

    // Wide dim underlay that reads as a neon glow on the AMOLED panel.
    private function glowArc(dc as Dc, cx as Number, cy as Number, r as Number, startDeg as Number,
                             endDeg as Number, attr as Graphics.ArcDirection, pen as Number, col as Number) as Void {
        dc.setPenWidth((pen * 2.6).toNumber());
        dc.setColor(Cfg.dim(col, 0.14), CLEAR);
        dc.drawArc(cx, cy, r, attr, norm(startDeg), norm(endDeg));
        var cap = pen * 1.3;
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
            dc.setColor(col, CLEAR);
            if (span * frac >= 1.0) {
                dc.drawArc(cx, cy, r, attr, norm(startDeg), norm(fillEnd.toNumber()));
            }
            dc.fillCircle(px(cx, startDeg.toFloat(), r.toFloat()), py(cy, startDeg.toFloat(), r.toFloat()), cap);
            dc.fillCircle(px(cx, fillEnd.toFloat(), r.toFloat()), py(cy, fillEnd.toFloat(), r.toFloat()), cap);
        }
    }

    private function gauge(dc as Dc, cx as Number, cy as Number, s as Float, slot as String,
                           radius as Number, startDeg as Number, span as Number,
                           cw as Boolean, pen as Float) as Void {
        var id = Cfg.num(slot + "Field", 0);
        if (id == 0) { return; }
        var m = Metrics.get(id);
        var p = (pen * s).toNumber();
        if (p < 2) { p = 2; }
        arcRounded(dc, cx, cy, (radius * s).toNumber(), startDeg, span, cw, p,
            fieldColor(slot + "Color", id == 1), m[0] as Float);
    }

    private function drawTicks(dc as Dc, cx as Number, cy as Number, s as Float) as Void {
        var style = Cfg.num("TickStyle", 0); // 0 all minutes, 1 hours only, 2 none
        var tick = Cfg.dim(Cfg.lerp(Cfg.color("TickColor"), 0xFFFFFF, 0.25), 0.72);
        var showSec = Cfg.flag("ShowSeconds", true);
        var sec = System.getClockTime().sec;
        var outer = 226 * s;
        for (var i = 0; i < 60; i++) {
            var hour = (i % 5 == 0);
            if (style == 2 || (style == 1 && !hour)) { continue; }
            if (showSec && i == sec) { continue; } // the seconds marker replaces this tick
            var deg = (90 - i * 6).toFloat();
            var inner = (hour ? 212 : 219) * s;
            dc.setColor(hour ? tick : Cfg.dim(tick, 0.62), CLEAR);
            dc.setPenWidth(((hour ? 4 : 2) * s).toNumber());
            dc.drawLine(px(cx, deg, inner), py(cy, deg, inner), px(cx, deg, outer), py(cy, deg, outer));
        }
        if (showSec) {
            var deg = (90 - sec * 6).toFloat();
            var col = Cfg.color("SecColor");
            var sr = 219 * s;
            dc.setColor(col, CLEAR);
            if (Cfg.num("SecStyle", 0) == 1) { // pulse dot
                if (_glow) {
                    dc.setColor(Cfg.dim(col, 0.25), CLEAR);
                    dc.fillCircle(px(cx, deg, sr), py(cy, deg, sr), 9 * s);
                    dc.setColor(col, CLEAR);
                }
                dc.fillCircle(px(cx, deg, sr), py(cy, deg, sr), 5 * s);
            } else {
                dc.setPenWidth((4 * s).toNumber());
                dc.drawLine(px(cx, deg, 207 * s), py(cy, deg, 207 * s), px(cx, deg, outer), py(cy, deg, outer));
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
        var id = Cfg.num("TopField", 0);
        if (id == 0) { return; }
        var m = Metrics.get(id);
        var col = fieldColor("TopColor", id == 1);
        var ts = Cfg.scale("TopTextSize");
        var units = Cfg.flag("ShowUnits", true);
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
        var col = Cfg.color("TopColor");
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
        var col = Cfg.color("TopColor");
        var r = 13 * s;
        dc.setColor(Cfg.dim(col, 0.25), CLEAR);
        dc.fillCircle(x, y, r);
        dc.setColor(col, CLEAR);
        dc.setPenWidth((2 * s).toNumber());
        dc.drawCircle(x, y, r);
        drawIcon(dc, 10, x, y, 8 * s);
    }

    private function drawSideText(dc as Dc, cx as Number, cy as Number, s as Float) as Void {
        var units = Cfg.flag("ShowUnits", true);
        // Right: value + unit running downward.
        var id = Cfg.num("RightField", 0);
        if (id != 0) {
            var m = Metrics.get(id);
            dc.setColor(fieldColor("RightColor", id == 1), CLEAR);
            radial(dc, cx, cy, units ? (m[1] as String) + " " + (m[2] as String) : (m[1] as String), 0, (170 * s).toNumber(), true);
        }
        // Left: up to three values in a row along the rim (outer arc lowest), each in its
        // arc color. Spaced by their real widths and centered at 168 deg so they stay clear
        // of the date above and the widget row below.
        var slots = ["Left1", "Left2", "Left3"];
        var texts = [] as Array<String>;
        var cols = [] as Array<Number>;
        for (var i = 0; i < 3; i++) {
            var lid = Cfg.num(slots[i] + "Field", 0);
            if (lid == 0) { continue; }
            texts.add(Metrics.get(lid)[1] as String);
            cols.add(fieldColor(slots[i] + "Color", lid == 1));
        }
        if (texts.size() > 0) {
            var lr = (157 * s).toNumber();
            var wf = pick(_arcFont, Graphics.FONT_XTINY);
            var gap = 12 * s;
            var widths = [] as Array<Float>;
            var total = gap * (texts.size() - 1);
            for (var i = 0; i < texts.size(); i++) {
                var tw = dc.getTextWidthInPixels(texts[i], wf).toFloat();
                widths.add(tw);
                total += tw;
            }
            var degPerPx = 180.0 / (Math.PI * lr);
            var a = 168.0 + total * degPerPx / 2.0; // clockwise text runs from high to low angle
            for (var i = 0; i < texts.size(); i++) {
                var half = widths[i] * degPerPx / 2.0;
                dc.setColor(cols[i], CLEAR);
                radial(dc, cx, cy, texts[i], (a - half).toNumber(), lr, true);
                a -= 2.0 * half + gap * degPerPx;
            }
        }
        // Bottom: unit + value reading left to right.
        var bid = Cfg.num("BottomField", 0);
        if (bid != 0) {
            var bm = Metrics.get(bid);
            dc.setColor(fieldColor("BottomColor", bid == 1), CLEAR);
            radial(dc, cx, cy, units ? (bm[2] as String) + "  " + (bm[1] as String) : (bm[1] as String), 270, (170 * s).toNumber(), false);
        }
    }

    private function dateString() as String {
        var fmt = Cfg.num("DateFormat", 0); // 0 "SUN 1 NOV", 1 "1 NOV", 2 "01/11"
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

    private function drawTime(dc as Dc, cx as Number, cy as Number, s as Float, color as Number,
                              font as FontType, dx as Number, dy as Number) as Void {
        var t = System.getClockTime();
        var fmt = Cfg.num("TimeFormat", 0); // 0 watch setting, 1 12h, 2 24h
        var is24 = (fmt == 0) ? System.getDeviceSettings().is24Hour : (fmt == 2);
        var h = t.hour;
        if (!is24) {
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        dc.setColor(color, CLEAR);
        dc.drawText(cx + dx, cy - (20 * s).toNumber() + dy, font,
            h.format("%d") + ":" + t.min.format("%02d"), JUST);
    }

    // Round widget: progress ring (or plain ring), small icon, value and label.
    private function drawWidget(dc as Dc, x as Number, y as Number, r as Number, s as Float, slot as String) as Void {
        var id = Cfg.num(slot + "Field", 0);
        if (id == 0) { return; }
        var col = fieldColor(slot + "Color", id == 2); // widget 2 is battery
        var wd = Metrics.widget(id);
        var frac = wd[2] as Float;
        var pen = (4 * s).toNumber();

        if (Cfg.flag("WidgetRing", true)) {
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
        var units = Cfg.flag("ShowUnits", true);
        var ls = Cfg.scale("LabelSize");
        var tiny = (r < 43 * s);
        var iconY = tiny ? (16 + 5 * ls) : (18 + 6 * ls);
        var iconH = tiny ? ((ls > 1.1 ? 5.0 : 5.5) * s) : ((ls > 1.1 ? 6.0 : 6.8) * s);
        var valY = units ? (tiny ? -1 : -2) : 5;
        var lblY = tiny ? (5 + 12 * ls) : (7 + 12 * ls);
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
            dc.fillPolygon([[x - h * 0.93, y - h * 0.05], [x + h * 0.93, y - h * 0.05], [x, y + h]]);
        } else if (id == 4) { // steps: two footprints
            dc.fillEllipse(x - h * 0.4, y - h * 0.15, h * 0.3, h * 0.55);
            dc.fillEllipse(x + h * 0.4, y + h * 0.15, h * 0.3, h * 0.55);
        } else if (id == 5) { // calories: flame
            dc.fillCircle(x, y + h * 0.35, h * 0.6);
            dc.fillPolygon([[x - h * 0.58, y + h * 0.25], [x + h * 0.58, y + h * 0.25], [x + h * 0.1, y - h]]);
        } else if (id == 6) { // body battery / charging: lightning bolt
            dc.fillPolygon([[x + h * 0.2, y - h], [x - h * 0.6, y + h * 0.15], [x - h * 0.05, y + h * 0.15],
                            [x - h * 0.2, y + h], [x + h * 0.6, y - h * 0.15], [x + h * 0.05, y - h * 0.15]]);
        } else if (id == 7) { // floors: stairs
            var st = h * 0.66;
            dc.fillRectangle(x - h, y + h - st, st, st);
            dc.fillRectangle(x - h + st, y + h - 2 * st, st, 2 * st);
            dc.fillRectangle(x - h + 2 * st, y - h, st, 3 * st);
        } else if (id == 8) { // notifications: bell
            dc.fillPolygon([[x - h * 0.55, y + h * 0.5], [x + h * 0.55, y + h * 0.5],
                            [x + h * 0.45, y - h * 0.4], [x - h * 0.45, y - h * 0.4]]);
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
        if (Cfg.flag("BurnInShift", true)) {
            dx = (((m % 5) - 2) * 4 * s).toNumber();
            dy = ((((m / 5) % 5) - 2) * 4 * s).toNumber();
        }
        var aod = Cfg.num("AodContent", 0); // 0 time/date/battery, 1 time/battery, 2 time only
        if (_dialStyle == 0) {
            var acx = cx + dx;
            var acy = cy + dy;
            // Subtle dimmed cardinal ticks in AOD
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(Cfg.dim(Cfg.color("TickColor"), 0.35), CLEAR);
            for (var q = 0; q < 4; q++) {
                var qa = q * HALF_PI;
                var qc = Math.cos(qa).toFloat();
                var qs = Math.sin(qa).toFloat();
                dc.drawLine((acx + qc * 138 * s).toNumber(), (acy + qs * 138 * s).toNumber(),
                            (acx + qc * 150 * s).toNumber(), (acy + qs * 150 * s).toNumber());
            }
            if (aod == 0 && Cfg.flag("ShowDate", true)) {
                dc.setColor(Cfg.dim(Cfg.dateTint(Cfg.color("DateColor")), 0.55), CLEAR);
                dc.drawText(acx, acy - (68 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), dateString(), JUST);
            }
            if (aod != 2) {
                var batt = System.getSystemStats().battery.toNumber();
                dc.setColor(Cfg.dim(Cfg.color("TopColor"), 0.42), CLEAR);
                dc.drawText(acx, acy + (72 * s).toNumber(), pick(_widValFont, Graphics.FONT_XTINY), batt + "%", JUST);
            }
            drawAnalogHands(dc, acx, acy, s, ct, 0.0, true);
            return;
        }
        var large = Cfg.num("TimeSize", 0) == 1;
        drawTime(dc, cx, cy, s, Cfg.dim(Cfg.color("TimeColor"), 0.6),
            large ? Graphics.FONT_NUMBER_MEDIUM : Graphics.FONT_NUMBER_MILD, dx, dy);
        if (aod == 0 && Cfg.flag("ShowDate", true)) {
            dc.setColor(Cfg.dim(Cfg.dateTint(Cfg.color("DateColor")), 0.55), CLEAR);
            dc.drawText(cx + dx, (138 * s).toNumber() + dy, pick(_dateFont, Graphics.FONT_XTINY), dateString(), JUST);
        }
        if (aod != 2) {
            var batt = System.getSystemStats().battery.toNumber();
            dc.setColor(Cfg.dim(Cfg.color("TopColor"), 0.45), CLEAR);
            dc.drawText(cx + dx, cy + (80 * s).toNumber() + dy, pick(_widValFont, Graphics.FONT_XTINY), batt + "%", JUST);
        }
    }
}
