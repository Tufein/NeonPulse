import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Rackclock: binary-coded decimal clock. One column of LEDs per digit (hour tens, hour
// ones, minute tens, minute ones), rows worth 8, 4, 2 and 1. The decimal time is shown
// small underneath for anyone still learning to read it.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    // Number of LEDs per column: hour tens needs 2, minute tens 3.
    private const BITS = [2, 4, 3, 4];

    function initialize() {
        BaseFace.initialize();
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var led = Kit.color("AccentColor", 1);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();
        var h = Kit.hour(t.hour);
        var digits = [h / 10, h % 10, t.min / 10, t.min % 10];

        var size = sc.n(44);
        var gap = sc.n(14);
        var split = sc.n(34);
        var total = 4 * size + 2 * gap + split;
        var left = cx - total / 2;
        var top = cy - sc.n(124);
        var lf = Kit.pick(Kit.vfont(false, 16, sc), Graphics.FONT_XTINY);
        var labels = ["8", "4", "2", "1"];

        dc.setColor(0x9AA0AA, T);
        dc.drawText(cx, cy - sc.n(170), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);
        dc.setColor(0x5A606A, T);
        for (var row = 0; row < 4; row++) {
            dc.drawText(left - sc.n(24), top + row * (size + gap) + size / 2, lf, labels[row] as String, JUST);
        }

        for (var col = 0; col < 4; col++) {
            var x = left + col * (size + gap) + ((col >= 2) ? split - gap : 0);
            var value = digits[col] as Number;
            var n = BITS[col] as Number;
            for (var row = 4 - n; row < 4; row++) {
                var bit = 3 - row;
                var on = ((value >> bit) & 1) == 1;
                var y = top + row * (size + gap);
                if (on) {
                    if (_amoled) {
                        dc.setColor(Kit.dim(led, 0.25), T);
                        dc.fillRoundedRectangle(x - sc.n(5), y - sc.n(5), size + sc.n(10), size + sc.n(10), sc.n(12));
                    }
                    dc.setColor(led, T);
                    dc.fillRoundedRectangle(x, y, size, size, sc.n(9));
                } else {
                    dc.setColor(0x1E222A, T);
                    dc.fillRoundedRectangle(x, y, size, size, sc.n(9));
                    dc.setColor(0x343A44, T);
                    dc.drawRoundedRectangle(x, y, size, size, sc.n(9));
                }
            }
        }

        // Blinking separator between hours and minutes while awake
        var sepX = left + 2 * size + gap + split / 2;
        if (!awake || t.sec % 2 == 0) {
            dc.setColor(led, T);
            dc.fillCircle(sepX, top + (size + gap) + size / 2, sc.n(4));
            dc.fillCircle(sepX, top + 2 * (size + gap) + size / 2, sc.n(4));
        }

        var dec = Kit.hour(t.hour).toString() + ":" + Kit.two(t.min);
        if (awake && Kit.flag("ShowSeconds", false)) { dec = dec + ":" + Kit.two(t.sec); }
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx, cy + sc.n(130), Kit.pick(Kit.vfont(true, 34, sc), Graphics.FONT_SMALL), dec, JUST);

        var vf = Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_TINY);
        var f1 = Stats.get(Kit.num("Field1", 1));
        var f2 = Stats.get(Kit.num("Field2", 2));
        dc.setColor(0xB0B6C0, T);
        dc.drawText(cx - sc.n(72), cy + sc.n(174), vf, (f1[1] as String) + " " + (f1[2] as String), JUST);
        dc.drawText(cx + sc.n(72), cy + sc.n(174), vf, (f2[1] as String) + " " + (f2[2] as String), JUST);
    }

    // Always-on: only the lit LEDs, as dim outlines.
    function drawAod(dc as Dc, sc as Kit.Screen, dx as Number, dy as Number) as Void {
        var t = System.getClockTime();
        var h = Kit.hour(t.hour);
        var digits = [h / 10, h % 10, t.min / 10, t.min % 10];
        var size = sc.n(44);
        var gap = sc.n(14);
        var split = sc.n(34);
        var left = sc.cx - (4 * size + 2 * gap + split) / 2 + dx;
        var top = sc.cy - sc.n(100) + dy;
        dc.setColor(0x6A6A6A, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(sc.n(3) < 1 ? 1 : sc.n(3));
        for (var col = 0; col < 4; col++) {
            var x = left + col * (size + gap) + ((col >= 2) ? split - gap : 0);
            for (var row = 0; row < 4; row++) {
                if ((((digits[col] as Number) >> (3 - row)) & 1) == 1) {
                    dc.drawRoundedRectangle(x, top + row * (size + gap), size, size, sc.n(9));
                }
            }
        }
        dc.setPenWidth(1);
    }
}
