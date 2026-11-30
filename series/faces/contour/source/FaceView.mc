import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// Contour: a topographic map. Wavy contour lines ring a summit in the top left, with
// every fifth line drawn heavier like an index contour. The summit marker shows one
// field (altitude by default); time, date and two fields sit on the map.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const LINES = 15;
    private const POINTS = 48;
    // Contour points relative to the summit, one x and one y array per line.
    private var _xs as Array? = null;
    private var _ys as Array? = null;
    private var _scale as Float = 0.0;

    function initialize() {
        BaseFace.initialize();
    }

    // The map never changes, so the trigonometry runs once per screen size.
    private function build(sc as Kit.Screen) as Void {
        var xs = [];
        var ys = [];
        for (var k = 1; k <= LINES; k++) {
            var lx = [] as Array<Number>;
            var ly = [] as Array<Number>;
            var base = sc.n(30 * k).toFloat();
            for (var j = 0; j <= POINTS; j++) {
                var a = j * 2.0 * Math.PI / POINTS;
                var r = base * (1.0 + 0.13 * Math.sin(3.0 * a + k * 0.4) + 0.06 * Math.sin(5.0 * a - k * 0.9));
                lx.add((Math.cos(a) * r).toNumber());
                ly.add((Math.sin(a) * r).toNumber());
            }
            xs.add(lx);
            ys.add(ly);
        }
        _xs = xs;
        _ys = ys;
        _scale = sc.s;
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var accent = Kit.color("AccentColor", 7);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();
        var sx = cx - sc.n(95);
        var sy = cy - sc.n(135);

        // Contour lines around the summit (points computed once, see build)
        if (_xs == null || _scale != sc.s) { build(sc); }
        var xs = _xs as Array;
        var ys = _ys as Array;
        var thin = Kit.dim(accent, 0.38);
        var heavy = Kit.dim(accent, 0.75);
        for (var k = 1; k <= LINES; k++) {
            var index = k % 5 == 0;
            dc.setColor(index ? heavy : thin, T);
            dc.setPenWidth(index ? (sc.n(3) < 2 ? 2 : sc.n(3)) : 1);
            var lx = xs[k - 1] as Array<Number>;
            var ly = ys[k - 1] as Array<Number>;
            for (var j = 1; j <= POINTS; j++) {
                dc.drawLine(sx + lx[j - 1], sy + ly[j - 1], sx + lx[j], sy + ly[j]);
            }
        }
        dc.setPenWidth(1);

        // Summit marker with Field1
        var m = Stats.get(Kit.num("Field1", 10));
        dc.setColor(accent, T);
        var s = sc.n(10);
        dc.fillPolygon([[sx, sy - s], [sx + s, sy + s], [sx - s, sy + s]]);
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(sx + sc.n(20), sy, Kit.pick(Kit.vfont(true, 22, sc), Graphics.FONT_XTINY),
            (m[1] as String) + " " + (m[2] as String), Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(0xC8CCD4, T);
        dc.drawText(cx, cy - sc.n(86), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx, cy - sc.n(10), Kit.pick(Kit.vfont(true, 104, sc), Graphics.FONT_NUMBER_MEDIUM),
            Kit.hour(t.hour).toString() + ":" + Kit.two(t.min), JUST);
        if (awake && Kit.flag("ShowSeconds", false)) {
            dc.setColor(accent, T);
            dc.drawText(cx + sc.n(150), cy + sc.n(8), Kit.pick(Kit.vfont(true, 26, sc), Graphics.FONT_XTINY), Kit.two(t.sec), JUST);
        }

        var vf = Kit.pick(Kit.vfont(true, 28, sc), Graphics.FONT_TINY);
        var lf = Kit.pick(Kit.vfont(false, 15, sc), Graphics.FONT_XTINY);
        var f2 = Stats.get(Kit.num("Field2", 11));
        var f3 = Stats.get(Kit.num("Field3", 13));
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx - sc.n(85), cy + sc.n(112), vf, f2[1] as String, JUST);
        dc.drawText(cx + sc.n(85), cy + sc.n(112), vf, f3[1] as String, JUST);
        dc.setColor(0xC8CCD4, T);
        dc.drawText(cx - sc.n(85), cy + sc.n(138), lf, f2[2] as String, JUST);
        dc.drawText(cx + sc.n(85), cy + sc.n(138), lf, f3[2] as String, JUST);
    }
}
