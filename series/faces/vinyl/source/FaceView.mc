import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// Vinyl 33: a record on a turntable. Grooves, track gaps and a sheen that turns with
// the seconds while awake. The time is printed on the label. The tone arm moves in
// from the outer edge as one field drops (battery by default): a full battery plays
// the first track, an empty one sits near the label.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    // Tone arm pivot (design units from the center) and arm length.
    private const PIVOT_X = 150;
    private const PIVOT_Y = -150;
    private const ARM = 200.0;

    function initialize() {
        BaseFace.initialize();
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var label = Kit.color("AccentColor", 7);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();

        // Record and grooves
        var R = sc.n(206);
        dc.setColor(0x121212, T);
        dc.fillCircle(cx, cy, R);
        var step = sc.n(5) < 2 ? 2 : sc.n(5);
        var k = 0;
        for (var r = sc.n(96); r < R - sc.n(4); r += step) {
            dc.setColor((k % 2 == 0) ? 0x1E1E1E : 0x171717, T);
            dc.drawCircle(cx, cy, r);
            k++;
        }
        dc.setPenWidth(sc.n(3) < 2 ? 2 : sc.n(3));
        dc.setColor(0x050505, T);
        dc.drawCircle(cx, cy, sc.n(128));
        dc.drawCircle(cx, cy, sc.n(158));
        dc.drawCircle(cx, cy, sc.n(184));

        // Sheen: two light wedges that turn with the record
        var rot = 90 - (awake ? t.sec : t.min) * 12;
        dc.setPenWidth(sc.n(5) < 2 ? 2 : sc.n(5));
        dc.setColor(0x343434, T);
        for (var r = 112; r <= 196; r += 14) {
            Kit.arcCw(dc, cx, cy, sc.n(r), rot + 14, 28);
            Kit.arcCw(dc, cx, cy, sc.n(r), rot + 194, 28);
        }
        dc.setPenWidth(1);

        // Label with date, time and one field
        dc.setColor(label, T);
        dc.fillCircle(cx, cy, sc.n(90));
        dc.setColor(Kit.dim(label, 0.75), T);
        dc.drawCircle(cx, cy, sc.n(80));
        dc.setColor(0x1A1A1A, T);
        dc.drawText(cx, cy - sc.n(48), Kit.pick(Kit.vfont(true, 17, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);
        var time = Kit.hour(t.hour).toString() + ":" + Kit.two(t.min);
        dc.drawText(cx, cy - sc.n(4), Kit.pick(Kit.vfont(true, 56, sc), Graphics.FONT_NUMBER_MILD), time, JUST);
        var f = Stats.get(Kit.num("Field1", 3));
        var sub = (f[1] as String) + " " + (f[2] as String);
        if (awake && Kit.flag("ShowSeconds", false)) { sub = Kit.two(t.sec) + "  ·  " + sub; }
        dc.drawText(cx, cy + sc.n(42), Kit.pick(Kit.vfont(false, 16, sc), Graphics.FONT_XTINY), sub, JUST);

        // Tone arm: the needle sits where a circle around the pivot meets the groove radius.
        var m = Stats.get(Kit.num("ArmField", 1));
        var p = m[0] as Float;
        if (p < 0.0) { p = 1.0; }
        var rn = 104.0 + 92.0 * p;
        var d = Math.sqrt(PIVOT_X * PIVOT_X + PIVOT_Y * PIVOT_Y);
        var cosA = (rn * rn + d * d - ARM * ARM) / (2.0 * rn * d);
        if (cosA > 1.0) { cosA = 1.0; }
        if (cosA < -1.0) { cosA = -1.0; }
        var theta = Math.atan2(-PIVOT_Y, PIVOT_X) - Math.acos(cosA);
        var nx = cx + Math.cos(theta) * rn * sc.s;
        var ny = cy - Math.sin(theta) * rn * sc.s;
        var pvx = cx + sc.n(PIVOT_X);
        var pvy = cy + sc.n(PIVOT_Y);
        // Counterweight behind the pivot
        var bx = pvx + (pvx - nx) * 0.22;
        var by = pvy + (pvy - ny) * 0.22;
        dc.setColor(0x4A4A4A, T);
        dc.fillCircle(bx, by, sc.n(15));
        dc.setColor(0xB8B8B8, T);
        dc.setPenWidth(sc.n(7) < 2 ? 2 : sc.n(7));
        dc.drawLine(pvx, pvy, nx, ny);
        dc.setPenWidth(1);
        dc.setColor(0xD8D8D8, T);
        dc.fillCircle(nx, ny, sc.n(9));
        dc.setColor(label, T);
        dc.fillCircle(nx, ny, sc.n(4));
        dc.setColor(0x2A2A2A, T);
        dc.fillCircle(pvx, pvy, sc.n(24));
        dc.setColor(0x9A9A9A, T);
        dc.fillCircle(pvx, pvy, sc.n(11));

        // Arm field value next to the pivot
        dc.setColor(0xC8C8C8, T);
        dc.drawText(pvx - sc.n(34), pvy, Kit.pick(Kit.vfont(true, 18, sc), Graphics.FONT_XTINY),
            (m[1] as String) + " " + (m[2] as String), Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
