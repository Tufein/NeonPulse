import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Tempo: athletic sport/running watch face with 5-segment HR zone bar, bold block time
// with seconds readout, animated seconds rail, and 2x2 rounded metric tiles.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps
    private const EASE_MS = 650;
    private const PULSE_MS = 900;
    private const TWO_PI = 6.283185307179586;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const LEFT_J = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RIGHT_J = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xF5F8FA;
    private const ZONE_COLS = [0x60A5FA, 0x38D39F, 0xB8FF2C, 0xFFB020, 0xFF4057];

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Easing for tile bars
    private var _easeStartMs as Number = -1;
    private var _disp as Array<Float> = [0.0, 0.0, 0.0, 0.0];
    private var _start as Array<Float> = [0.0, 0.0, 0.0, 0.0];
    private var _tgt as Array<Float> = [0.0, 0.0, 0.0, 0.0];

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Settings cache
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x090D10;
    private var _surface as Number = 0x131A21;
    private var _muted as Number = 0x8392A2;
    private var _acc as Number = 0xB8FF2C;
    private var _acc2 as Number = 0x2EE6A6;
    private var _borderCol as Number = 0;
    private var _trackCol as Number = 0;
    private var _whiteAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _field1 as Number = 8;
    private var _field2 as Number = 5;
    private var _calGoal as Number = 2400;
    private var _hrMax as Number = 190;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "00:00";
    private var _secStr as String = "00";
    private var _dateStr as String = "";
    private var _hrZone as Number = 0;
    private var _hrStr as String = "--";
    private var _batStr as String = "100%";
    private var _lowBat as Boolean = false;
    private var _tileVals as Array<String> = ["", "", "", ""];
    private var _tileLbls as Array<String> = ["", "", "", ""];

    function initialize() {
        WatchFace.initialize();
        _secAnchorMs = System.getTimer();
        refreshSettings();
    }

    function onShow() as Void {
        _visible = true;
        refreshSettings();
        for (var i = 0; i < 4; i++) { _disp[i] = 0.0; }
        _easeStartMs = -1;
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
        for (var i = 0; i < 4; i++) { _disp[i] = 0.0; }
        _easeStartMs = -1;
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
        _borderCol = Cfg.lerp(_bg, _muted, 0.25);
        _trackCol = Cfg.lerp(_bg, _acc, 0.16);
        _whiteAod = Cfg.dim(WHITE, 0.48);
        _accAod = Cfg.dim(_acc, 0.40);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _field1 = Cfg.num("Field1", 8);
        _field2 = Cfg.num("Field2", 5);
        _calGoal = Cfg.num("CalGoal", 2400);
        _hrMax = Cfg.num("HrMax", 190);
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
        _timeFont = vfont(true, 84.0, w);
        _secFont = vfont(true, 28.0, w);
        _dateFont = vfont(true, 15.0, w);
        _valFont = vfont(true, 22.0, w);
        _lblFont = vfont(false, 11.0, w);
        _aodFont = vfont(true, 92.0, w);
    }

    private function vfont(bold as Boolean, size as Float, w as Number) as VectorFont? {
        var faces = bold ? ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"]
                         : ["RobotoCondensedRegular", "RobotoCondensedBold", "RobotoRegular"];
        return Graphics.getVectorFont({ :face => faces, :size => (size * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function metricFrac(id as Number) as Float {
        if (id == 1) { return Metrics.clamp(System.getSystemStats().battery / 100.0); }
        if (id == 2) { return Metrics.stepsFrac(0); }
        if (id == 3) { return Metrics.hrFrac(_hrMax); }
        if (id == 4) { return Metrics.ringFrac(2, _calGoal); }
        if (id == 5) { return Metrics.ringFrac(3, _calGoal); }
        if (id == 6) { return Metrics.ringFrac(4, _calGoal); }
        if (id == 7) { return Metrics.ringFrac(5, _calGoal); }
        if (id == 8) { return Metrics.ringFrac(6, _calGoal); }
        return 0.5;
    }

    private function refreshCaches(ct as System.ClockTime, nowMs as Number) as Void {
        var key = ct.hour * 60 + ct.min;
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
            _timeStr = Metrics.fmtClock(ct.hour, ct.min, is24);
            if (_showDate) { _dateStr = Metrics.dateLabel(_dateFormat); }
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            _secStr = ct.sec.format("%02d");
            var hr = Metrics.heartRate();
            _hrStr = (hr != null) ? hr.toString() : "--";
            _hrZone = Metrics.hrZone(hr, _hrMax);
            _batStr = Metrics.batteryPct().toString() + "%";
            _lowBat = Metrics.lowBattery();

            var info = ActivityMonitor.getInfo();
            var cal = (info.calories != null) ? (info.calories as Number) : 0;
            var d1 = (_field1 > 0) ? Metrics.field(_field1) : ["--", ""];
            var d2 = (_field2 > 0) ? Metrics.field(_field2) : ["--", ""];

            _tileVals[0] = d1[0];
            _tileLbls[0] = d1[1];
            _tileVals[1] = _hrStr;
            _tileLbls[1] = (_hrZone > 0) ? ("HR Z" + _hrZone.toString()) : "BPM";
            _tileVals[2] = cal.toString();
            _tileLbls[2] = "KCAL";
            _tileVals[3] = d2[0];
            _tileLbls[3] = d2[1];

            var nf = [
                metricFrac(_field1),
                Metrics.hrFrac(_hrMax),
                Metrics.clamp(cal.toFloat() / ((_calGoal > 0) ? _calGoal.toFloat() : 2400.0)),
                metricFrac(_field2)
            ];
            var chg = (_easeStartMs < 0);
            for (var i = 0; i < 4; i++) {
                if ((nf[i] - _tgt[i]).abs() > 0.002) { chg = true; }
            }
            if (chg) {
                for (var i = 0; i < 4; i++) {
                    _start[i] = _disp[i];
                    _tgt[i] = nf[i];
                }
                _easeStartMs = nowMs;
            }
        }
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
        refreshCaches(ct, nowMs);

        var el = nowMs - _easeStartMs;
        if (_easeStartMs < 0 || el >= EASE_MS || el < 0) {
            for (var i = 0; i < 4; i++) { _disp[i] = _tgt[i]; }
        } else {
            var p = el.toFloat() / EASE_MS.toFloat();
            var inv = 1.0 - p;
            var e = 1.0 - inv * inv * inv;
            for (var i = 0; i < 4; i++) { _disp[i] = _start[i] + (_tgt[i] - _start[i]) * e; }
        }

        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0 || subMs > 1200) { subMs = 0; }
        var smoothSec = ct.sec.toFloat() + Metrics.clamp(subMs.toFloat() / 1000.0);
        var pulse = (0.5 - 0.5 * Math.cos(((nowMs % PULSE_MS).toFloat() / PULSE_MS.toFloat()) * TWO_PI)).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Top 5-zone HR bar
        var zW = (34 * s).toNumber();
        var zGap = (6 * s).toNumber();
        var zTotal = 5 * zW + 4 * zGap;
        var zx0 = cx - zTotal / 2;
        var zy = (56 * s).toNumber();
        for (var z = 0; z < 5; z++) {
            var active = (_hrZone == z + 1);
            var h = active ? (12 * s).toNumber() : (7 * s).toNumber();
            var zCol = ZONE_COLS[z] as Number;
            dc.setColor(active ? Cfg.lerp(zCol, WHITE, 0.25 * pulse) : Cfg.lerp(_bg, zCol, 0.28), CLEAR);
            dc.fillRoundedRectangle(zx0 + z * (zW + zGap), zy - h / 2, zW, h, (3 * s).toNumber());
        }

        // Date header
        if (_showDate) {
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx, (86 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // Big athletic time + seconds pill badge on right (spaced cleanly for 23:59)
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx - (38 * s).toNumber(), (152 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        var sx = cx + (108 * s).toNumber();
        var sy = (156 * s).toNumber();
        var sw = (54 * s).toNumber();
        var sh = (46 * s).toNumber();
        dc.setColor(_surface, CLEAR);
        dc.fillRoundedRectangle(sx - sw / 2, sy - sh / 2, sw, sh, (10 * s).toNumber());
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, _acc, 0.45), CLEAR);
        dc.drawRoundedRectangle(sx - sw / 2, sy - sh / 2, sw, sh, (10 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.drawText(sx, sy, pick(_secFont, Graphics.FONT_SMALL), _secStr, JUST);

        // Full-width smooth seconds progress rail across center seam
        var railW = (288 * s).toNumber();
        var railX = cx - railW / 2;
        var railY = (206 * s).toNumber();
        var railH = (5 * s).toNumber();
        if (railH < 3) { railH = 3; }
        dc.setColor(_trackCol, CLEAR);
        dc.fillRoundedRectangle(railX, railY, railW, railH, railH / 2);
        var fillW = (railW * (smoothSec / 60.0)).toNumber();
        if (fillW < railH) { fillW = railH; }
        dc.setColor(_acc, CLEAR);
        dc.fillRoundedRectangle(railX, railY, fillW, railH, railH / 2);

        // 2x2 rounded metric tiles
        var tw = (138 * s).toNumber();
        var th = (68 * s).toNumber();
        var tGapX = (12 * s).toNumber();
        var tGapY = (10 * s).toNumber();
        var tx0 = cx - tw - tGapX / 2;
        var ty0 = (224 * s).toNumber();
        for (var i = 0; i < 4; i++) {
            var colIdx = i % 2;
            var rowIdx = i / 2;
            var tx = tx0 + colIdx * (tw + tGapX);
            var ty = ty0 + rowIdx * (th + tGapY);
            var accentTile = (i == 1) ? 0xFF4057 : ((i == 0) ? _acc : ((i == 2) ? _acc2 : 0x60A5FA));

            dc.setColor(_surface, CLEAR);
            dc.fillRoundedRectangle(tx, ty, tw, th, (12 * s).toNumber());
            dc.setPenWidth(1);
            dc.setColor(_borderCol, CLEAR);
            dc.drawRoundedRectangle(tx, ty, tw, th, (12 * s).toNumber());

            dc.setColor(_muted, CLEAR);
            dc.drawText(tx + (14 * s).toNumber(), ty + (20 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _tileLbls[i], LEFT_J);
            dc.setColor(WHITE, CLEAR);
            dc.drawText(tx + tw - (14 * s).toNumber(), ty + (26 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _tileVals[i], RIGHT_J);

            // Bottom eased meter bar inside tile
            var bx = tx + (14 * s).toNumber();
            var bw = tw - (28 * s).toNumber();
            var by = ty + th - (14 * s).toNumber();
            var bh = (5 * s).toNumber();
            dc.setColor(Cfg.lerp(_bg, accentTile, 0.22), CLEAR);
            dc.fillRoundedRectangle(bx, by, bw, bh, 2);
            var fw = (bw * Metrics.clamp(_disp[i])).toNumber();
            if (fw > 2) {
                dc.setColor(accentTile, CLEAR);
                dc.fillRoundedRectangle(bx, by, fw, bh, 2);
            }
        }

        // Bottom battery strip
        dc.setColor(_lowBat ? 0xFF4057 : _muted, CLEAR);
        dc.drawText(cx, (396 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "BATTERY " + _batStr, JUST);
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        refreshCaches(ct, System.getTimer());
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        dc.setColor(_whiteAod, CLEAR);
        dc.drawText(cx + dx, cy - (12 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        if (_aodContent == 0) {
            dc.setColor(_accAod, CLEAR);
            dc.drawText(cx + dx, cy + (54 * s).toNumber() + dy, pick(_secFont, Graphics.FONT_SMALL),
                        _hrStr + " BPM  |  " + _batStr, JUST);
        }
    }
}
