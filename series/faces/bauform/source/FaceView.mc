import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;

// Bauform: a Bauhaus poster. A big red circle carries the hours, the minutes stand on
// the paper below a black bar, a blue block holds the date and a yellow half disc one
// field. Three color schemes: classic on paper, classic on black, mono on paper.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    // Per scheme: paper, circle, block, half disc, ink (bars and minutes).
    private const PAPER = [0xEEE7D7, 0x000000, 0xEEE7D7];
    private const CIRCLE = [0xD7322B, 0xE03A2F, 0x111111];
    private const BLOCK = [0x1F4E9C, 0x2A64C8, 0x6A6A6A];
    private const DISC = [0xF2B705, 0xF2B705, 0xB8B2A4];
    private const INK = [0x111111, 0xEEE7D7, 0x111111];

    function initialize() {
        BaseFace.initialize();
    }

    private function scheme() as Number {
        var i = Kit.num("Scheme", 0);
        return (i >= 0 && i < PAPER.size()) ? i : 0;
    }

    function background() as Number {
        return PAPER[scheme()] as Number;
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var s = scheme();
        var ink = INK[s] as Number;
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();

        // Blue block with the date
        dc.setColor(BLOCK[s] as Number, T);
        dc.fillRectangle(cx + sc.n(30), cy - sc.n(200), sc.n(190), sc.n(170));
        dc.setColor(0xFFFFFF, T);
        dc.drawText(cx + sc.n(110), cy - sc.n(124), Kit.pick(Kit.vfont(true, 28, sc), Graphics.FONT_TINY), Kit.dayName(), JUST);
        var d = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        dc.drawText(cx + sc.n(110), cy - sc.n(90), Kit.pick(Kit.vfont(false, 22, sc), Graphics.FONT_XTINY),
            d.day.toString() + " " + (d.month as String).toUpper(), JUST);

        // Yellow half disc under the bar
        dc.setColor(DISC[s] as Number, T);
        dc.setClip(0, cy + sc.n(72), cx + sc.n(30), sc.h);
        dc.fillCircle(cx - sc.n(64), cy + sc.n(72), sc.n(124));
        dc.clearClip();

        // Black bars
        dc.setColor(ink, T);
        dc.fillRectangle(cx + sc.n(18), 0, sc.n(12), cy + sc.n(72));
        dc.fillRectangle(0, cy + sc.n(60), sc.w, sc.n(12));

        // Red circle with the hours
        dc.setColor(CIRCLE[s] as Number, T);
        dc.fillCircle(cx - sc.n(72), cy - sc.n(62), sc.n(118));
        dc.setColor(0xFFFFFF, T);
        dc.drawText(cx - sc.n(72), cy - sc.n(62), Kit.pick(Kit.vfont(true, 140, sc), Graphics.FONT_NUMBER_HOT),
            Kit.two(Kit.hour(t.hour)), JUST);

        // Minutes on the paper
        dc.setColor(ink, T);
        dc.drawText(cx + sc.n(100), cy + sc.n(130), Kit.pick(Kit.vfont(true, 104, sc), Graphics.FONT_NUMBER_MEDIUM),
            Kit.two(t.min), JUST);
        if (awake && Kit.flag("ShowSeconds", false)) {
            dc.drawText(cx + sc.n(176), cy + sc.n(92), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY), Kit.two(t.sec), JUST);
        }

        // Field on the half disc
        var f = Stats.get(Kit.num("Field1", 3));
        dc.setColor(0x111111, T);
        dc.drawText(cx - sc.n(64), cy + sc.n(118), Kit.pick(Kit.vfont(true, 32, sc), Graphics.FONT_SMALL), f[1] as String, JUST);
        dc.drawText(cx - sc.n(64), cy + sc.n(146), Kit.pick(Kit.vfont(false, 16, sc), Graphics.FONT_XTINY), f[2] as String, JUST);
    }
}
