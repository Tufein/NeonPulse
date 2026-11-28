import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// Tidewave: the screen fills with water. The water level follows one field (battery by
// default), two waves roll across its surface, and the time floats on top.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    function initialize() {
        BaseFace.initialize();
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var water = Kit.color("AccentColor", 4);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();

        var m = Stats.get(Kit.num("WaterField", 1));
        var f = m[0] as Float;
        if (f < 0.0) { f = 0.5; }
        var top = cy + sc.n(190 - 210 * f);
        var phase = t.min * 0.35;

        // Back wave (darker), then front wave.
        dc.setColor(Kit.dim(water, 0.45), T);
        dc.fillPolygon(wave(sc, top - sc.n(8), phase + 1.7, 9));
        dc.setColor(Kit.dim(water, 0.8), T);
        dc.fillPolygon(wave(sc, top, phase, 12));

        // A few bubbles below the surface.
        dc.setColor(Kit.dim(water, 1.0), T);
        var bx = [-120, -40, 60, 135, -85, 20];
        var by = [40, 95, 60, 120, 150, 175];
        for (var i = 0; i < bx.size(); i++) {
            var y = top + sc.n(by[i]);
            if (y < sc.h) {
                dc.drawCircle(cx + sc.n(bx[i]), y, sc.n(4 + (i % 3) * 2));
            }
        }

        dc.setColor(0xC8D2E0, T);
        dc.drawText(cx, cy - sc.n(140), Kit.pick(Kit.vfont(true, 26, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx, cy - sc.n(62), Kit.pick(Kit.vfont(true, 124, sc), Graphics.FONT_NUMBER_MEDIUM),
            Kit.hour(t.hour).toString() + ":" + Kit.two(t.min), JUST);
        if (awake && Kit.flag("ShowSeconds", false)) {
            dc.drawText(cx + sc.n(172), cy - sc.n(40), Kit.pick(Kit.vfont(true, 28, sc), Graphics.FONT_XTINY), Kit.two(t.sec), JUST);
        }

        // Water value, then two fields.
        dc.drawText(cx, cy + sc.n(36), Kit.pick(Kit.vfont(true, 40, sc), Graphics.FONT_SMALL), m[1] as String, JUST);
        dc.setColor(0xD8E4F0, T);
        dc.drawText(cx, cy + sc.n(68), Kit.pick(Kit.vfont(false, 17, sc), Graphics.FONT_XTINY), m[2] as String, JUST);
        var vf = Kit.pick(Kit.vfont(true, 28, sc), Graphics.FONT_TINY);
        var lf = Kit.pick(Kit.vfont(false, 15, sc), Graphics.FONT_XTINY);
        var f1 = Stats.get(Kit.num("Field1", 3));
        var f2 = Stats.get(Kit.num("Field2", 2));
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx - sc.n(82), cy + sc.n(128), vf, f1[1] as String, JUST);
        dc.drawText(cx + sc.n(82), cy + sc.n(128), vf, f2[1] as String, JUST);
        dc.setColor(0xD8E4F0, T);
        dc.drawText(cx - sc.n(82), cy + sc.n(154), lf, f1[2] as String, JUST);
        dc.drawText(cx + sc.n(82), cy + sc.n(154), lf, f2[2] as String, JUST);
    }

    // Filled wave from the surface line down to the bottom edge.
    private function wave(sc as Kit.Screen, top as Number, phase as Float, amp as Number) as Array {
        var pts = [];
        var step = sc.n(14);
        if (step < 4) { step = 4; }
        var a = sc.n(amp);
        for (var x = 0; x <= sc.w + step; x += step) {
            pts.add([x, top + (Math.sin(x / (sc.s * 58.0) + phase) * a).toNumber()]);
        }
        pts.add([sc.w, sc.h]);
        pts.add([0, sc.h]);
        return pts;
    }
}
