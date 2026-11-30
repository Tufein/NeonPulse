import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Orrery: a little solar system. The time sits in the sun; the hour planet (with a ring)
// and the minute planet orbit it like clock hands, and a small moon runs the seconds
// on the outer orbit while awake.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const STARS = [60, 120, 110, 70, 345, 80, 395, 150, 300, 40, 150, 175, 40, 220, 410, 235, 220, 30,
                           80, 330, 380, 360, 300, 420, 140, 410];

    function initialize() {
        BaseFace.initialize();
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var accent = Kit.color("AccentColor", 7);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();

        dc.setColor(0x4A5068, T);
        var x0 = cx - sc.n(227);
        var y0 = cy - sc.n(227);
        for (var i = 0; i < STARS.size(); i += 2) {
            dc.fillCircle(x0 + sc.n(STARS[i]), y0 + sc.n(STARS[i + 1]), (i % 4 == 0) ? 2 : 1);
        }

        // Orbits
        dc.setColor(0x23283A, T);
        dc.setPenWidth(sc.n(2) < 1 ? 1 : sc.n(2));
        dc.drawCircle(cx, cy, sc.n(100));
        dc.drawCircle(cx, cy, sc.n(158));
        dc.drawCircle(cx, cy, sc.n(208));
        dc.setPenWidth(1);

        // Date and a field between the inner orbits
        dc.setColor(0x9AA0B4, T);
        var sf = Kit.pick(Kit.vfont(true, 20, sc), Graphics.FONT_XTINY);
        dc.drawText(cx, cy - sc.n(129), sf, Kit.dateText(), JUST);
        var f = Stats.get(Kit.num("Field1", 13));
        dc.drawText(cx, cy + sc.n(129), sf, (f[1] as String) + " " + (f[2] as String), JUST);

        // Sun with the time
        dc.setColor(0x5A3A08, T);
        dc.fillCircle(cx, cy, sc.n(68));
        dc.setColor(0xFFC23A, T);
        dc.fillCircle(cx, cy, sc.n(58));
        dc.setColor(0x2A1800, T);
        dc.drawText(cx, cy, Kit.pick(Kit.vfont(true, 40, sc), Graphics.FONT_SMALL),
            Kit.hour(t.hour).toString() + ":" + Kit.two(t.min), JUST);

        // Hour planet with a ring
        var hg = 90.0 - ((t.hour % 12) * 30.0 + t.min / 2.0);
        var hx = Kit.px(cx, hg, sc.n(100));
        var hy = Kit.py(cy, hg, sc.n(100));
        dc.setColor(accent, T);
        dc.fillCircle(hx, hy, sc.n(15));
        dc.setColor(Kit.dim(accent, 0.7), T);
        dc.setPenWidth(sc.n(3) < 1 ? 1 : sc.n(3));
        dc.drawEllipse(hx, hy, sc.n(27), sc.n(8));
        dc.setPenWidth(1);

        // Minute planet
        var mg = 90 - t.min * 6;
        dc.setColor(0xC8D2E0, T);
        dc.fillCircle(Kit.px(cx, mg, sc.n(158)), Kit.py(cy, mg, sc.n(158)), sc.n(11));

        // Seconds moon
        if (awake && Kit.flag("ShowSeconds", true)) {
            var sg = 90 - t.sec * 6;
            dc.setColor(0x8AA0FF, T);
            dc.fillCircle(Kit.px(cx, sg, sc.n(208)), Kit.py(cy, sg, sc.n(208)), sc.n(6));
        }
    }

    // Always-on: sun outline with the time, planets as dim dots.
    function drawAod(dc as Dc, sc as Kit.Screen, dx as Number, dy as Number) as Void {
        var t = System.getClockTime();
        var cx = sc.cx + dx;
        var cy = sc.cy + dy;
        dc.setColor(0x5A5A5A, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, sc.n(58));
        var hg = 90.0 - ((t.hour % 12) * 30.0 + t.min / 2.0);
        dc.fillCircle(Kit.px(cx, hg, sc.n(100)), Kit.py(cy, hg, sc.n(100)), sc.n(10));
        var mg = 90 - t.min * 6;
        dc.fillCircle(Kit.px(cx, mg, sc.n(158)), Kit.py(cy, mg, sc.n(158)), sc.n(7));
        dc.setColor(0x8A8A8A, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy, Kit.pick(Kit.vfont(true, 40, sc), Graphics.FONT_SMALL),
            Kit.hour(t.hour).toString() + ":" + Kit.two(t.min), JUST);
    }
}
