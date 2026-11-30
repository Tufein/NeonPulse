import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// Redline: a car tachometer. The needle sweeps 0 to 8 with one field (heart rate by
// default), with a red zone at the top end. Digital time in a dash display, and a fuel
// gauge at the bottom that shows the battery.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    function initialize() {
        BaseFace.initialize();
    }

    // Gauge value 0..8 to a Garmin angle; the scale runs from 8 o'clock to 4 o'clock.
    private function ang(v as Float) as Float {
        return 90.0 - (-120.0 + v * 30.0);
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var needle = Kit.color("AccentColor", 7);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();

        // Red zone, ticks and numbers
        dc.setColor(0xD81E1E, T);
        dc.setPenWidth(sc.n(12) < 2 ? 2 : sc.n(12));
        Kit.arcCw(dc, cx, cy, sc.n(206), ang(6.5), 45);
        for (var i = 0; i <= 40; i++) {
            var v = i * 0.2;
            var g = ang(v);
            var major = i % 5 == 0;
            dc.setColor(v >= 6.5 ? 0xFF5A5A : 0xD0D0D0, T);
            dc.setPenWidth(major ? (sc.n(4) < 2 ? 2 : sc.n(4)) : (sc.n(2) < 1 ? 1 : sc.n(2)));
            var r0 = sc.n(major ? 184 : 198);
            var r1 = sc.n(214);
            dc.drawLine(Kit.px(cx, g, r0), Kit.py(cy, g, r0), Kit.px(cx, g, r1), Kit.py(cy, g, r1));
        }
        dc.setPenWidth(1);
        var nf = Kit.pick(Kit.vfont(true, 30, sc), Graphics.FONT_SMALL);
        dc.setColor(Graphics.COLOR_WHITE, T);
        for (var n = 0; n <= 8; n++) {
            var g = ang(n.toFloat());
            dc.drawText(Kit.px(cx, g, sc.n(158)), Kit.py(cy, g, sc.n(158)), nf, n.toString(), JUST);
        }

        // Fuel gauge (battery) between 7 and 5 o'clock
        var batt = Stats.battery();
        var fr = sc.n(212);
        dc.setPenWidth(sc.n(8) < 2 ? 2 : sc.n(8));
        dc.setColor(0x2A2A2A, T);
        dc.drawArc(cx, cy, fr, Graphics.ARC_COUNTER_CLOCKWISE, 230, 310);
        if (batt > 0) {
            dc.setColor(batt < 20 ? 0xFF3B3B : 0xE0E0E0, T);
            dc.drawArc(cx, cy, fr, Graphics.ARC_COUNTER_CLOCKWISE, 230, Kit.norm(230 + batt * 80 / 100));
        }
        dc.setPenWidth(1);
        var tf = Kit.pick(Kit.vfont(true, 18, sc), Graphics.FONT_XTINY);
        dc.setColor(0x9A9A9A, T);
        dc.drawText(Kit.px(cx, 222, sc.n(186)), Kit.py(cy, 222, sc.n(186)), tf, "E", JUST);
        dc.drawText(Kit.px(cx, 318, sc.n(186)), Kit.py(cy, 318, sc.n(186)), tf, "F", JUST);

        // Needle field value under the hub
        var m = Stats.get(Kit.num("NeedleField", 2));
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx, cy + sc.n(46), Kit.pick(Kit.vfont(true, 34, sc), Graphics.FONT_SMALL), m[1] as String, JUST);
        dc.setColor(0x9A9A9A, T);
        dc.drawText(cx, cy + sc.n(72), Kit.pick(Kit.vfont(false, 15, sc), Graphics.FONT_XTINY), m[2] as String, JUST);

        // Dash display with the time
        var bw = sc.n(236);
        var bh = sc.n(66);
        var by = cy + sc.n(86);
        dc.setColor(0x15181E, T);
        dc.fillRoundedRectangle(cx - bw / 2, by, bw, bh, sc.n(10));
        dc.setColor(0x2E333C, T);
        dc.drawRoundedRectangle(cx - bw / 2, by, bw, bh, sc.n(10));
        var time = Kit.hour(t.hour).toString() + ":" + Kit.two(t.min);
        var size = 58;
        if (awake && Kit.flag("ShowSeconds", false)) {
            time = time + ":" + Kit.two(t.sec);
            size = 46;
        }
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx, by + bh / 2, Kit.pick(Kit.vfont(true, size, sc), Graphics.FONT_NUMBER_MILD), time, JUST);
        dc.setColor(0x9A9A9A, T);
        dc.drawText(cx, cy + sc.n(172), Kit.pick(Kit.vfont(true, 20, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);

        // Needle
        var p = m[0] as Float;
        if (p < 0.0) { p = 0.0; }
        drawNeedle(dc, sc, ang(p * 8.0), needle);
    }

    private function drawNeedle(dc as Dc, sc as Kit.Screen, deg as Float, color as Number) as Void {
        var a = Math.toRadians(deg);
        var ux = Math.cos(a);
        var uy = -Math.sin(a);
        var tip = sc.n(192);
        var tail = sc.n(30);
        var w = sc.n(7);
        var cx = sc.cx;
        var cy = sc.cy;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [cx + ux * tip, cy + uy * tip],
            [cx - uy * w, cy + ux * w],
            [cx - ux * tail, cy - uy * tail],
            [cx + uy * w, cy - ux * w]
        ]);
        dc.setColor(0x2A2A2A, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, sc.n(18));
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, sc.n(7));
    }
}
