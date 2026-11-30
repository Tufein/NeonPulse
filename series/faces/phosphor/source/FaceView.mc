import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Phosphor Term: an old green-screen terminal. A shell prompt, the time as command
// output, four "status" lines with your fields, a block cursor and faint scanlines.
// Color can be classic green, amber or white phosphor.
class FaceView extends BaseFace {
    private const LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const PHOSPHOR = [0x33FF66, 0xFFB000, 0xE8F0F0];

    function initialize() {
        BaseFace.initialize();
    }

    function background() as Number {
        return 0x020802;
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var i = Kit.num("Phosphor", 0);
        var ink = (i >= 0 && i < PHOSPHOR.size()) ? PHOSPHOR[i] as Number : 0x33FF66;
        var faint = Kit.dim(ink, 0.45);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();

        // Scanlines
        if (Kit.flag("Scanlines", true)) {
            dc.setColor(Kit.dim(ink, 0.07), T);
            var gap = sc.n(6) < 3 ? 3 : sc.n(6);
            for (var y = 0; y < sc.h; y += gap) {
                dc.drawLine(0, y, sc.w, y);
            }
        }

        var x = cx - sc.n(158);
        var small = Kit.pick(Kit.vfont(false, 22, sc), Graphics.FONT_XTINY);
        var bold = Kit.pick(Kit.vfont(true, 22, sc), Graphics.FONT_XTINY);
        dc.setColor(faint, T);
        var px0 = cx - sc.n(130);
        dc.drawText(px0, cy - sc.n(160), small, "user@watch:~$", LEFT);
        dc.setColor(ink, T);
        dc.drawText(px0 + dc.getTextWidthInPixels("user@watch:~$ ", small), cy - sc.n(160), bold, "date", LEFT);
        dc.drawText(x, cy - sc.n(126), bold, Kit.dateText(), LEFT);

        // Time as command output, then the cursor
        var time = Kit.hour(t.hour).toString() + ":" + Kit.two(t.min);
        if (awake && Kit.flag("ShowSeconds", false)) { time = time + ":" + Kit.two(t.sec); }
        var tf = Kit.pick(Kit.vfont(true, 96, sc), Graphics.FONT_NUMBER_MILD);
        dc.drawText(x, cy - sc.n(62), tf, time, LEFT);
        var tw = dc.getTextWidthInPixels(time, tf);
        if (!awake || t.sec % 2 == 0) {
            dc.fillRectangle(x + tw + sc.n(10), cy - sc.n(96), sc.n(22), sc.n(64));
        }

        // Status lines: "> steps ..... 6512"
        var keys = ["Field1", "Field2", "Field3", "Field4"];
        var defs = [1, 2, 3, 6];
        var y0 = cy + sc.n(10);
        var step = sc.n(34);
        for (var k = 0; k < 4; k++) {
            var m = Stats.get(Kit.num(keys[k] as String, defs[k] as Number));
            var y = y0 + k * step;
            var lx = x + sc.n(k == 3 ? 30 : 0); // last line is lower on a round screen
            dc.setColor(faint, T);
            dc.drawText(lx, y, small, "> " + (m[2] as String).toLower(), LEFT);
            dc.setColor(ink, T);
            dc.drawText(cx + sc.n(k == 3 ? 128 : 158), y, bold, m[1] as String,
                Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        dc.setColor(faint, T);
        dc.drawText(cx - sc.n(60), cy + sc.n(158), small, "user@watch:~$", LEFT);
    }

    // Always-on: the time and a dim prompt only.
    function drawAod(dc as Dc, sc as Kit.Screen, dx as Number, dy as Number) as Void {
        var t = System.getClockTime();
        var x = sc.cx - sc.n(130) + dx;
        dc.setColor(0x2A6A3A, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, sc.cy - sc.n(60) + dy, Kit.pick(Kit.vfont(false, 22, sc), Graphics.FONT_XTINY), "user@watch:~$ date", LEFT);
        dc.setColor(0x3A8A4A, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, sc.cy + dy, Kit.pick(Kit.vfont(true, 90, sc), Graphics.FONT_NUMBER_MILD),
            Kit.hour(t.hour).toString() + ":" + Kit.two(t.min), LEFT);
    }
}
