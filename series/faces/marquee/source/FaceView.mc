import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Marquee: an LED dot-matrix sign. The time is lit on a 27 x 9 board of round LEDs
// (unlit ones glow faintly), the bottom row fills with the seconds, the date sits on
// top in small dots and a ticker underneath scrolls two fields while awake.
class FaceView extends BaseFace {
    // 5x7 digits, one 5-bit row per entry, seven rows per digit.
    private const BIG = [
        0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E,  0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E,
        0x0E, 0x11, 0x01, 0x02, 0x04, 0x08, 0x1F,  0x1F, 0x02, 0x04, 0x02, 0x01, 0x11, 0x0E,
        0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02,  0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E,
        0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E,  0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08,
        0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E,  0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C
    ];
    // 3x5 font (same as Bitlevel), 15 bits per glyph, row by row.
    private const CHARS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ:%-/. ";
    private const SMALL = [31599, 11415, 29671, 29647, 23497, 31183, 31215, 29266, 31727, 31695, 11245, 27566, 14627,
                           27502, 31143, 31140, 14699, 23533, 29847, 4714, 23469, 18727, 24557, 27501, 11114, 27556,
                           11123, 27565, 14478, 29842, 23407, 23402, 23549, 23213, 23186, 29351, 1040, 21157, 448,
                           4772, 2, 0];
    private const COLS = 27;
    private const ROWS = 9;
    private const TICKER = 32;

    function initialize() {
        BaseFace.initialize();
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var led = Kit.color("AccentColor", 3);
        var off = Kit.dim(led, 0.13);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();
        var h = Kit.hour(t.hour);

        // Which LEDs are lit, one bit per row for each column.
        var cols = [] as Array<Number>;
        for (var c = 0; c < COLS; c++) { cols.add(0); }
        if (h >= 10 || Kit.is24()) { glyph(cols, 1, h / 10); }
        glyph(cols, 7, h % 10);
        glyph(cols, 15, t.min / 10);
        glyph(cols, 21, t.min % 10);
        if (!awake || t.sec % 2 == 0) { cols[13] = (1 << 3) | (1 << 5); }
        if (awake && Kit.flag("ShowSeconds", true)) {
            var n = t.sec * 25 / 59;
            for (var c = 1; c <= n && c < COLS - 1; c++) { cols[c] = (cols[c] as Number) | (1 << 8); }
        }

        // Main board
        var p = sc.n(14);
        if (p < 3) { p = 3; }
        var r = p * 34 / 100;
        if (r < 1) { r = 1; }
        var left = cx - (COLS * p) / 2 + p / 2;
        var top = cy - sc.n(40) - (ROWS * p) / 2 + p / 2;
        for (var c = 0; c < COLS; c++) {
            var bits = cols[c] as Number;
            for (var row = 0; row < ROWS; row++) {
                dc.setColor(((bits >> row) & 1) == 1 ? led : off, T);
                dc.fillCircle(left + c * p, top + row * p, r);
            }
        }

        // Date in small lit dots
        var sp = sc.n(8) < 2 ? 2 : sc.n(8);
        dc.setColor(Kit.dim(led, 0.8), T);
        small(dc, cx, cy - sc.n(160), Kit.dateText(), sp);

        // Ticker with two fields
        var f1 = Stats.get(Kit.num("Field1", 3));
        var f2 = Stats.get(Kit.num("Field2", 2));
        var text = ((f1[1] as String) + " " + (f1[2] as String) + "  " + (f2[1] as String) + " " + (f2[2] as String) + "   ").toUpper();
        var glyphs = [] as Array<Number>;
        for (var i = 0; i < text.length(); i++) {
            var idx = CHARS.find(text.substring(i, i + 1) as String);
            glyphs.add(idx != null ? SMALL[idx] as Number : 0);
        }
        var total = glyphs.size() * 4;
        var tp = sc.n(10) < 2 ? 2 : sc.n(10);
        var tr = tp * 34 / 100;
        if (tr < 1) { tr = 1; }
        var shift = (awake && total > 0) ? (t.sec * 3) % total : 0;
        var tl = cx - (TICKER * tp) / 2 + tp / 2;
        var tt = cy + sc.n(92) - 3 * tp;
        for (var c = 0; c < TICKER; c++) {
            var src = (total > 0) ? (c + shift) % total : 0;
            var gc = src % 4;
            var g = (total > 0 && gc < 3) ? glyphs[src / 4] as Number : 0;
            for (var row = 0; row < 7; row++) {
                var on = row >= 1 && row <= 5 && ((g >> (14 - (row - 1) * 3 - gc)) & 1) == 1 && gc < 3;
                dc.setColor(on ? led : off, T);
                dc.fillCircle(tl + c * tp, tt + row * tp, tr);
            }
        }
    }

    // Sets the lit bits of one 5x7 digit, starting at column col, rows 1 to 7.
    private function glyph(cols as Array<Number>, col as Number, d as Number) as Void {
        for (var gr = 0; gr < 7; gr++) {
            var row = BIG[d * 7 + gr] as Number;
            for (var gc = 0; gc < 5; gc++) {
                if (((row >> (4 - gc)) & 1) == 1) {
                    cols[col + gc] = (cols[col + gc] as Number) | (1 << (gr + 1));
                }
            }
        }
    }

    // Small 3x5 dot text centered on x, top at y, dot pitch p (lit dots only).
    private function small(dc as Dc, x as Number, y as Number, text as String, p as Number) as Void {
        var up = text.toUpper();
        var left = x - (up.length() * 4 - 1) * p / 2 + p / 2;
        var r = p * 38 / 100;
        if (r < 1) { r = 1; }
        for (var i = 0; i < up.length(); i++) {
            var idx = CHARS.find(up.substring(i, i + 1) as String);
            if (idx == null) { continue; }
            var bits = SMALL[idx] as Number;
            for (var row = 0; row < 5; row++) {
                for (var col = 0; col < 3; col++) {
                    if (((bits >> (14 - row * 3 - col)) & 1) == 1) {
                        dc.fillCircle(left + (i * 4 + col) * p, y + row * p, r);
                    }
                }
            }
        }
    }

    // Always-on: only the lit LEDs of the time, dimmed.
    function drawAod(dc as Dc, sc as Kit.Screen, dx as Number, dy as Number) as Void {
        var t = System.getClockTime();
        var h = Kit.hour(t.hour);
        var cols = [] as Array<Number>;
        for (var c = 0; c < COLS; c++) { cols.add(0); }
        if (h >= 10 || Kit.is24()) { glyph(cols, 1, h / 10); }
        glyph(cols, 7, h % 10);
        glyph(cols, 15, t.min / 10);
        glyph(cols, 21, t.min % 10);
        cols[13] = (1 << 3) | (1 << 5);
        var p = sc.n(14) < 3 ? 3 : sc.n(14);
        var r = p * 30 / 100;
        if (r < 1) { r = 1; }
        var left = sc.cx - (COLS * p) / 2 + p / 2 + dx;
        var top = sc.cy - (ROWS * p) / 2 + p / 2 + dy;
        dc.setColor(0x6A6A6A, Graphics.COLOR_TRANSPARENT);
        for (var c = 0; c < COLS; c++) {
            var bits = cols[c] as Number;
            for (var row = 0; row < ROWS; row++) {
                if (((bits >> row) & 1) == 1) {
                    dc.fillCircle(left + c * p, top + row * p, r);
                }
            }
        }
    }
}
