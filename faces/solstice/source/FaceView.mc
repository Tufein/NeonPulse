import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// Solstice: minimalist analog-digital watch face with top solar daylight arc,
// slender analog hands, centered digital time below, and a three-stat footer.
// Coordinates are designed in 454x454 logical pixels and scaled by dc.getWidth() / 454.0.
class FaceView extends WatchUi.WatchFace {
    private var _lowPower as Boolean = false;
    private var _fontW as Number = -1;
    private var _digFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _statValFont as VectorFont? = null;
    private var _statLblFont as VectorFont? = null;
    private var _aodDigFont as VectorFont? = null;

    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;

    function initialize() {
        WatchFace.initialize();
    }

    function onEnterSleep() as Void {
        _lowPower = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _lowPower = false;
        WatchUi.requestUpdate();
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _digFont = vfont(false, 48.0, w);
        _aodDigFont = vfont(false, 42.0, w);
        _dateFont = vfont(true, 16.0, w);
        _statValFont = vfont(true, 20.0, w);
        _statLblFont = vfont(false, 11.0, w);
    }

    private function vfont(bold as Boolean, size as Float, w as Number) as VectorFont? {
        var faces = bold ? ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"]
                         : ["RobotoCondensedRegular", "RobotoCondensedBold", "RobotoRegular"];
        return Graphics.getVectorFont({ :face => faces, :size => (size * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fallback as FontType) as FontType {
        return (v != null) ? v : fallback;
    }

    private function px(cx as Number, deg as Float, r as Float) as Float {
        return (cx + Math.cos(Math.toRadians(deg)) * r).toFloat();
    }

    private function py(cy as Number, deg as Float, r as Float) as Float {
        return (cy - Math.sin(Math.toRadians(deg)) * r).toFloat();
    }

    private function norm(a as Number) as Number {
        return ((a % 360) + 360) % 360;
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var cx = w / 2;
        var cy = dc.getHeight() / 2;
        var s = w / 454.0;
        loadFonts(w);

        if (_lowPower) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
            dc.clear();
            if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
            drawLowPower(dc, cx, cy, s);
            return;
        }

        dc.setColor(Graphics.COLOR_WHITE, Cfg.background());
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        var acc = Cfg.accent();
        var pri = Cfg.primary();
        var sec = Cfg.secondary();

        drawIndices(dc, cx, cy, s, pri, sec);
        drawSolarArc(dc, cx, cy, s, acc, sec);

        if (Cfg.flag("ShowDate", true)) {
            dc.setColor(sec, CLEAR);
            dc.drawText(cx, (132 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY),
                Metrics.dateLabel(Cfg.num("DateFormat", 0)), JUST);
        }

        if (Cfg.flag("ShowDigital", true)) {
            dc.setColor(pri, CLEAR);
            dc.drawText(cx, (306 * s).toNumber(), pick(_digFont, Graphics.FONT_NUMBER_MILD),
                timeString(), JUST);
        }

        drawFooter(dc, cx, s, pri, sec, acc);
        drawHands(dc, cx, cy, s, pri, acc, Cfg.flag("ShowSeconds", true));
    }

    private function drawIndices(dc as Dc, cx as Number, cy as Number, s as Float,
                                 pri as Number, sec as Number) as Void {
        var outer = 216 * s;
        for (var i = 0; i < 60; i++) {
            var deg = (90 - i * 6).toFloat();
            if (i % 5 == 0) {
                var cardinal = (i % 15 == 0);
                var inner = (cardinal ? 196 : 204) * s;
                dc.setPenWidth(((cardinal ? 3 : 2) * s).toNumber());
                dc.setColor(cardinal ? pri : Cfg.dim(sec, 0.8), CLEAR);
                dc.drawLine(px(cx, deg, inner), py(cy, deg, inner), px(cx, deg, outer), py(cy, deg, outer));
            } else {
                dc.setColor(Cfg.dim(sec, 0.4), CLEAR);
                dc.fillCircle(px(cx, deg, 212 * s), py(cy, deg, 212 * s), 1.5 * s);
            }
        }
    }

    // Semi-circular daylight/solar arc spanning the upper dial (162 -> 18 degrees).
    private function drawSolarArc(dc as Dc, cx as Number, cy as Number, s as Float,
                                  acc as Number, sec as Number) as Void {
        var r = (158 * s).toNumber();
        var startDeg = 162;
        var endDeg = 18;
        var span = startDeg - endDeg;
        var frac = Metrics.daylightFraction();
        var pen = (4 * s).toNumber();
        if (pen < 2) { pen = 2; }

        // Dim full horizon track
        dc.setPenWidth(pen);
        dc.setColor(Cfg.dim(sec, 0.3), CLEAR);
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, norm(startDeg), norm(endDeg));

        // Horizon anchor ticks
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(Cfg.dim(sec, 0.5), CLEAR);
        dc.drawLine(px(cx, startDeg.toFloat(), r - 7 * s), py(cy, startDeg.toFloat(), r - 7 * s),
                    px(cx, startDeg.toFloat(), r + 7 * s), py(cy, startDeg.toFloat(), r + 7 * s));
        dc.drawLine(px(cx, endDeg.toFloat(), r - 7 * s), py(cy, endDeg.toFloat(), r - 7 * s),
                    px(cx, endDeg.toFloat(), r + 7 * s), py(cy, endDeg.toFloat(), r + 7 * s));

        // Elapsed warm solar segment
        var sunDeg = startDeg - span * frac;
        if (frac > 0.01) {
            dc.setPenWidth(pen);
            dc.setColor(acc, CLEAR);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, norm(startDeg), norm(sunDeg.toNumber()));
        }

        // Glowing sun marker dot
        var sx = px(cx, sunDeg.toFloat(), r.toFloat());
        var sy = py(cy, sunDeg.toFloat(), r.toFloat());
        dc.setColor(Cfg.dim(acc, 0.25), CLEAR);
        dc.fillCircle(sx, sy, 12 * s);
        dc.setColor(acc, CLEAR);
        dc.fillCircle(sx, sy, 5.5 * s);
        dc.setColor(0xFFFFFF, CLEAR);
        dc.fillCircle(sx, sy, 2.2 * s);
    }

