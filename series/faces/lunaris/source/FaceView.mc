import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;

// Lunaris: a large moon showing tonight's real phase, with the phase name, how much of
// the moon is lit and the days until the next full moon. Time and date below.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const SYNODIC = 29.530588853;
    private const NEW_MOON = 947182440; // 2000-01-06 18:14 UTC, a known new moon
    private const NAMES = ["NEW MOON", "WAXING CRESCENT", "FIRST QUARTER", "WAXING GIBBOUS",
                           "FULL MOON", "WANING GIBBOUS", "LAST QUARTER", "WANING CRESCENT"];
    private const STARS = [60, 120, 110, 70, 345, 80, 395, 150, 300, 40, 150, 175, 40, 220, 410, 235, 220, 30];

    function initialize() {
        BaseFace.initialize();
    }

    // Moon age as a fraction of the cycle: 0 new, 0.5 full.
    function phase() as Float {
        var days = (Time.now().value() - NEW_MOON) / 86400.0;
        var cycles = days / SYNODIC;
        return (cycles - Math.floor(cycles)).toFloat();
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var accent = Kit.color("AccentColor", 0);
        var T = Graphics.COLOR_TRANSPARENT;
        var p = phase();

        dc.setColor(0x5A6078, T);
        var x0 = cx - sc.n(227);
        var y0 = cy - sc.n(227);
        for (var i = 0; i < STARS.size(); i += 2) {
            dc.fillCircle(x0 + sc.n(STARS[i]), y0 + sc.n(STARS[i + 1]), (i % 4 == 0) ? 2 : 1);
        }

        var my = cy - sc.n(92);
        var r = sc.n(82);
        drawMoon(dc, cx, my, r, p, 0xE8E4D8, _amoled ? 0x1C1E26 : 0x000000);

        var idx = ((p * 8.0) + 0.5).toNumber() % 8;
        var lit = ((1.0 - Math.cos(2.0 * Math.PI * p)) / 2.0 * 100.0).toNumber();
        var toFull = ((0.5 - p) * SYNODIC);
        if (toFull < 0.0) { toFull += SYNODIC; }

        dc.setColor(accent, T);
        dc.drawText(cx, cy + sc.n(12), Kit.pick(Kit.vfont(true, 22, sc), Graphics.FONT_XTINY), NAMES[idx] as String, JUST);
        dc.setColor(0x9AA0B4, T);
        dc.drawText(cx, cy + sc.n(36), Kit.pick(Kit.vfont(false, 17, sc), Graphics.FONT_XTINY),
            lit.toString() + "% LIT · FULL IN " + toFull.toNumber().toString() + "D", JUST);

        var t = System.getClockTime();
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx, cy + sc.n(94), Kit.pick(Kit.vfont(true, 88, sc), Graphics.FONT_NUMBER_MILD),
            Kit.hour(t.hour).toString() + ":" + Kit.two(t.min), JUST);
        if (awake && Kit.flag("ShowSeconds", false)) {
            dc.setColor(accent, T);
            dc.drawText(cx + sc.n(130), cy + sc.n(108), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY), Kit.two(t.sec), JUST);
        }
        var f = Stats.get(Kit.num("Field1", 13));
        dc.setColor(0x9AA0B4, T);
        dc.drawText(cx, cy + sc.n(152), Kit.pick(Kit.vfont(true, 20, sc), Graphics.FONT_XTINY),
            Kit.dateText() + "  ·  " + (f[1] as String) + " " + (f[2] as String), JUST);
    }

    // Lit part of the moon. Waxing: right side lit; waning: left side lit. The terminator
    // is an ellipse whose half-width is |cos(2 pi p)| * r.
    private function drawMoon(dc as Dc, x as Number, y as Number, r as Number, p as Float, lit as Number, dark as Number) as Void {
        dc.setColor(dark, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, r);
        var waxing = p < 0.5;
        // Lit half
        dc.setColor(lit, Graphics.COLOR_TRANSPARENT);
        if (waxing) {
            dc.setClip(x, y - r - 1, r + 2, 2 * r + 2);
        } else {
            dc.setClip(x - r - 1, y - r - 1, r + 1, 2 * r + 2);
        }
        dc.fillCircle(x, y, r);
        dc.clearClip();
        var e = (Math.cos(2.0 * Math.PI * p) * r).toNumber();
        var ew = (e < 0) ? -e : e;
        // Crescent: dark ellipse over the lit half. Gibbous: lit ellipse over the dark half.
        var crescent = (p < 0.25) || (p > 0.75);
        dc.setColor(crescent ? dark : lit, Graphics.COLOR_TRANSPARENT);
        if (ew > 0) {
            dc.fillEllipse(x, y, ew, r);
        }
        dc.setColor(0x3A3E4A, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(x, y, r);
    }

    // Always-on: small moon outline and the time.
    function drawAod(dc as Dc, sc as Kit.Screen, dx as Number, dy as Number) as Void {
        drawMoon(dc, sc.cx + dx, sc.cy - sc.n(80) + dy, sc.n(46), phase(), 0x6A6A6A, 0x000000);
        var t = System.getClockTime();
        dc.setColor(0x8A8A8A, Graphics.COLOR_TRANSPARENT);
        dc.drawText(sc.cx + dx, sc.cy + sc.n(50) + dy, Kit.pick(Kit.vfont(true, 90, sc), Graphics.FONT_NUMBER_MILD),
            Kit.hour(t.hour).toString() + ":" + Kit.two(t.min), JUST);
    }
}
