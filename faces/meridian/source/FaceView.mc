import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Meridian: high-contrast typographic digital watch face with oversized stacked time,
// slim vertical edge progress bars (steps, battery, heart rate), top date, and 3 bottom chips.
class FaceView extends WatchUi.WatchFace {
    private var _lowPower as Boolean = false;
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _barValFont as VectorFont? = null;
    private var _barLblFont as VectorFont? = null;
    private var _chipValFont as VectorFont? = null;
    private var _chipLblFont as VectorFont? = null;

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
        _timeFont = vfont(true, 118.0, w);
        _dateFont = vfont(true, 19.0, w);
        _barValFont = vfont(true, 16.0, w);
        _barLblFont = vfont(false, 11.0, w);
        _chipValFont = vfont(true, 20.0, w);
        _chipLblFont = vfont(false, 10.5, w);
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
        var white = 0xFFFFFF;
        var muted = 0x8B94A3;
        var minColor = Cfg.flag("AccentMinutes", true) && !Cfg.isMono() ? acc : white;

        // Date header + crisp hairline rule with accent center mark
        if (Cfg.flag("ShowDate", true)) {
            dc.setColor(white, CLEAR);
            dc.drawText(cx, (62 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY),
                Metrics.dateLabel(Cfg.num("DateFormat", 0)), JUST);
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(Cfg.dim(muted, 0.45), CLEAR);
            dc.drawLine(cx - (100 * s).toNumber(), (82 * s).toNumber(), cx + (100 * s).toNumber(), (82 * s).toNumber());
            dc.setColor(acc, CLEAR);
            dc.drawLine(cx - (26 * s).toNumber(), (82 * s).toNumber(), cx + (26 * s).toNumber(), (82 * s).toNumber());
        }

        // Giant stacked digital time
        var t = System.getClockTime();
        var fmt = Cfg.num("TimeFormat", 0);
        var is24 = (fmt == 0) ? System.getDeviceSettings().is24Hour : (fmt == 2);
        var h = t.hour;
        if (!is24) {
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        var hhStr = is24 ? h.format("%02d") : h.format("%d");
        var mmStr = t.min.format("%02d");

        dc.setColor(white, CLEAR);
        dc.drawText(cx, (162 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), hhStr, JUST);
        dc.setColor(minColor, CLEAR);
        dc.drawText(cx, (268 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), mmStr, JUST);

        // Slim vertical progress bars on left & right edges
        var st = Metrics.stepsPair();
        var bat = Metrics.batteryPair();
        var hr = Metrics.hrPair();
        var bw = (8 * s).toNumber();
        if (bw < 4) { bw = 4; }

        // Left: full-height Steps bar
        drawVerticalBar(dc, (54 * s).toNumber(), (122 * s).toNumber(), (182 * s).toNumber(), bw, s,
            st[0] as Float, white, acc, st[1] as String, st[2] as String, true);

        // Right: stacked Battery (top) + Heart Rate (bottom) vertical bars
        var isLowBatt = !Metrics.charging() && System.getSystemStats().battery <= 20;
        var batCol = isLowBatt ? 0xFF4557 : (Cfg.isMono() ? white : acc);
        drawVerticalBar(dc, (400 * s).toNumber(), (122 * s).toNumber(), (80 * s).toNumber(), bw, s,
            bat[0] as Float, batCol, batCol, bat[1] as String, bat[2] as String, false);
        drawVerticalBar(dc, (400 * s).toNumber(), (224 * s).toNumber(), (80 * s).toNumber(), bw, s,
            hr[0] as Float, white, 0xFF5A6E, hr[1] as String, hr[2] as String, false);

        // Subtle horizontal micro divider above chips
        dc.setPenWidth(1);
        dc.setColor(Cfg.dim(muted, 0.3), CLEAR);
        dc.drawLine(cx - (128 * s).toNumber(), (336 * s).toNumber(), cx + (128 * s).toNumber(), (336 * s).toNumber());

        // Bottom 3 complication chips
        if (Cfg.flag("ShowChips", true)) {
            var cids = [Cfg.num("Chip1", 2), Cfg.num("Chip2", 3), Cfg.num("Chip3", 7)];
            var cw = (86 * s).toNumber();
            var ch = (52 * s).toNumber();
            var gap = (10 * s).toNumber();
            var cyChip = (376 * s).toNumber();
            var totalW = 3 * cw + 2 * gap;
            var x0 = cx - totalW / 2;
            for (var i = 0; i < 3; i++) {
                var id = cids[i] as Number;
                if (id == 0) { continue; }
                var data = Metrics.chip(id);
                var x = x0 + i * (cw + gap);
                drawChip(dc, x, cyChip - ch / 2, cw, ch, s, data[0], data[1], i == 1 ? acc : white, muted);
            }
        }
    }

