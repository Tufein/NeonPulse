import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Splitflap: a station departure board. The time on four big split-flap cards, the date
// on a row of small flaps above, and two fields on flap strips below.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    function initialize() {
        BaseFace.initialize();
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var accent = Kit.color("AccentColor", 3);
        var t = System.getClockTime();
        var h = Kit.hour(t.hour);
        var line = sc.n(3) < 1 ? 1 : sc.n(3);

        // Date on small flaps
        var sf = Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY);
        row(dc, sc, cx, cy - sc.n(142), Kit.dateText(), 0, sf, accent);

        // Time on four big cards
        var big = Kit.pick(Kit.vfont(true, 104, sc), Graphics.FONT_NUMBER_MEDIUM);
        var w = sc.n(82);
        var ch = sc.n(124);
        var top = cy - sc.n(70);
        var xs = [-182, -94, 12, 100];
        var digits = [h / 10, h % 10, t.min / 10, t.min % 10];
        for (var i = 0; i < 4; i++) {
            flap(dc, cx + sc.n(xs[i]), top, w, ch, (digits[i] as Number).toString(), big, Graphics.COLOR_WHITE, line);
        }

        // Two fields on strips of five flaps
        var f1 = Stats.get(Kit.num("Field1", 3));
        var f2 = Stats.get(Kit.num("Field2", 2));
        row(dc, sc, cx - sc.n(95), cy + sc.n(76), f1[1] as String, 5, sf, Graphics.COLOR_WHITE);
        row(dc, sc, cx + sc.n(95), cy + sc.n(76), f2[1] as String, 5, sf, Graphics.COLOR_WHITE);
        var lf = Kit.pick(Kit.vfont(false, 16, sc), Graphics.FONT_XTINY);
        dc.setColor(0x8A8E96, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - sc.n(95), cy + sc.n(132), lf, f1[2] as String, JUST);
        dc.drawText(cx + sc.n(95), cy + sc.n(132), lf, f2[2] as String, JUST);

        if (awake && Kit.flag("ShowSeconds", false)) {
            row(dc, sc, cx, cy + sc.n(152), Kit.two(t.sec), 2, sf, accent);
        }
    }

    // A row of small flaps centered on x, top at y. cells > 0 right-aligns the text in
    // that many flaps; cells 0 uses one flap per character and leaves spaces as gaps.
    private function row(dc as Dc, sc as Kit.Screen, x as Number, y as Number, text as String, cells as Number,
                         font as FontType, color as Number) as Void {
        var n = (cells > 0) ? cells : text.length();
        var pitch = sc.n(29);
        var left = x - (n * pitch - sc.n(3)) / 2;
        var line = sc.n(2) < 1 ? 1 : sc.n(2);
        for (var i = 0; i < n; i++) {
            var idx = (cells > 0) ? text.length() - cells + i : i;
            var c = (idx >= 0 && idx < text.length()) ? (text.substring(idx, idx + 1) as String) : "";
            if (cells == 0 && c.equals(" ")) { continue; }
            flap(dc, left + i * pitch, y, sc.n(26), sc.n(34), c, font, color, line);
        }
    }

    // One flap card: lighter top half, darker bottom half, the character, then the split.
    private function flap(dc as Dc, x as Number, y as Number, w as Number, h as Number, text as String,
                          font as FontType, color as Number, line as Number) as Void {
        var T = Graphics.COLOR_TRANSPARENT;
        var r = h / 10;
        dc.setColor(0x262A31, T);
        dc.fillRoundedRectangle(x, y, w, h, r);
        dc.setClip(x, y + h / 2, w, h - h / 2);
        dc.setColor(0x1B1E23, T);
        dc.fillRoundedRectangle(x, y, w, h, r);
        dc.clearClip();
        if (text.length() > 0) {
            dc.setColor(color, T);
            dc.drawText(x + w / 2, y + h / 2, font, text, JUST);
        }
        dc.setColor(0x000000, T);
        dc.fillRectangle(x, y + h / 2 - line / 2, w, line);
        dc.setColor(0x3A3E46, T);
        dc.fillRectangle(x - 1, y + h / 2 - line, 2, line * 2);
        dc.fillRectangle(x + w - 1, y + h / 2 - line, 2, line * 2);
    }
}
