import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Synthline 84: synthwave arcade look. A striped sunset sun on the horizon, a neon
// perspective grid below it and chrome-style time with a cyan offset shadow.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const SUN_TOP = 0xFFD23F;
    private const SUN_BOTTOM = 0xFF3D9A;

    function initialize() {
        BaseFace.initialize();
    }

    function background() as Number {
        return 0x12052A;
    }

    // Linear blend of two colors, f from 0.0 (a) to 1.0 (b).
    private function mix(a as Number, b as Number, f as Float) as Number {
        var r = (((a >> 16) & 0xFF) * (1.0 - f) + ((b >> 16) & 0xFF) * f).toNumber();
        var g = (((a >> 8) & 0xFF) * (1.0 - f) + ((b >> 8) & 0xFF) * f).toNumber();
        var bl = ((a & 0xFF) * (1.0 - f) + (b & 0xFF) * f).toNumber();
        return (r << 16) | (g << 8) | bl;
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var grid = Kit.color("AccentColor", 5);
        var T = Graphics.COLOR_TRANSPARENT;
        var horizon = cy + sc.n(50);

        // Stars
        dc.setColor(0x8A7AB8, T);
        var sx = [-170, -120, -60, 70, 140, 185, -150, 160];
        var sy = [-120, -175, -205, -200, -160, -95, -60, -40];
        for (var i = 0; i < sx.size(); i++) {
            dc.fillCircle(cx + sc.n(sx[i]), cy + sc.n(sy[i]), 1);
        }

        // Striped sun: bands get thinner and the gaps wider towards the horizon.
        var r = sc.n(100);
        var y = horizon - r;
        var bands = 8;
        for (var i = 0; i < bands; i++) {
            var gap = (i < 3) ? 0 : sc.n(i - 2) + 1;
            var hgt = (r / bands) - gap;
            if (hgt < 1) { hgt = 1; }
            dc.setColor(mix(SUN_TOP, SUN_BOTTOM, i / (bands - 1.0)), T);
            dc.setClip(cx - r, y, 2 * r, hgt);
            dc.fillCircle(cx, horizon, r);
            y += hgt + gap;
        }
        dc.clearClip();

        // Floor and perspective grid
        dc.setColor(0x0A0018, T);
        dc.fillRectangle(0, horizon, sc.w, sc.h - horizon);
        dc.setColor(grid, T);
        dc.setPenWidth(sc.n(2) < 1 ? 1 : sc.n(2));
        dc.drawLine(0, horizon, sc.w, horizon);
        dc.setPenWidth(1);
        var depth = sc.h - horizon;
        for (var k = 1; k <= 7; k++) {
            var gy = horizon + (depth * k * k) / 49;
            dc.drawLine(0, gy, sc.w, gy);
        }
        for (var k = -6; k <= 6; k++) {
            dc.drawLine(cx + k * sc.n(14), horizon, cx + k * sc.n(110), sc.h);
        }

        // Time with an offset shadow
        var t = System.getClockTime();
        var text = Kit.hour(t.hour).toString() + ":" + Kit.two(t.min);
        var tf = Kit.pick(Kit.vfont(true, 112, sc), Graphics.FONT_NUMBER_MEDIUM);
        var off = sc.n(5);
        dc.setColor(0x00E5FF, T);
        dc.drawText(cx + off, cy - sc.n(112) + off, tf, text, JUST);
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx, cy - sc.n(112), tf, text, JUST);
        dc.setColor(grid, T);
        dc.drawText(cx, cy - sc.n(184), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);
        if (awake && Kit.flag("ShowSeconds", false)) {
            dc.setColor(0x00E5FF, T);
            dc.drawText(cx + sc.n(168), cy - sc.n(92), Kit.pick(Kit.vfont(true, 26, sc), Graphics.FONT_XTINY), Kit.two(t.sec), JUST);
        }

        // Two fields on the grid, on small dark plates so the lines do not cross the text.
        var vf = Kit.pick(Kit.vfont(true, 28, sc), Graphics.FONT_TINY);
        var lf = Kit.pick(Kit.vfont(false, 14, sc), Graphics.FONT_XTINY);
        var keys = ["Field1", "Field2"];
        var defs = [3, 2];
        for (var i = 0; i < 2; i++) {
            var m = Stats.get(Kit.num(keys[i] as String, defs[i] as Number));
            var x = cx + sc.n(i == 0 ? -78 : 78);
            dc.setColor(0x0A0018, T);
            dc.fillRoundedRectangle(x - sc.n(54), cy + sc.n(104), sc.n(108), sc.n(58), sc.n(8));
            dc.setColor(Graphics.COLOR_WHITE, T);
            dc.drawText(x, cy + sc.n(124), vf, m[1] as String, JUST);
            dc.setColor(grid, T);
            dc.drawText(x, cy + sc.n(148), lf, m[2] as String, JUST);
        }
    }
}
