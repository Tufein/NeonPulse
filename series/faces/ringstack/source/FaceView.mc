import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Ringstack: three thick concentric progress rings around the edge, one per field
// (steps, active minutes and body battery by default), each in its own color. The time
// sits in the middle with the three values color-coded underneath.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RADII = [208, 182, 156];

    function initialize() {
        BaseFace.initialize();
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();
        var colors = [Kit.color("Ring1Color", 2), Kit.color("Ring2Color", 1), Kit.color("Ring3Color", 4)];
        var keys = ["Field1", "Field2", "Field3"];
        var defs = [3, 5, 6];
        var width = sc.n(22) < 4 ? 4 : sc.n(22);
        var rf = Kit.pick(Kit.vfont(true, 20, sc), Graphics.FONT_XTINY);

        for (var i = 0; i < 3; i++) {
            var c = colors[i] as Number;
            var r = sc.n(RADII[i] as Number);
            var m = Stats.get(Kit.num(keys[i] as String, defs[i] as Number));
            var f = m[0] as Float;
            dc.setPenWidth(width);
            dc.setColor(Kit.dim(c, 0.22), T);
            dc.drawCircle(cx, cy, r);
            if (f > 0.0) {
                var sweep = (f * 360.0).toNumber();
                dc.setColor(c, T);
                Kit.arcCw(dc, cx, cy, r, 90, sweep);
                // Round caps
                dc.fillCircle(cx, cy - r, width / 2);
                var end = 90 - sweep;
                dc.fillCircle(Kit.px(cx, end, r), Kit.py(cy, end, r), width / 2);
            }
            dc.setPenWidth(1);
            if ((m[2] as String).length() > 0) {
                dc.setColor(c, T);
                dc.drawText(cx, cy + sc.n(54 + i * 26), rf, (m[1] as String) + " " + (m[2] as String), JUST);
            }
        }

        dc.setColor(0x9AA0AA, T);
        dc.drawText(cx, cy - sc.n(92), Kit.pick(Kit.vfont(true, 22, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx, cy - sc.n(20), Kit.pick(Kit.vfont(true, 96, sc), Graphics.FONT_NUMBER_MEDIUM),
            Kit.hour(t.hour).toString() + ":" + Kit.two(t.min), JUST);
        if (awake && Kit.flag("ShowSeconds", false)) {
            dc.setColor(0x9AA0AA, T);
            dc.drawText(cx + sc.n(120), cy - sc.n(4), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY), Kit.two(t.sec), JUST);
        }
    }

    // Always-on: the three rings as thin dim progress arcs and the time.
    function drawAod(dc as Dc, sc as Kit.Screen, dx as Number, dy as Number) as Void {
        var keys = ["Field1", "Field2", "Field3"];
        var defs = [3, 5, 6];
        dc.setColor(0x5A5A5A, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(sc.n(3) < 1 ? 1 : sc.n(3));
        for (var i = 0; i < 3; i++) {
            var f = Stats.get(Kit.num(keys[i] as String, defs[i] as Number))[0] as Float;
            if (f > 0.0) {
                Kit.arcCw(dc, sc.cx + dx, sc.cy + dy, sc.n(RADII[i] as Number) - sc.n(20), 90, (f * 360.0).toNumber());
            }
        }
        dc.setPenWidth(1);
        BaseFace.drawAod(dc, sc, dx, dy);
    }
}
