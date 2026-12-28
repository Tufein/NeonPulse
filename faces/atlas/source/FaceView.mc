import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Atlas: modular grid watch face. Strictly rectilinear dividers and flat meter bars —
// zero arcs and zero circles. Four big-number corner cells frame a crisp central time band.
class FaceView extends WatchUi.WatchFace {
    private var _lowPower as Boolean = false;
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _statusFont as VectorFont? = null;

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
        _timeFont = vfont(true, 92.0, w);
        _secFont = vfont(true, 26.0, w);
        _valFont = vfont(true, 36.0, w);
        _lblFont = vfont(false, 12.5, w);
        _statusFont = vfont(true, 11.0, w);
    }

    private function vfont(bold as Boolean, size as Float, w as Number) as VectorFont? {
        var faces = bold ? ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"]
                         : ["RobotoCondensedRegular", "RobotoCondensedBold", "RobotoRegular"];
        return Graphics.getVectorFont({ :face => faces, :size => (size * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fallback as FontType) as FontType {
        return (v != null) ? v : fallback;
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
        var grid = Cfg.gridLine();
        var pri = Cfg.primary();
        var lbl = Cfg.label();

        var yTop = (168 * s).toNumber();
        var yBot = (286 * s).toNumber();
        var hHalf = (182 * s).toNumber(); // chord-safe horizontal span inside 454px circle

        // Subtle tinted corner cell header bar + crisp hairline grid
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(grid, CLEAR);
        dc.drawLine(cx - hHalf, yTop, cx + hHalf, yTop);
        dc.drawLine(cx - hHalf, yBot, cx + hHalf, yBot);
        // Upper and lower vertical splitters
        dc.drawLine(cx, (62 * s).toNumber(), cx, yTop);
        dc.drawLine(cx, yBot, cx, (392 * s).toNumber());

        // Short accent corner ticks at the central grid intersections
        var tk = (14 * s).toNumber();
        dc.setColor(acc, CLEAR);
        dc.setPenWidth((3 * s).toNumber());
        dc.drawLine(cx - tk, yTop, cx + tk, yTop);
        dc.drawLine(cx - tk, yBot, cx + tk, yBot);

        // Top rectangular micro-status tag
        var tag = Metrics.charging() ? "CHG" : (System.getDeviceSettings().phoneConnected ? "ATLAS" : "NO PHONE");
        var tagCol = (!Metrics.charging() && !System.getDeviceSettings().phoneConnected) ? 0xFF4F5E : acc;
        dc.setColor(tagCol, CLEAR);
        dc.fillRectangle(cx - (18 * s).toNumber(), (36 * s).toNumber(), (36 * s).toNumber(), (3 * s).toNumber());
        dc.setColor(lbl, CLEAR);
        dc.drawText(cx, (50 * s).toNumber(), pick(_statusFont, Graphics.FONT_XTINY), tag, JUST);

        // Central digital time band
        var t = System.getClockTime();
        var fmt = Cfg.num("TimeFormat", 0);
        var is24 = (fmt == 0) ? System.getDeviceSettings().is24Hour : (fmt == 2);
        var h = t.hour;
        var suffix = "";
        if (!is24) {
            suffix = (h >= 12) ? "PM" : "AM";
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        var timeStr = (is24 ? h.format("%02d") : h.format("%d")) + ":" + t.min.format("%02d");
        var showSec = Cfg.flag("ShowSeconds", true);
        var timeX = (showSec || !is24) ? cx - (22 * s).toNumber() : cx;
        dc.setColor(pri, CLEAR);
        dc.drawText(timeX, cy, pick(_timeFont, Graphics.FONT_NUMBER_HOT), timeStr, JUST);

        if (showSec) {
            dc.setColor(acc, CLEAR);
            dc.drawText(cx + (132 * s).toNumber(), cy + (is24 ? 10 : 18) * s,
                pick(_secFont, Graphics.FONT_TINY), t.sec.format("%02d"), JUST);
        }
        if (!is24) {
            dc.setColor(lbl, CLEAR);
            dc.drawText(cx + (132 * s).toNumber(), cy - (18 * s).toNumber(),
                pick(_statusFont, Graphics.FONT_XTINY), suffix, JUST);
        }

        // Four corner cells (strictly rectangular flat progress bars, no circles/arcs)
        var showBars = Cfg.flag("ShowBars", true);
        drawCell(dc, cx - (82 * s).toNumber(), (120 * s).toNumber(), s, Cfg.num("TL", 1), pri, lbl, acc, showBars);
        drawCell(dc, cx + (82 * s).toNumber(), (120 * s).toNumber(), s, Cfg.num("TR", 2), pri, lbl, acc, showBars);
        drawCell(dc, cx - (82 * s).toNumber(), (336 * s).toNumber(), s, Cfg.num("BL", 3), pri, lbl, acc, showBars);
        drawCell(dc, cx + (82 * s).toNumber(), (336 * s).toNumber(), s, Cfg.num("BR", 4), pri, lbl, acc, showBars);

        // Flat bottom accent rule
        dc.setColor(Cfg.dim(acc, 0.7), CLEAR);
        dc.fillRectangle(cx - (26 * s).toNumber(), (412 * s).toNumber(), (52 * s).toNumber(), (3 * s).toNumber());
    }

    private function drawCell(dc as Dc, x as Number, y as Number, s as Float, id as Number,
                              pri as Number, lbl as Number, acc as Number, showBars as Boolean) as Void {
        if (id == 0) { return; }
        var data = Metrics.cell(id);
        var frac = data[2] as Float;
        var isLowBatt = (id == 2 && !Metrics.charging() && System.getSystemStats().battery <= 20);
        var vCol = isLowBatt ? 0xFF4F5E : (id == 2 ? acc : pri);
        var barCol = isLowBatt ? 0xFF4F5E : acc;

        dc.setColor(lbl, CLEAR);
        dc.drawText(x, y - (24 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), data[0] as String, JUST);
        dc.setColor(vCol, CLEAR);
        dc.drawText(x, y + (4 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), data[1] as String, JUST);

        if (showBars && frac >= 0.0) {
            var bw = (88 * s).toNumber();
            var bh = (4 * s).toNumber();
            if (bh < 2) { bh = 2; }
            var bx = x - bw / 2;
            var by = y + (28 * s).toNumber();
            dc.setColor(Cfg.dim(barCol, 0.22), CLEAR);
            dc.fillRectangle(bx, by, bw, bh);
            var fw = (bw * frac).toNumber();
            if (fw > 0) {
                dc.setColor(barCol, CLEAR);
                dc.fillRectangle(bx, by, fw, bh);
            }
        }
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float) as Void {
        var m = System.getClockTime().min;
        var dx = 0;
        var dy = 0;
        if (Cfg.flag("BurnInShift", true)) {
            dx = (((m % 5) - 2) * 3 * s).toNumber();
            dy = ((((m / 5) % 5) - 2) * 3 * s).toNumber();
        }
        var t = System.getClockTime();
        var fmt = Cfg.num("TimeFormat", 0);
        var is24 = (fmt == 0) ? System.getDeviceSettings().is24Hour : (fmt == 2);
        var h = t.hour;
        if (!is24) {
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        var timeStr = (is24 ? h.format("%02d") : h.format("%d")) + ":" + t.min.format("%02d");

        if (Cfg.num("AodContent", 0) == 0) {
            var half = (140 * s).toNumber();
            dc.setPenWidth(1);
            dc.setColor(Cfg.dim(Cfg.gridLine(), 0.7), CLEAR);
            dc.drawLine(cx + dx - half, cy + dy - (58 * s).toNumber(), cx + dx + half, cy + dy - (58 * s).toNumber());
            dc.drawLine(cx + dx - half, cy + dy + (58 * s).toNumber(), cx + dx + half, cy + dy + (58 * s).toNumber());
            var batt = System.getSystemStats().battery.toNumber();
            dc.setColor(Cfg.dim(Cfg.accent(), 0.5), CLEAR);
            dc.drawText(cx + dx, cy + dy + (82 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "BAT " + batt + "%", JUST);
        }
        dc.setColor(Cfg.dim(Cfg.primary(), 0.5), CLEAR);
        dc.drawText(cx + dx, cy + dy, pick(_timeFont, Graphics.FONT_NUMBER_HOT), timeStr, JUST);
    }
}