    private function drawFooter(dc as Dc, cx as Number, s as Float,
                                pri as Number, sec as Number, acc as Number) as Void {
        var ids = [Cfg.num("Foot1", 1), Cfg.num("Foot2", 2), Cfg.num("Foot3", 3)];
        var xs = [cx - (98 * s).toNumber(), cx, cx + (98 * s).toNumber()];
        var yVal = (368 * s).toNumber();
        var yLbl = (390 * s).toNumber();

        // Subtle horizontal hairline above footer
        dc.setPenWidth(1);
        dc.setColor(Cfg.dim(sec, 0.28), CLEAR);
        dc.drawLine(cx - (132 * s).toNumber(), (346 * s).toNumber(), cx + (132 * s).toNumber(), (346 * s).toNumber());

        // Vertical separators
        dc.drawLine(cx - (49 * s).toNumber(), (356 * s).toNumber(), cx - (49 * s).toNumber(), (394 * s).toNumber());
        dc.drawLine(cx + (49 * s).toNumber(), (356 * s).toNumber(), cx + (49 * s).toNumber(), (394 * s).toNumber());

        for (var i = 0; i < 3; i++) {
            var id = ids[i] as Number;
            if (id == 0) { continue; }
            var st = Metrics.stat(id);
            var isLowBatt = (id == 1 && !Metrics.charging() && System.getSystemStats().battery <= 20);
            dc.setColor(isLowBatt ? 0xFF4D5A : (i == 0 ? acc : pri), CLEAR);
            dc.drawText(xs[i] as Number, yVal, pick(_statValFont, Graphics.FONT_XTINY), st[0], JUST);
            dc.setColor(sec, CLEAR);
            dc.drawText(xs[i] as Number, yLbl, pick(_statLblFont, Graphics.FONT_XTINY), st[1], JUST);
        }
    }

