import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Odometer: the time on four mechanical counter drums, with the neighbouring digits
// peeking out above and below. While awake, the last drum rolls over to the next
// minute during the final ten seconds.
// Below, a six-drum counter for one field (steps by default) and a second field.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const DIGITS = "0123456789";

    function initialize() {
        BaseFace.initialize();
    }

    function background() as Number {
        return 0x0C0C0C;
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var last = Kit.color("AccentColor", 0);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();
        var h = Kit.hour(t.hour);

        dc.setColor(0xB0B0B0, T);
        dc.drawText(cx, cy - sc.n(150), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);

        // Drum panel
        dc.setColor(0x2A2A2E, T);
        dc.fillRoundedRectangle(cx - sc.n(186), cy - sc.n(108), sc.n(372), sc.n(136), sc.n(14));
        dc.setColor(0x44444A, T);
        dc.drawRoundedRectangle(cx - sc.n(186), cy - sc.n(108), sc.n(372), sc.n(136), sc.n(14));

        var font = Kit.pick(Kit.vfont(true, 84, sc), Graphics.FONT_NUMBER_MEDIUM);
        var top = cy - sc.n(95);
        var w = sc.n(72);
        var dh = sc.n(110);
        var step = sc.n(92);
        // The last drum rolls over to the next minute during the final ten seconds.
        var roll = (awake && t.sec >= 50 && Kit.flag("Rolling", true)) ? step * (t.sec - 49) / 11 : 0;
        drum(dc, cx - sc.n(172), top, w, dh, step, h / 10, 0, font, 0x141414, 0xF2F2F2, 0x5A5A5A);
        drum(dc, cx - sc.n(90), top, w, dh, step, h % 10, 0, font, 0x141414, 0xF2F2F2, 0x5A5A5A);
        drum(dc, cx + sc.n(18), top, w, dh, step, t.min / 10, 0, font, 0x141414, 0xF2F2F2, 0x5A5A5A);
        drum(dc, cx + sc.n(100), top, w, dh, step, t.min % 10, roll, font, last, 0x101010, Kit.dim(last, 0.6));
        dc.setColor(0xBBBBBB, T);
        dc.fillCircle(cx, cy - sc.n(58), sc.n(6));
        dc.fillCircle(cx, cy - sc.n(22), sc.n(6));

        // Six-drum counter for Field1
        var m = Stats.get(Kit.num("Field1", 3));
        var v = m[1] as String;
        var cells = 6;
        var cw = sc.n(38);
        var ch = sc.n(46);
        var gap = sc.n(6);
        var left = cx - (cells * cw + (cells - 1) * gap) / 2;
        var y = cy + sc.n(50);
        dc.setColor(0x2A2A2E, T);
        dc.fillRoundedRectangle(left - sc.n(8), y - sc.n(8), cells * cw + (cells - 1) * gap + sc.n(16), ch + sc.n(16), sc.n(10));
        var pad = numeric(v) ? "0" : " ";
        var sf = Kit.pick(Kit.vfont(true, 36, sc), Graphics.FONT_SMALL);
        for (var i = 0; i < cells; i++) {
            var idx = v.length() - cells + i;
            var c = (idx >= 0) ? (v.substring(idx, idx + 1) as String) : pad;
            var x = left + i * (cw + gap);
            dc.setColor(0x141414, T);
            dc.fillRectangle(x, y, cw, ch);
            dc.setColor(0xF2F2F2, T);
            dc.drawText(x + cw / 2, y + ch / 2, sf, c, JUST);
        }
        dc.setColor(0x8A8A8A, T);
        dc.drawText(cx, cy + sc.n(124), Kit.pick(Kit.vfont(false, 17, sc), Graphics.FONT_XTINY), m[2] as String, JUST);
        var f2 = Stats.get(Kit.num("Field2", 1));
        dc.setColor(0xB0B0B0, T);
        dc.drawText(cx, cy + sc.n(160), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY),
            (f2[1] as String) + " " + (f2[2] as String), JUST);
    }

    // One drum: the digit in the window, its neighbours dimmed above and below.
    // roll (pixels) moves everything up towards the next digit.
    private function drum(dc as Dc, x as Number, y as Number, w as Number, h as Number, step as Number,
                          d as Number, roll as Number, font as FontType, bg as Number, fg as Number, faint as Number) as Void {
        var T = Graphics.COLOR_TRANSPARENT;
        dc.setClip(x, y, w, h);
        dc.setColor(bg, T);
        dc.fillRectangle(x, y, w, h);
        var mid = y + h / 2 - roll;
        dc.setColor(faint, T);
        dc.drawText(x + w / 2, mid - step, font, ((d + 9) % 10).toString(), JUST);
        if (roll == 0) {
            dc.drawText(x + w / 2, mid + step, font, ((d + 1) % 10).toString(), JUST);
            dc.setColor(fg, T);
        } else {
            dc.setColor(fg, T);
            dc.drawText(x + w / 2, mid + step, font, ((d + 1) % 10).toString(), JUST);
        }
        dc.drawText(x + w / 2, mid, font, d.toString(), JUST);
        dc.clearClip();
        // Shadow lines at the top and bottom edge of the window
        dc.setColor(0x000000, T);
        dc.fillRectangle(x, y, w, 2);
        dc.fillRectangle(x, y + h - 2, w, 2);
    }

    // True when the text has only digits, so the counter pads it with zeros.
    private function numeric(v as String) as Boolean {
        if (v.length() == 0) { return false; }
        for (var i = 0; i < v.length(); i++) {
            if (DIGITS.find(v.substring(i, i + 1) as String) == null) { return false; }
        }
        return true;
    }
}
