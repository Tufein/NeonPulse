import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Plain Words: the time written out, rounded to five minutes ("TEN PAST TEN",
// "QUARTER TO ELEVEN"). Dots under it show up to two minutes before (left) or after
// (right) the time in words, with the exact time and one field below.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const HOURS = ["TWELVE", "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX",
                           "SEVEN", "EIGHT", "NINE", "TEN", "ELEVEN"];
    // Words for 5, 10, ... 30 minutes; 35-55 reuse them with "TO".
    private const MINUTES = ["", "FIVE", "TEN", "QUARTER", "TWENTY", "TWENTY FIVE", "HALF"];

    function initialize() {
        BaseFace.initialize();
    }

    // Lines of text for a time, e.g. ["TEN", "PAST", "TEN"] or ["ELEVEN", "O'CLOCK"].
    function words(hour as Number, min as Number) as Array {
        var five = (min + 2) / 5; // nearest five minutes, 0..12
        var h = hour % 12;
        if (five > 6) { h = (h + 1) % 12; }
        if (five == 12) { five = 0; }
        var name = HOURS[h] as String;
        if (five == 0) { return [name, "O'CLOCK"]; }
        if (five <= 6) { return [MINUTES[five] as String, "PAST", name]; }
        return [MINUTES[12 - five] as String, "TO", name];
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var accent = Kit.color("AccentColor", 3);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();
        var lines = words(t.hour, t.min);

        var big = Kit.pick(Kit.vfont(true, 66, sc), Graphics.FONT_MEDIUM);
        var mid = Kit.pick(Kit.vfont(false, 40, sc), Graphics.FONT_SMALL);
        var step = sc.n(70);
        var y = cy - sc.n(30) - (lines.size() - 1) * step / 2;
        for (var i = 0; i < lines.size(); i++) {
            var word = lines[i] as String;
            var linking = word.equals("PAST") || word.equals("TO");
            dc.setColor(i == lines.size() - 1 ? accent : (linking ? 0x8A909A : Graphics.COLOR_WHITE), T);
            dc.drawText(cx, y + i * step, linking ? mid : big, word, JUST);
        }

        // Minute dots: one per minute past the rounded five
        var extra = (t.min + 2) % 5 - 2; // -2..2 around the rounded value
        var dots = (extra < 0) ? -extra : extra;
        var dy = cy + sc.n(88);
        for (var i = 0; i < 2; i++) {
            dc.setColor(i < dots ? accent : 0x2A2E36, T);
            var side = (extra < 0) ? -1 : 1;
            dc.fillCircle(cx + side * sc.n(14 + i * 22), dy, sc.n(6));
        }
        dc.setColor(0x5A606A, T);
        dc.fillCircle(cx, dy, sc.n(3));

        dc.setColor(0x9AA0AA, T);
        dc.drawText(cx, cy - sc.n(172), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);
        var exact = Kit.hour(t.hour).toString() + ":" + Kit.two(t.min);
        if (awake && Kit.flag("ShowSeconds", false)) { exact = exact + ":" + Kit.two(t.sec); }
        var f = Stats.get(Kit.num("Field1", 3));
        dc.drawText(cx, cy + sc.n(130), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY), exact, JUST);
        dc.drawText(cx, cy + sc.n(166), Kit.pick(Kit.vfont(false, 20, sc), Graphics.FONT_XTINY),
            (f[1] as String) + " " + (f[2] as String), JUST);
    }
}
