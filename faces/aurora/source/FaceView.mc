import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Aurora: minimalist aesthetic digital face with soft layered concentric glow rings,
// orbiting seconds glow bead, crisp centered digital time, date pill, and single metric.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps
    private const BREATH_MS = 4200;
    private const EASE_MS = 700;
    private const TWO_PI = 6.283185307179586;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xF4F7FC;

    // Lifecycle & animation
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Eased ring fractions
    private var _easeStartMs as Number = -1;
    private var _dispMain as Float = 0.0;
    private var _dispBat as Float = 0.0;
    private var _startMain as Float = 0.0;
    private var _startBat as Float = 0.0;
    private var _tgtMain as Float = 0.0;
    private var _tgtBat as Float = 0.0;

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Cached settings & colors
    private var _cfgReady as Boolean = false;
    private var _bg as Number = 0x080C14;
    private var _surface as Number = 0x101828;
    private var _muted as Number = 0x7E8DA3;
    private var _acc as Number = 0x38F2D6;
    private var _acc2 as Number = 0x3B9EFF;
    private var _trackOuter as Number = 0;
    private var _trackInner as Number = 0;
    private var _haloSoft as Number = 0;
    private var _pillBorder as Number = 0;
    private var _whiteAod as Number = 0;
    private var _accAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _ringMetric as Number = 0;
    private var _bottomField as Number = 3;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings (refreshed <= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "00:00";
    private var _ampmStr as String = "";
    private var _dateStr as String = "";
    private var _botVal as String = "--";
    private var _botLbl as String = "BPM";
    private var _lowBat as Boolean = false;
    private var _batPct as Number = 0;

    function initialize() {
        WatchFace.initialize();
        var now = System.getTimer();
        _animAnchorMs = now;
        _secAnchorMs = now;
        refreshSettings();
    }

    function onShow() as Void {
        _visible = true;
        refreshSettings();
        _dispMain = 0.0;
        _dispBat = 0.0;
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
        _dispMain = 0.0;
        _dispBat = 0.0;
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
        var now = System.getTimer();
        _animAnchorMs = now;
        _secAnchorMs = now;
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
        _trackOuter = Cfg.lerp(_bg, _acc, 0.14);
        _trackInner = Cfg.lerp(_bg, _acc2, 0.12);
        _haloSoft = Cfg.lerp(_bg, _acc, 0.09);
        _pillBorder = Cfg.lerp(_bg, _acc, 0.30);
        _whiteAod = Cfg.dim(WHITE, 0.48);
        _accAod = Cfg.dim(_acc, 0.38);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showSeconds = Cfg.flag("ShowSeconds", true);
        _ringMetric = Cfg.num("RingMetric", 0);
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
        _timeFont = vfont(true, 96.0, w);
        _dateFont = vfont(false, 18.0, w);
        _valFont = vfont(true, 22.0, w);
        _lblFont = vfont(false, 12.0, w);
        _aodFont = vfont(true, 88.0, w);
    }

    private function vfont(bold as Boolean, size as Float, w as Number) as VectorFont? {
        var faces = bold ? ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"]
                         : ["RobotoCondensedRegular", "RobotoCondensedBold", "RobotoRegular"];
        return Graphics.getVectorFont({ :face => faces, :size => (size * w / 454.0).toNumber() });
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
            _ampmStr = (h >= 12) ? "PM" : "AM";
            h = h % 12;
            if (h == 0) { h = 12; }
            _timeStr = h.format("%d") + ":" + ct.min.format("%02d");
        } else {
            _ampmStr = "";
            _timeStr = h.format("%02d") + ":" + ct.min.format("%02d");
        }
        if (_showDate) {
            _dateStr = Metrics.dateLabel(_dateFormat);
        }
    }

    private function refreshMetrics(ct as System.ClockTime, nowMs as Number) as Void {
        if (ct.sec == _lastMetricSec) { return; }
        _lastMetricSec = ct.sec;
        var nm = Metrics.ringFrac(_ringMetric, 2400);
        var nb = Metrics.clamp(System.getSystemStats().battery / 100.0);
        _batPct = Metrics.batteryPct();
        _lowBat = Metrics.lowBattery();
        if (_bottomField > 0) {
            var d = Metrics.field(_bottomField);
            _botVal = d[0];
            _botLbl = d[1];
        } else {
            _botVal = "";
            _botLbl = "";
        }
        if (_easeStartMs < 0 || (nm - _tgtMain).abs() > 0.002 || (nb - _tgtBat).abs() > 0.002) {
            _startMain = _dispMain;
            _startBat = _dispBat;
            _tgtMain = nm;
            _tgtBat = nb;
            _easeStartMs = nowMs;
        }
    }

    private function drawSafeArc(dc as Dc, cx as Number, cy as Number, r as Number,
                                 startDeg as Float, spanDeg as Float) as Void {
        if (spanDeg < 1.0) { return; }
        var endDeg = startDeg - spanDeg;
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, startDeg.toNumber(), endDeg.toNumber());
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
        refreshMetrics(ct, nowMs);

        // Ease progress rings
        var el = nowMs - _easeStartMs;
        if (_easeStartMs < 0 || el >= EASE_MS || el < 0) {
            _dispMain = _tgtMain;
            _dispBat = _tgtBat;
        } else {
            var p = el.toFloat() / EASE_MS.toFloat();
            var inv = 1.0 - p;
            var e = 1.0 - inv * inv * inv;
            _dispMain = _startMain + (_tgtMain - _startMain) * e;
            _dispBat = _startBat + (_tgtBat - _startBat) * e;
        }

        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0 || subMs > 1200) { subMs = 0; }
        var smoothSec = ct.sec.toFloat() + Metrics.clamp(subMs.toFloat() / 1000.0);

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var bp = (animMs % BREATH_MS).toFloat() / BREATH_MS.toFloat();
        var breath = (0.5 - 0.5 * Math.cos(bp * TWO_PI)).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Soft ambient glow halo behind dial center (layered thin circles)
        var haloR = ((146.0 + 10.0 * breath) * s).toNumber();
        dc.setPenWidth((28 * s).toNumber());
        dc.setColor(_haloSoft, CLEAR);
        dc.drawCircle(cx, cy, haloR);
        dc.setPenWidth((12 * s).toNumber());
        dc.setColor(Cfg.lerp(_bg, _acc2, 0.08 + 0.07 * breath), CLEAR);
        dc.drawCircle(cx, cy, (124 * s).toNumber());

        // Outer metric ring (r = 198, gap at bottom)
        var rOut = (198 * s).toNumber();
        var wOut = (10 * s).toNumber();
        if (wOut < 4) { wOut = 4; }
        dc.setPenWidth(wOut + (10 * s).toNumber());
        dc.setColor(Cfg.lerp(_bg, _acc, 0.08 + 0.06 * breath), CLEAR);
        drawSafeArc(dc, cx, cy, rOut, 225.0, 270.0 * _dispMain);
        dc.setPenWidth(wOut);
        dc.setColor(_trackOuter, CLEAR);
        drawSafeArc(dc, cx, cy, rOut, 225.0, 270.0);
        dc.setColor(_acc, CLEAR);
        drawSafeArc(dc, cx, cy, rOut, 225.0, 270.0 * _dispMain);

        // Middle battery ring (r = 176, paired softer arc)
        var rMid = (176 * s).toNumber();
        var wMid = (6 * s).toNumber();
        if (wMid < 3) { wMid = 3; }
        var batCol = _lowBat ? 0xFF4D6A : _acc2;
        dc.setPenWidth(wMid);
        dc.setColor(_trackInner, CLEAR);
        drawSafeArc(dc, cx, cy, rMid, 225.0, 270.0);
        dc.setColor(batCol, CLEAR);
        drawSafeArc(dc, cx, cy, rMid, 225.0, 270.0 * _dispBat);

        // Inner breathing hairline ring
        dc.setPenWidth(1);
        dc.setColor(Cfg.lerp(_bg, _acc, 0.20 + 0.22 * breath), CLEAR);
        dc.drawCircle(cx, cy, (152 * s).toNumber());

        // Orbiting glowing seconds bead on r = 152
        if (_showSeconds) {
            var ang = (smoothSec / 60.0) * TWO_PI - 1.57079632679;
            var px = cx + (152.0 * s * Math.cos(ang)).toNumber();
            var py = cy + (152.0 * s * Math.sin(ang)).toNumber();
            dc.setColor(Cfg.lerp(_bg, _acc, 0.30), CLEAR);
            dc.fillCircle(px, py, (10 * s).toNumber());
            dc.setColor(Cfg.lerp(_bg, _acc, 0.65), CLEAR);
            dc.fillCircle(px, py, (6 * s).toNumber());
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(px, py, (3 * s).toNumber());
        }

        // Date pill above time
        if (_showDate) {
            var pw = (140 * s).toNumber();
            var ph = (30 * s).toNumber();
            var pyDate = (132 * s).toNumber();
            dc.setColor(_surface, CLEAR);
            dc.fillRoundedRectangle(cx - pw / 2, pyDate - ph / 2, pw, ph, ph / 2);
            dc.setPenWidth(1);
            dc.setColor(_pillBorder, CLEAR);
            dc.drawRoundedRectangle(cx - pw / 2, pyDate - ph / 2, pw, ph, ph / 2);
            dc.setColor(Cfg.lerp(WHITE, _acc, 0.30), CLEAR);
            dc.drawText(cx, pyDate, pick(_dateFont, Graphics.FONT_XTINY), _dateStr, JUST);
        }

        // Crisp central digital time
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx, (218 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        if (_ampmStr.length() > 0) {
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx, (268 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _ampmStr, JUST);
        }

        // Minimal bottom stat nestled inside bottom ring gap
        if (_bottomField > 0) {
            var by = (314 * s).toNumber();
            dc.setColor(_acc, CLEAR);
            dc.drawText(cx, by, pick(_valFont, Graphics.FONT_SMALL), _botVal, JUST);
            dc.setColor(_muted, CLEAR);
            dc.drawText(cx, by + (22 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _botLbl, JUST);
        }

        // Bottom battery micro readout
        dc.setColor(_lowBat ? 0xFF4D6A : _muted, CLEAR);
        dc.drawText(cx, (396 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _batPct + "%", JUST);
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateTime(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_aodContent == 0) {
            dc.setPenWidth((3 * s).toNumber());
            dc.setColor(_accAod, CLEAR);
            dc.drawCircle(cx + dx, cy + dy, (176 * s).toNumber());
        }
        dc.setColor(_whiteAod, CLEAR);
        dc.drawText(cx + dx, cy + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
    }
}
