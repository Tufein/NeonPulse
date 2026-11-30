import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Segment Seven: a classic LCD digital watch. Slanted seven-segment digits with the
// unlit "ghost" segments still faintly visible, a blinking colon, small seconds digits
// and two fields. Three screen styles: grey LCD, blue LCD or inverted (black).
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    // Lit segments per digit, bits a b c d e f g = 1 2 4 8 16 32 64.
    private const DIGITS = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F];
    // Per screen style: background, segment ink, unlit ghost segment.
    private const BG = [0xB4C0A2, 0xA8C4D4, 0x000000];
    private const INK = [0x161C14, 0x0E1A24, 0x7CFFB0];
    private const GHOST = [0xA2AE90, 0x96B2C2, 0x0E2418];

    function initialize() {
        BaseFace.initialize();
    }

    private function style() as Number {
        var i = Kit.num("LcdStyle", 0);
        return (i >= 0 && i < BG.size()) ? i : 0;
    }

    function background() as Number {
        return BG[style()] as Number;
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var s = style();
        var ink = INK[s] as Number;
        var ghost = GHOST[s] as Number;
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();
        var h = Kit.hour(t.hour);
        var is24 = Kit.is24();

        dc.setColor(ink, T);
        dc.drawText(cx, cy - sc.n(150), Kit.pick(Kit.vfont(true, 26, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);
        var tag = is24 ? "24H" : ((t.hour < 12) ? "AM" : "PM");
        dc.drawText(cx - sc.n(150), cy - sc.n(106), Kit.pick(Kit.vfont(true, 18, sc), Graphics.FONT_XTINY), tag, JUST);

        // Big digits; a 12-hour time before ten leaves the first digit unlit.
        var top = cy - sc.n(84);
        digit(dc, sc, cx - sc.n(178), top, 74, 136, 16, (h >= 10 || is24) ? h / 10 : -1, ink, ghost);
        digit(dc, sc, cx - sc.n(92), top, 74, 136, 16, h % 10, ink, ghost);
        digit(dc, sc, cx + sc.n(18), top, 74, 136, 16, t.min / 10, ink, ghost);
        digit(dc, sc, cx + sc.n(104), top, 74, 136, 16, t.min % 10, ink, ghost);
        dc.setColor((awake && t.sec % 2 == 1) ? ghost : ink, T);
        dc.fillRectangle(cx - sc.n(7), cy - sc.n(46), sc.n(14), sc.n(14));
        dc.fillRectangle(cx - sc.n(7), cy + sc.n(2), sc.n(14), sc.n(14));

        // Small seconds digits (ghosted when hidden)
        var secs = awake && Kit.flag("ShowSeconds", false);
        digit(dc, sc, cx - sc.n(34), cy + sc.n(70), 28, 50, 7, secs ? t.sec / 10 : -1, ink, ghost);
        digit(dc, sc, cx + sc.n(6), cy + sc.n(70), 28, 50, 7, secs ? t.sec % 10 : -1, ink, ghost);

        // Two fields under a thin rule
        dc.setColor(ghost, T);
        dc.fillRectangle(cx - sc.n(150), cy + sc.n(128), sc.n(300), sc.n(3) < 1 ? 1 : sc.n(3));
        var vf = Kit.pick(Kit.vfont(true, 30, sc), Graphics.FONT_TINY);
        var lf = Kit.pick(Kit.vfont(false, 16, sc), Graphics.FONT_XTINY);
        var f1 = Stats.get(Kit.num("Field1", 3));
        var f2 = Stats.get(Kit.num("Field2", 1));
        dc.setColor(ink, T);
        dc.drawText(cx - sc.n(86), cy + sc.n(152), vf, f1[1] as String, JUST);
        dc.drawText(cx + sc.n(86), cy + sc.n(152), vf, f2[1] as String, JUST);
        dc.drawText(cx - sc.n(86), cy + sc.n(178), lf, f1[2] as String, JUST);
        dc.drawText(cx + sc.n(86), cy + sc.n(178), lf, f2[2] as String, JUST);
    }

    // One seven-segment digit. x, y in pixels (top left); w, h, thick in design units.
    // value -1 draws only ghosts; ghost -1 skips unlit segments (always-on).
    private function digit(dc as Dc, sc as Kit.Screen, x as Number, y as Number, w as Number, h as Number,
                           thick as Number, value as Number, ink as Number, ghost as Number) as Void {
        var mask = (value >= 0 && value <= 9) ? DIGITS[value] as Number : 0;
        var W = sc.n(w);
        var H = sc.n(h);
        var hh = sc.n(thick) / 2;
        if (hh < 1) { hh = 1; }
        var g = sc.n(2) < 1 ? 1 : sc.n(2);
        var mid = y + H / 2;
        for (var i = 0; i < 7; i++) {
            var on = ((mask >> i) & 1) == 1;
            if (!on && ghost < 0) { continue; }
            dc.setColor(on ? ink : ghost, Graphics.COLOR_TRANSPARENT);
            var pts = [] as Array;
            if (i == 0) {
                pts = hseg(x + g, x + W - g, y + hh, hh);
            } else if (i == 1) {
                pts = vseg(x + W - hh, y + g, mid - g, hh);
            } else if (i == 2) {
                pts = vseg(x + W - hh, mid + g, y + H - g, hh);
            } else if (i == 3) {
                pts = hseg(x + g, x + W - g, y + H - hh, hh);
            } else if (i == 4) {
                pts = vseg(x + hh, mid + g, y + H - g, hh);
            } else if (i == 5) {
                pts = vseg(x + hh, y + g, mid - g, hh);
            } else {
                pts = hseg(x + g, x + W - g, mid, hh);
            }
            dc.fillPolygon(slant(pts, mid));
        }
    }

    // Horizontal segment: a flat hexagon from x0 to x1 around yc.
    private function hseg(x0 as Number, x1 as Number, yc as Number, hh as Number) as Array {
        return [[x0, yc], [x0 + hh, yc - hh], [x1 - hh, yc - hh], [x1, yc], [x1 - hh, yc + hh], [x0 + hh, yc + hh]];
    }

    // Vertical segment from y0 to y1 around xc.
    private function vseg(xc as Number, y0 as Number, y1 as Number, hh as Number) as Array {
        return [[xc, y0], [xc + hh, y0 + hh], [xc + hh, y1 - hh], [xc, y1], [xc - hh, y1 - hh], [xc - hh, y0 + hh]];
    }

    // Italic slant like a real LCD: points above the digit's middle move right.
    private function slant(pts as Array, mid as Number) as Array {
        for (var k = 0; k < pts.size(); k++) {
            var p = pts[k] as Array;
            var y = p[1] as Number;
            pts[k] = [(p[0] as Number) + ((mid - y) * 0.08).toNumber(), y];
        }
        return pts;
    }

    // Always-on: only the lit segments in grey, no ghosts.
    function drawAod(dc as Dc, sc as Kit.Screen, dx as Number, dy as Number) as Void {
        var t = System.getClockTime();
        var h = Kit.hour(t.hour);
        var top = sc.cy - sc.n(68) + dy;
        var c = 0x707070;
        digit(dc, sc, sc.cx - sc.n(178) + dx, top, 74, 136, 16, (h >= 10 || Kit.is24()) ? h / 10 : -1, c, -1);
        digit(dc, sc, sc.cx - sc.n(92) + dx, top, 74, 136, 16, h % 10, c, -1);
        digit(dc, sc, sc.cx + sc.n(18) + dx, top, 74, 136, 16, t.min / 10, c, -1);
        digit(dc, sc, sc.cx + sc.n(104) + dx, top, 74, 136, 16, t.min % 10, c, -1);
        dc.setColor(c, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(sc.cx - sc.n(7) + dx, sc.cy - sc.n(30) + dy, sc.n(14), sc.n(14));
        dc.fillRectangle(sc.cx - sc.n(7) + dx, sc.cy + sc.n(18) + dy, sc.n(14), sc.n(14));
    }
}
