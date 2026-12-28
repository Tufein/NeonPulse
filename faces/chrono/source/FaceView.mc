import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;

// Chrono: classic mechanical 3-subdial chronograph with precision outer bezel ticks,
// recessed subdials (left: seconds/HR/battery/steps, right: 24h dial, bottom: day/BB/steps),
// luminous baton indices, tapered hands, and sweeping central chronograph seconds.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps silky mechanical sweep
    private const TWO_PI = 6.283185307179586;
    private const PI = 3.141592653589793;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xF5F3EE;
    private const DAY_SHORT = ["S", "M", "T", "W", "T", "F", "S"];

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Fonts
    private var _fontW as Number = -1;
    private var _subValFont as VectorFont? = null;
    private var _subLblFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;

    // Cached settings & colors
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x0B0D11;
    private var _surface as Number = 0x141820;
    private var _muted as Number = 0x88919E;
    private var _acc as Number = 0xE5B96F;
    private var _acc2 as Number = 0xF5E1B8;
    private var _ringCol as Number = 0;
    private var _tickCol as Number = 0;
    private var _whiteAod as Number = 0;
    private var _accAod as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 1;
    private var _showTicks as Boolean = true;
    private var _subLeft as Number = 0;
    private var _subBottom as Number = 0;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached values
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _dateStr as String = "22";
    private var _leftFrac as Float = 0.0;
    private var _leftTxt as String = "";
    private var _leftLbl as String = "SEC";
    private var _botFrac as Float = 0.0;
    private var _botTxt as String = "MON";
    private var _botLbl as String = "DAY";

    // Reusable 4-point hand polygon
    private var _handPts as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        _handPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _secAnchorMs = System.getTimer();
        refreshSettings();
    }

    function onShow() as Void {
        _visible = true;
        refreshSettings();
        if (!_lowPower) { startAnim(); }
    }

    function onHide() as Void {
        _visible = false;
        stopAnim();
    }

    function onEnterSleep() as Void {
        _lowPower = true;
        stopAnim();
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _lowPower = false;
        _lastSec = -1;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
        if (_visible) { startAnim(); }
        WatchUi.requestUpdate();
    }

    function onAnimTick() as Void {
        if (!_visible || _lowPower) {
            stopAnim();
            return;
        }
        WatchUi.requestUpdate();
    }

    private function startAnim() as Void {
        if (_timerRunning || !_visible || _lowPower) { return; }
        _secAnchorMs = System.getTimer();
        _lastSec = -1;
        if (_animTimer == null) { _animTimer = new Timer.Timer(); }
        _timerRunning = true;
        try {
            (_animTimer as Timer.Timer).start(method(:onAnimTick), ANIM_INTERVAL_MS, true);
        } catch (e) {
            _timerRunning = false;
        }
    }

    public function stopAnim() as Void {
        var was = _timerRunning;
        _timerRunning = false;
        if (was && _animTimer != null) { (_animTimer as Timer.Timer).stop(); }
    }

    public function refreshSettings() as Void {
        _bg = Cfg.BG_COLOR;
        _surface = Cfg.SURFACE_COLOR;
        _muted = Cfg.MUTED_COLOR;
        _acc = Cfg.accent();
        _acc2 = Cfg.accent2();
        _ringCol = Cfg.lerp(_bg, _muted, 0.34);
        _tickCol = Cfg.lerp(_bg, WHITE, 0.30);
        _whiteAod = Cfg.dim(WHITE, 0.48);
        _accAod = Cfg.dim(_acc, 0.40);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 1);
        _showTicks = Cfg.flag("ShowTicks", true);
        _subLeft = Cfg.num("SubLeft", 0);
        _subBottom = Cfg.num("SubBottom", 0);
        _aodContent = Cfg.num("AodContent", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _cfgReady = true;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _subValFont = vfont(true, 16.0, w);
        _subLblFont = vfont(false, 10.0, w);
        _dateFont = vfont(true, 15.0, w);
    }

    private function vfont(bold as Boolean, size as Float, w as Number) as VectorFont? {
        var faces = bold ? ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"]
                         : ["RobotoCondensedRegular", "RobotoCondensedBold", "RobotoRegular"];
        return Graphics.getVectorFont({ :face => faces, :size => (size * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function refreshCaches(ct as System.ClockTime) as Void {
        var key = ct.hour * 60 + ct.min;
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            _dateStr = Metrics.dateLabel(_dateFormat);
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            if (_subLeft == 1) {
                var hr = Metrics.heartRate();
                _leftFrac = Metrics.hrFrac(190);
                _leftTxt = (hr != null) ? hr.toString() : "--";
                _leftLbl = "BPM";
            } else if (_subLeft == 2) {
                var pct = Metrics.batteryPct();
                _leftFrac = Metrics.clamp(pct / 100.0);
                _leftTxt = pct.toString() + "%";
                _leftLbl = "BAT";
            } else if (_subLeft == 3) {
                var info = ActivityMonitor.getInfo();
                var st = (info.steps != null) ? (info.steps as Number) : 0;
                _leftFrac = Metrics.stepsFrac(0);
                _leftTxt = Metrics.formatStepsShort(st);
                _leftLbl = "STP";
            } else {
                _leftFrac = ct.sec.toFloat() / 60.0;
                _leftTxt = ct.sec.format("%02d");
                _leftLbl = "SEC";
            }

            if (_subBottom == 1) {
                var bb = Metrics.bodyBattery();
                _botFrac = (bb != null) ? Metrics.clamp(bb.toFloat() / 100.0) : 0.0;
                _botTxt = (bb != null) ? bb.toString() : "--";
                _botLbl = "BODY";
            } else if (_subBottom == 2) {
                var info2 = ActivityMonitor.getInfo();
                var st2 = (info2.steps != null) ? (info2.steps as Number) : 0;
                _botFrac = Metrics.stepsFrac(0);
                _botTxt = Metrics.formatStepsShort(st2);
                _botLbl = "STP";
            } else {
                var gi = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
                var dow = (gi.day_of_week as Number) - 1; // 0=Sun..6=Sat
                if (dow < 0 || dow > 6) { dow = 0; }
                _botFrac = dow.toFloat() / 7.0;
                _botTxt = DAY_SHORT[dow] as String;
                _botLbl = "DAY";
            }
        }
    }

    private function drawTaperedHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                     len as Float, tail as Float, wBase as Float, wTip as Float,
                                     col as Number) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;
        var p0 = _handPts[0];
        var p1 = _handPts[1];
        var p2 = _handPts[2];
        var p3 = _handPts[3];
        p0[0] = cx - ca * tail + px * wBase;
        p0[1] = cy - sa * tail + py * wBase;
        p1[0] = cx + ca * len + px * wTip;
        p1[1] = cy + sa * len + py * wTip;
        p2[0] = cx + ca * len - px * wTip;
        p2[1] = cy + sa * len - py * wTip;
        p3[0] = cx - ca * tail - px * wBase;
        p3[1] = cy - sa * tail - py * wBase;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_handPts as Array<Point2D>);
    }

    private function drawSubdial(dc as Dc, sx as Number, sy as Number, sr as Number, s as Float,
                                 frac as Float, txt as String, lbl as String, showHand as Boolean) as Void {
        dc.setColor(_surface, CLEAR);
        dc.fillCircle(sx, sy, sr);
        dc.setPenWidth(1);
        dc.setColor(_ringCol, CLEAR);
        dc.drawCircle(sx, sy, sr);
        for (var i = 0; i < 12; i++) {
            var a = (i / 12.0) * TWO_PI - PI * 0.5;
            var r0 = (i % 3 == 0) ? (sr - 8 * s) : (sr - 5 * s);
            dc.setColor((i % 3 == 0) ? _acc : _muted, CLEAR);
            dc.drawLine(sx + (r0 * Math.cos(a)).toNumber(), sy + (r0 * Math.sin(a)).toNumber(),
                        sx + ((sr - 2 * s) * Math.cos(a)).toNumber(), sy + ((sr - 2 * s) * Math.sin(a)).toNumber());
        }
        if (showHand) {
            var ha = frac * TWO_PI - PI * 0.5;
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(Cfg.lerp(_bg, _acc, 0.72), CLEAR);
            dc.drawLine(sx, sy,
                        sx + ((sr - 12 * s) * Math.cos(ha)).toNumber(),
                        sy + ((sr - 12 * s) * Math.sin(ha)).toNumber());
            dc.setColor(_acc, CLEAR);
            dc.fillCircle(sx, sy, (3 * s).toNumber());
        }
        dc.setColor(_muted, CLEAR);
        dc.drawText(sx, sy - (20 * s).toNumber(), pick(_subLblFont, Graphics.FONT_XTINY), lbl, JUST);
        dc.setColor(WHITE, CLEAR);
        dc.drawText(sx, sy + (20 * s).toNumber(), pick(_subValFont, Graphics.FONT_XTINY), txt, JUST);
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var cx = w / 2;
        var cy = dc.getHeight() / 2;
        var s = w / 454.0;
        loadFonts(w);
        if (!_cfgReady) { refreshSettings(); }
        var ct = System.getClockTime();

        if (_lowPower) {
            stopAnim();
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
            dc.clear();
            if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
            drawLowPower(dc, cx, cy, s, ct);
            return;
        }

        var nowMs = System.getTimer();
        refreshCaches(ct);
        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0 || subMs > 1200) { subMs = 0; }
        var smoothSec = ct.sec.toFloat() + Metrics.clamp(subMs.toFloat() / 1000.0);

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Outer chapter bezel ring
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(_ringCol, CLEAR);
        dc.drawCircle(cx, cy, (212 * s).toNumber());
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, _acc, 0.25), CLEAR);
        dc.drawCircle(cx, cy, (186 * s).toNumber());

        // 60 precision ticks & luminous baton hour markers
        if (_showTicks) {
            for (var i = 0; i < 60; i++) {
                var a = (i / 60.0) * TWO_PI - PI * 0.5;
                var ca = Math.cos(a);
                var sa = Math.sin(a);
                var isHour = (i % 5 == 0);
                var rOut = (209 * s).toNumber();
                var rIn = isHour ? (190 * s).toNumber() : (201 * s).toNumber();
                dc.setPenWidth(isHour ? (4 * s).toNumber() : 1);
                dc.setColor(isHour ? ((i % 15 == 0) ? _acc : WHITE) : _tickCol, CLEAR);
                dc.drawLine(cx + (rIn * ca).toNumber(), cy + (rIn * sa).toNumber(),
                            cx + (rOut * ca).toNumber(), cy + (rOut * sa).toNumber());
            }
        }

        // Subtle signature + date window at 12 o'clock
        dc.setColor(_acc, CLEAR);
        dc.drawText(cx, (104 * s).toNumber(), pick(_subLblFont, Graphics.FONT_XTINY), "CHRONO", JUST);
        if (_showDate) {
            var dw = (84 * s).toNumber();
            var dh = (26 * s).toNumber();
            var dy = (130 * s).toNumber();
            dc.setColor(_surface, CLEAR);
            dc.fillRoundedRectangle(cx - dw / 2, dy - dh / 2, dw, dh, (5 * s).toNumber());
            dc.setPenWidth(1);
            dc.setColor(Cfg.lerp(_bg, _acc, 0.40), CLEAR);
            dc.drawRoundedRectangle(cx - dw / 2, dy - dh / 2, dw, dh, (5 * s).toNumber());
            dc.setColor(WHITE, CLEAR);
            dc.drawText(cx, dy, pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // 3 classic recessed subdials (left 9h, right 3h 24-hour, bottom 6h)
        var sr = (52 * s).toNumber();
        var leftFrac = (_subLeft == 0) ? (smoothSec / 60.0) : _leftFrac;
        drawSubdial(dc, cx - (102 * s).toNumber(), cy, sr, s, leftFrac, _leftTxt, _leftLbl, true);

        var h24Frac = (ct.hour.toFloat() + ct.min.toFloat() / 60.0) / 24.0;
        drawSubdial(dc, cx + (102 * s).toNumber(), cy, sr, s, h24Frac, ct.hour.format("%02d") + "H", "24H", true);

        drawSubdial(dc, cx, cy + (100 * s).toNumber(), sr, s, _botFrac, _botTxt, _botLbl, true);

        // Main tapered luminous hands
        var hrAng = (((ct.hour % 12) + ct.min / 60.0) / 12.0) * TWO_PI - PI * 0.5;
        var minAng = ((ct.min + smoothSec / 60.0) / 60.0) * TWO_PI - PI * 0.5;
        drawTaperedHand(dc, cx, cy, hrAng.toFloat(), 114.0 * s, 22.0 * s, 7.0 * s, 2.5 * s, WHITE);
        drawTaperedHand(dc, cx, cy, minAng.toFloat(), 168.0 * s, 26.0 * s, 5.2 * s, 2.0 * s, _acc2);

        // Central sweeping chronograph seconds hand with counterweight ring
        var secAng = (smoothSec / 60.0) * TWO_PI - PI * 0.5;
        dc.setPenWidth((2 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.drawLine(cx - (32.0 * s * Math.cos(secAng)).toNumber(),
                    cy - (32.0 * s * Math.sin(secAng)).toNumber(),
                    cx + (186.0 * s * Math.cos(secAng)).toNumber(),
                    cy + (186.0 * s * Math.sin(secAng)).toNumber());
        dc.fillCircle(cx, cy, (8 * s).toNumber());
        dc.setColor(_bg, CLEAR);
        dc.fillCircle(cx, cy, (3 * s).toNumber());
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        var ox = cx + dx;
        var oy = cy + dy;

        if (_aodContent == 0) {
            for (var i = 0; i < 12; i++) {
                var a = (i / 12.0) * TWO_PI - PI * 0.5;
                dc.setPenWidth((i % 3 == 0) ? (3 * s).toNumber() : 1);
                dc.setColor(_accAod, CLEAR);
                dc.drawLine(ox + (182.0 * s * Math.cos(a)).toNumber(), oy + (182.0 * s * Math.sin(a)).toNumber(),
                            ox + (198.0 * s * Math.cos(a)).toNumber(), oy + (198.0 * s * Math.sin(a)).toNumber());
            }
        }
        var hrAng = (((ct.hour % 12) + ct.min / 60.0) / 12.0) * TWO_PI - PI * 0.5;
        var minAng = (ct.min / 60.0) * TWO_PI - PI * 0.5;
        drawTaperedHand(dc, ox, oy, hrAng.toFloat(), 110.0 * s, 14.0 * s, 5.5 * s, 2.0 * s, _whiteAod);
        drawTaperedHand(dc, ox, oy, minAng.toFloat(), 160.0 * s, 18.0 * s, 4.0 * s, 1.8 * s, _accAod);
        dc.setColor(_accAod, CLEAR);
        dc.fillCircle(ox, oy, (5 * s).toNumber());
    }
}
