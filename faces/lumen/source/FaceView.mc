import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Lumen: oversized kinetic editorial poster typography with zero rings and zero boxes.
// Full-bleed rising 60-second liquid color veil behind colossal dual-tone 148px stacked numerals
// for instant effortless legibility in any lighting.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps silky rising color tide
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const WAVE_N = 15;

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Fonts
    private var _fontW as Number = -1;
    private var _giantFont as VectorFont? = null;
    private var _metaFont as VectorFont? = null;
    private var _botFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0xF5EFE4;
    private var _veil as Number = 0xE8D8BE;
    private var _veilLine as Number = 0xE64A2B;
    private var _hrCol as Number = 0x151412;
    private var _minCol as Number = 0xE64A2B;
    private var _muted as Number = 0x6B6257;
    private var _aodWhite as Number = 0;
    private var _aodAcc as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showVeil as Boolean = true;
    private var _topField as Number = 1;
    private var _bottomField as Number = 3;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _hrStr as String = "10";
    private var _minStr as String = "09";
    private var _dateStr as String = "SUN 22 NOV";
    private var _topTxt as String = "86% BAT";
    private var _botTxt as String = "62 BPM";
    private var _batStr as String = "86%";

    // Pre-allocated wave polygon for rising color tide (zero per-frame alloc)
    private var _veilPts as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        _secAnchorMs = System.getTimer();
        _veilPts = new Array<Array<Numeric>>[WAVE_N + 2];
        for (var i = 0; i < WAVE_N + 2; i++) {
            _veilPts[i] = [0.0, 0.0];
        }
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
        var pal = Cfg.palette();
        _bg = pal[0];
        _veil = pal[1];
        _veilLine = pal[2];
        _hrCol = pal[3];
        _minCol = pal[4];
        _muted = pal[5];
        _aodWhite = Cfg.dim(0xF5EFE4, 0.48);
        _aodAcc = Cfg.dim(pal[6], 0.44);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showVeil = Cfg.flag("ShowVeil", true);
        _topField = Cfg.num("TopField", 1);
        _bottomField = Cfg.num("BottomField", 3);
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
        _giantFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoMedium"], :size => (148.0 * w / 454.0).toNumber() });
        _metaFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (15.0 * w / 454.0).toNumber() });
        _botFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold"], :size => (18.0 * w / 454.0).toNumber() });
        _aodFont = Graphics.getVectorFont({ :face => ["RobotoCondensedBold", "RobotoRegular"], :size => (126.0 * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function updateTime(ct as System.ClockTime) as Void {
        var key = ct.hour * 60 + ct.min;
        if (key == _lastTimeKey) { return; }
        _lastTimeKey = key;
        var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
        var h = ct.hour;
        if (!is24) {
            h = h % 12;
            if (h == 0) { h = 12; }
            _hrStr = h.format("%02d");
        } else {
            _hrStr = h.format("%02d");
        }
        _minStr = ct.min.format("%02d");
        if (_showDate) {
            _dateStr = Metrics.dateLabel(_dateFormat);
        }
    }

    private function refreshMetrics(ct as System.ClockTime) as Void {
        if (ct.sec == _lastMetricSec) { return; }
        _lastMetricSec = ct.sec;
        _batStr = Metrics.batteryPct().toString() + "%";
        if (_topField > 0) {
            var d1 = Metrics.field(_topField);
            _topTxt = d1[0] + " " + d1[1];
        } else {
            _topTxt = "";
        }
        if (_bottomField > 0) {
            var d2 = Metrics.field(_bottomField);
            _botTxt = d2[0] + " " + d2[1];
        } else {
            _botTxt = "";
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
        updateTime(ct);
        refreshMetrics(ct);
        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0 || subMs > 1200) { subMs = 0; }
        var smoothSec = ct.sec.toFloat() + Metrics.clamp(subMs.toFloat() / 1000.0);
        var secFrac = Metrics.clamp(smoothSec / 60.0);

        dc.setColor(_hrCol, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Full-bleed rising kinetic 60-second liquid color veil (no rings!)
        if (_showVeil) {
            var waterY = (430.0 - secFrac * 406.0) * s;
            var stepX = w.toFloat() / (WAVE_N - 1).toFloat();
            var ph = smoothSec * 2.2;
            for (var i = 0; i < WAVE_N; i++) {
                var nx = i.toFloat() / (WAVE_N - 1).toFloat();
                var wy = waterY + 6.0 * s * Math.sin(nx * 6.283185 + ph).toFloat();
                var pt = _veilPts[i];
                pt[0] = i.toFloat() * stepX;
                pt[1] = wy;
            }
            var pR = _veilPts[WAVE_N]; pR[0] = w.toFloat(); pR[1] = w.toFloat();
            var pL = _veilPts[WAVE_N + 1]; pL[0] = 0.0; pL[1] = w.toFloat();
            dc.setColor(_veil, CLEAR);
            dc.fillPolygon(_veilPts as Array<Point2D>);

            // Crisp hairline meniscus crest riding the rising color veil
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(_veilLine, CLEAR);
            for (var j = 1; j < WAVE_N; j++) {
                var a = _veilPts[j - 1];
                var b = _veilPts[j];
                dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                            (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
            }
        }

        // Top editorial micro-header
        if (_showDate) {
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx, (44 * s).toNumber(), pick(_metaFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }
        if (_topTxt.length() > 0) {
            dc.setColor(_hrCol, CLEAR);
            dc.drawText(cx, (66 * s).toNumber(), pick(_metaFont, Graphics.FONT_XTINY), _topTxt, JUST);
        }

        // COLOSSAL 148px stacked dual-tone editorial numerals
        var fBig = pick(_giantFont, Graphics.FONT_NUMBER_THAI_HOT);
        dc.setColor(_hrCol, CLEAR);
        dc.drawText(cx, (158 * s).toNumber(), fBig, _hrStr, JUST);
        dc.setColor(_minCol, CLEAR);
        dc.drawText(cx, (292 * s).toNumber(), fBig, _minStr, JUST);

        // Clean bottom pole metric (no pill, pure editorial type)
        if (_botTxt.length() > 0) {
            dc.setColor(_hrCol, CLEAR);
            dc.drawText(cx, (396 * s).toNumber(), pick(_botFont, Graphics.FONT_SMALL), _botTxt, JUST);
        }
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateTime(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        var fAod = pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT);
        dc.setColor(_aodWhite, CLEAR);
        dc.drawText(cx + dx, cy - (62 * s).toNumber() + dy, fAod, _hrStr, JUST);
        dc.setColor(_aodAcc, CLEAR);
        dc.drawText(cx + dx, cy + (54 * s).toNumber() + dy, fAod, _minStr, JUST);
        if (_aodContent == 0) {
            dc.setColor(_aodWhite, CLEAR);
            dc.drawText(cx + dx, cy + (136 * s).toNumber() + dy, pick(_metaFont, Graphics.FONT_XTINY), _batStr, JUST);
        }
    }
}
