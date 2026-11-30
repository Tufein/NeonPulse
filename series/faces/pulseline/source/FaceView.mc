import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Pulseline: a heart monitor. An ECG trace runs across a faint grid; the beats are
// spaced by your real heart rate, and while awake a bright write head sweeps across
// once a minute with a gap in front of it, like a bedside monitor.
class FaceView extends BaseFace {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    // One heartbeat: x in percent of the beat width, y in design units (up is negative).
    private const ECG_X = [0, 10, 14, 18, 26, 29, 33, 37, 40, 52, 58, 66, 100];
    private const ECG_Y = [0, 0, -8, 0, 0, 10, -70, 22, 0, 0, -14, 0, 0];

    function initialize() {
        BaseFace.initialize();
    }

    function drawFace(dc as Dc, sc as Kit.Screen, awake as Boolean) as Void {
        var cx = sc.cx;
        var cy = sc.cy;
        var accent = Kit.color("AccentColor", 2);
        var T = Graphics.COLOR_TRANSPARENT;
        var t = System.getClockTime();

        // Monitor grid
        dc.setColor(0x10161C, T);
        var g = sc.n(38);
        if (g < 8) { g = 8; }
        for (var x = cx % g; x < sc.w; x += g) {
            dc.drawLine(x, 0, x, sc.h);
        }
        for (var y = cy % g; y < sc.h; y += g) {
            dc.drawLine(0, y, sc.w, y);
        }

        // ECG trace
        var hr = Stats.heartRate();
        var bpm = (hr != null && hr > 0) ? hr : 60;
        var beat = sc.n(9000 / bpm);
        if (beat < sc.n(80)) { beat = sc.n(80); }
        if (beat > sc.n(220)) { beat = sc.n(220); }
        if (beat < 10) { beat = 10; }
        var base = cy + sc.n(40);
        var head = awake ? sc.w * t.sec / 60 : -1;
        var gap = sc.n(24);
        var pen = sc.n(3) < 2 ? 2 : sc.n(3);
        dc.setPenWidth(pen);
        var headY = base;
        var x0 = -((t.min * 37) % beat) - beat;
        while (x0 < sc.w) {
            var px = x0;
            var py = base;
            for (var j = 1; j < ECG_X.size(); j++) {
                var nx = x0 + beat * (ECG_X[j] as Number) / 100;
                var ny = base + sc.n(ECG_Y[j] as Number);
                if (head >= 0 && px <= head && nx > head && nx != px) {
                    headY = py + (ny - py) * (head - px) / (nx - px);
                }
                var skip = head >= 0 && px > head && px < head + gap;
                if (!skip) {
                    dc.setColor((head >= 0 && px >= head + gap) ? Kit.dim(accent, 0.35) : accent, T);
                    dc.drawLine(px, py, nx, ny);
                }
                px = nx;
                py = ny;
            }
            x0 += beat;
        }
        dc.setPenWidth(1);
        if (head >= 0) {
            dc.setColor(Graphics.COLOR_WHITE, T);
            dc.fillCircle(head, headY, sc.n(6));
        }

        // Time and date
        dc.setColor(0x9AA0AA, T);
        dc.drawText(cx, cy - sc.n(168), Kit.pick(Kit.vfont(true, 24, sc), Graphics.FONT_XTINY), Kit.dateText(), JUST);
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx, cy - sc.n(98), Kit.pick(Kit.vfont(true, 100, sc), Graphics.FONT_NUMBER_MEDIUM),
            Kit.hour(t.hour).toString() + ":" + Kit.two(t.min), JUST);
        if (awake && Kit.flag("ShowSeconds", false)) {
            dc.setColor(accent, T);
            dc.drawText(cx + sc.n(150), cy - sc.n(82), Kit.pick(Kit.vfont(true, 26, sc), Graphics.FONT_XTINY), Kit.two(t.sec), JUST);
        }

        // Heart rate plus two fields
        var vf = Kit.pick(Kit.vfont(true, 34, sc), Graphics.FONT_SMALL);
        var lf = Kit.pick(Kit.vfont(false, 15, sc), Graphics.FONT_XTINY);
        var f1 = Stats.get(Kit.num("Field1", 1));
        var f2 = Stats.get(Kit.num("Field2", 9));
        dc.setColor(accent, T);
        dc.drawText(cx - sc.n(112), cy + sc.n(130), vf, (hr != null) ? hr.toString() : "--", JUST);
        dc.setColor(Graphics.COLOR_WHITE, T);
        dc.drawText(cx, cy + sc.n(130), vf, f1[1] as String, JUST);
        dc.drawText(cx + sc.n(112), cy + sc.n(130), vf, f2[1] as String, JUST);
        dc.setColor(0x8A909A, T);
        dc.drawText(cx - sc.n(112), cy + sc.n(160), lf, "BPM", JUST);
        dc.drawText(cx, cy + sc.n(160), lf, f1[2] as String, JUST);
        dc.drawText(cx + sc.n(112), cy + sc.n(160), lf, f2[2] as String, JUST);
    }
}