    private function drawTaperedHand(dc as Dc, cx as Number, cy as Number, deg as Float,
                                     len as Float, tail as Float, wBase as Float, wTip as Float, col as Number) as Void {
        var rad = Math.toRadians(deg);
        var ux = Math.cos(rad);
        var uy = -Math.sin(rad);
        var nx = -uy;
        var ny = ux;
        var pts = [
            [cx - ux * tail + nx * wBase, cy - uy * tail + ny * wBase],
            [cx + ux * len + nx * wTip,   cy + uy * len + ny * wTip],
            [cx + ux * len - nx * wTip,   cy + uy * len - ny * wTip],
            [cx - ux * tail - nx * wBase, cy - uy * tail - ny * wBase]
        ];
        dc.setColor(col, CLEAR);
        dc.fillPolygon(pts);
    }

    private function drawHands(dc as Dc, cx as Number, cy as Number, s as Float,
                               pri as Number, acc as Number, showSec as Boolean) as Void {
        var ct = System.getClockTime();
        var minDeg = (90.0 - (ct.min + ct.sec / 60.0) * 6.0);
        var hrDeg = (90.0 - ((ct.hour % 12) + ct.min / 60.0) * 30.0);

        // Subtle dark halo under hands so they stay crisp over the digital/date labels
        drawTaperedHand(dc, cx, cy, hrDeg, 108 * s, 20 * s, 6.5 * s, 4.0 * s, Cfg.background());
        drawTaperedHand(dc, cx, cy, hrDeg, 106 * s, 18 * s, 4.8 * s, 2.6 * s, pri);

        drawTaperedHand(dc, cx, cy, minDeg, 158 * s, 24 * s, 5.2 * s, 3.0 * s, Cfg.background());
        drawTaperedHand(dc, cx, cy, minDeg, 156 * s, 22 * s, 3.6 * s, 1.8 * s, pri);

        if (showSec) {
            var secDeg = (90.0 - ct.sec * 6.0);
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(acc, CLEAR);
            dc.drawLine(px(cx, secDeg + 180.0, 28 * s), py(cy, secDeg + 180.0, 28 * s),
                        px(cx, secDeg, 178 * s), py(cy, secDeg, 178 * s));
            dc.fillCircle(px(cx, secDeg + 180.0, 16 * s), py(cy, secDeg + 180.0, 16 * s), 3.8 * s);
        }

        // Hub cap
        dc.setColor(pri, CLEAR);
        dc.fillCircle(cx, cy, 7.5 * s);
        dc.setColor(acc, CLEAR);
        dc.fillCircle(cx, cy, 3.5 * s);
    }

    private function timeString() as String {
        var t = System.getClockTime();
        var fmt = Cfg.num("TimeFormat", 0);
        var is24 = (fmt == 0) ? System.getDeviceSettings().is24Hour : (fmt == 2);
        var h = t.hour;
        if (!is24) {
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        return h.format("%d") + ":" + t.min.format("%02d");
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float) as Void {
        var m = System.getClockTime().min;
        var dx = 0;
        var dy = 0;
        if (Cfg.flag("BurnInShift", true)) {
            dx = (((m % 5) - 2) * 3 * s).toNumber();
            dy = ((((m / 5) % 5) - 2) * 3 * s).toNumber();
        }
        var hx = cx + dx;
        var hy = cy + dy;
        var pri = Cfg.dim(Cfg.primary(), 0.5);
        var acc = Cfg.dim(Cfg.accent(), 0.45);
        var aodMode = Cfg.num("AodMode", 0); // 0 hands + time, 1 time only

        if (aodMode == 0) {
            var ct = System.getClockTime();
            var minDeg = (90.0 - ct.min * 6.0);
            var hrDeg = (90.0 - ((ct.hour % 12) + ct.min / 60.0) * 30.0);
            drawTaperedHand(dc, hx, hy, hrDeg, 102 * s, 14 * s, 4.2 * s, 2.2 * s, pri);
            drawTaperedHand(dc, hx, hy, minDeg, 150 * s, 16 * s, 3.0 * s, 1.6 * s, pri);
            dc.setColor(acc, CLEAR);
            dc.fillCircle(hx, hy, 5 * s);
            dc.setColor(pri, CLEAR);
            dc.drawText(hx, hy + (82 * s).toNumber(), pick(_aodDigFont, Graphics.FONT_NUMBER_MILD), timeString(), JUST);
        } else {
            dc.setColor(pri, CLEAR);
            dc.drawText(hx, hy, pick(_digFont, Graphics.FONT_NUMBER_MILD), timeString(), JUST);
        }
    }
}
