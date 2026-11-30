import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Radarscope: a radar screen. Range rings, a bearing scale, a sweep that turns once a
// minute (with a fading trail) and three blips: each field sits at its own bearing,
// further out the closer it is to its goal. Time and date in the middle.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    // Clock bearing (degrees from 12, clockwise) of each blip.
    private const BEARING = [305, 55, 180];

    function initialize() {
        BaseFace.initialize();
    }

    function background() as Number {
        return 0x000A05;
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var accent = Kit.color("AccentColor", 1);
        var faint = Kit.dim(accent, 0.28);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();
        var R = sc.n(222);

        // Range rings, crosshair and bearing ticks
        dc.setColor(faint, T);
        dc.setPenWidth(1);
        for (var k = 1; k <= 3; k++) {
            dc.drawCircle(cx, cy, sc.n(74 * k));
        }
        dc.drawLine(cx - R, cy, cx + R, cy);
        dc.drawLine(cx, cy - R, cx, cy + R);
        for (var a = 0; a < 360; a += 10) {
            var g = 90 - a;
            var len = sc.n((a % 30 == 0) ? 14 : 7);
            dc.drawLine(Kit.px(cx, g, R), Kit.py(cy, g, R), Kit.px(cx, g, R - len), Kit.py(cy, g, R - len));
        }

        // Sweep with a fading trail; it follows the seconds while awake.
        var sweep = (awake ? t.sec : t.min) * 6;
        var pen = sc.n(2) < 1 ? 1 : sc.n(2);
        for (var k = 8; k >= 0; k--) {
            var f = (k == 0) ? 1.0 : 0.5 * (1.0 - k / 9.0);
            dc.setColor(Kit.dim(accent, f), T);
            dc.setPenWidth(k == 0 ? pen + 1 : pen);
            var g = 90 - (sweep - k * 3);
            dc.drawLine(cx, cy, Kit.px(cx, g, R), Kit.py(cy, g, R));
        }
        dc.setPenWidth(1);

        // Blips: distance from the center follows the field's progress.
        var keys = ["Field1", "Field2", "Field3"];
        var defs = [3, 2, 6];
        var lf = Kit.pick(Kit.vfont(true, 18, sc), Graphics.FONT_XTINY);
        for (var i = 0; i < 3; i++) {
            var m = Stats.get(Kit.num(keys[i] as String, defs[i] as Number));
            if ((m[2] as String).length() == 0) { continue; }
            var p = m[0] as Float;
            if (p < 0.0) { p = 0.5; }
            var d = sc.n(140 + 50 * p);
            var g = 90 - (BEARING[i] as Number);
            var bx = Kit.px(cx, g, d);
            var by = Kit.py(cy, g, d);
            dc.setColor(Kit.dim(accent, 0.35), T);
            dc.fillCircle(bx, by, sc.n(12));
            dc.setColor(accent, T);
            dc.fillCircle(bx, by, sc.n(6));
            dc.setColor(0xD8F0E0, T);
            dc.drawText(bx, by + sc.n(i == 2 ? -26 : 24), lf, (m[1] as String) + " " + (m[2] as String), JUST);
        }

        dc.setColor(accent, T);
        dc.drawText(cx, cy + sc.n(58), Kit.pick(Kit.vfont(true, 22, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx, cy, Kit.pick(Kit.vfont(true, 96, sc), Graphics.FONT_NUMBER_MEDIUM),
            Kit.hour(t.hour).toString() + ":" + Kit.two(t.min), JUST);
        if (awake && Kit.flag("ShowSeconds", false)) {
            dc.setColor(accent, T);
            dc.drawText(cx, cy - sc.n(60), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY), Kit.two(t.sec), JUST);
        }
    }
}