    private function drawVerticalBar(dc as Dc, x as Number, yTop as Number, height as Number, bw as Number, s as Float,
                                     frac as Float, textCol as Number, barCol as Number,
                                     val as String, lbl as String, leftSide as Boolean) as Void {
        var r = bw / 2;
        dc.setColor(Cfg.dim(barCol, 0.22), CLEAR);
        dc.fillRoundedRectangle(x - r, yTop, bw, height, r);

        var fillH = (height * frac).toNumber();
        if (fillH > 0) {
            if (fillH < bw) { fillH = bw; }
            dc.setColor(barCol, CLEAR);
            dc.fillRoundedRectangle(x - r, yTop + height - fillH, bw, fillH, r);
        }

        // Value + label stacked cleanly beside the bar (outside toward center)
        var tx = leftSide ? x + (34 * s).toNumber() : x - (34 * s).toNumber();
        var midY = yTop + height / 2;
        dc.setColor(textCol, CLEAR);
        dc.drawText(tx, midY - (8 * s).toNumber(), pick(_barValFont, Graphics.FONT_XTINY), val, JUST);
        dc.setColor(0x8B94A3, CLEAR);
        dc.drawText(tx, midY + (11 * s).toNumber(), pick(_barLblFont, Graphics.FONT_XTINY), lbl, JUST);
    }

    private function drawChip(dc as Dc, x as Number, y as Number, w as Number, h as Number, s as Float,
                              val as String, lbl as String, valCol as Number, lblCol as Number) as Void {
        var rad = (14 * s).toNumber();
        dc.setColor(0x11161F, CLEAR);
        dc.fillRoundedRectangle(x, y, w, h, rad);
        dc.setPenWidth(1);
        dc.setColor(Cfg.dim(valCol, 0.38), CLEAR);
        dc.drawRoundedRectangle(x, y, w, h, rad);

        var mcx = x + w / 2;
        dc.setColor(valCol, CLEAR);
        dc.drawText(mcx, y + (19 * s).toNumber(), pick(_chipValFont, Graphics.FONT_XTINY), val, JUST);
        dc.setColor(lblCol, CLEAR);
        dc.drawText(mcx, y + (38 * s).toNumber(), pick(_chipLblFont, Graphics.FONT_XTINY), lbl, JUST);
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
        var hhStr = is24 ? h.format("%02d") : h.format("%d");
        var mmStr = t.min.format("%02d");

        dc.setColor(Cfg.dim(0xFFFFFF, 0.5), CLEAR);
        dc.drawText(cx + dx, cy - (56 * s).toNumber() + dy, pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), hhStr, JUST);
        dc.setColor(Cfg.dim(Cfg.accent(), 0.45), CLEAR);
        dc.drawText(cx + dx, cy + (48 * s).toNumber() + dy, pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), mmStr, JUST);

        if (Cfg.num("AodContent", 0) == 0) {
            var batt = System.getSystemStats().battery.toNumber();
            dc.setColor(Cfg.dim(0x8B94A3, 0.65), CLEAR);
            dc.drawText(cx + dx, cy + (126 * s).toNumber() + dy, pick(_barValFont, Graphics.FONT_XTINY), batt + "%", JUST);
        }
    }
}
