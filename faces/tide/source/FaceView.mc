import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Tide: illustrated layered coastal horizon with open gradient sky, wide serene Roboto time,
// three parallax rolling filled ocean wave swells shaped by live weather/elevation trend,
// bobbing buoy marker, sunrise/sunset markers, and deep-sea telemetry readouts.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps silky coastal swells
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const LEFT_VC = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RIGHT_VC = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const WAVE_N = 17;

    // Lifecycle
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _metaFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Palette & settings
    private var _cfgReady as Boolean = false;
    private var _skyTop as Number = 0x133042;
    private var _skyBot as Number = 0x397B90;
    private var _sunOrb as Number = 0xF5D28C;
    private var _crest as Number = 0x9BEBEE;
    private var _wave1 as Number = 0x1D596E;
    private var _wave2 as Number = 0x10384A;
    private var _wave3 as Number = 0x071C29;
    private var _skyInk as Number = 0xF2FAFC;
    private var _skyMuted as Number = 0xAED4E0;
    private var _seaInk as Number = 0xECF8FA;
    private var _seaMuted as Number = 0x86B4C4;
    private var _buoy as Number = 0xFFB84D;
    private var _aodWhite as Number = 0;
    private var _aodAcc as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _curveSource as Number = 0;
    private var _field1 as Number = 2;
    private var _field2 as Number = 1;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings & wave curve (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _timeStr as String = "10:09";
    private var _dateStr as String = "SUN 22 NOV";
    private var _tempStr as String = "--";
    private var _riseStr as String = "06:00";
    private var _setStr as String = "20:00";
    private var _f1Val as String = "--";
    private var _f1Lbl as String = "STEPS";
    private var _f2Val as String = "--";
    private var _f2Lbl as String = "BAT";
    private var _curve as Array<Float>;

    // Pre-allocated polygon for filled ocean wave layer (zero per-frame alloc)
    private var _poly as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        _animAnchorMs = System.getTimer();
        _curve = new Array<Float>[WAVE_N];
        for (var i = 0; i < WAVE_N; i++) { _curve[i] = 0.5; }
        _poly = new Array<Array<Numeric>>[WAVE_N + 2];
        for (var j = 0; j < WAVE_N + 2; j++) { _poly[j] = [0.0, 0.0]; }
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
        _animAnchorMs = System.getTimer();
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
        _skyTop = pal[0];
        _skyBot = pal[1];
        _sunOrb = pal[2];
        _crest = pal[3];
        _wave1 = pal[4];
        _wave2 = pal[5];
        _wave3 = pal[6];
        _skyInk = pal[7];
        _skyMuted = pal[8];
        _seaInk = pal[9];
        _seaMuted = pal[10];
        _buoy = pal[11];
        _aodWhite = Cfg.dim(0xF2FAFC, 0.46);
        _aodAcc = Cfg.dim(pal[12], 0.42);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _curveSource = Cfg.num("CurveSource", 0);
        _field1 = Cfg.num("Field1", 2);
        _field2 = Cfg.num("Field2", 1);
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
        _timeFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoMedium"], :size => (86.0 * w / 454.0).toNumber() });
        _metaFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (17.0 * w / 454.0).toNumber() });
        _valFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular"], :size => (22.0 * w / 454.0).toNumber() });
        _lblFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoCondensedRegular"], :size => (12.0 * w / 454.0).toNumber() });
        _aodFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoMedium"], :size => (76.0 * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fb as FontType) as FontType {
        return (v != null) ? v : fb;
    }

    private function updateCaches(ct as System.ClockTime) as Void {
        var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
        var key = ct.hour * 60 + ct.min;
        if (key != _lastTimeKey) {
            _lastTimeKey = key;
            _timeStr = Metrics.fmtClock(ct.hour, ct.min, is24);
            if (_showDate) {
                _dateStr = Metrics.dateLabel(_dateFormat);
            }
            var dl = Metrics.daylightInfo(is24);
            _riseStr = dl[1] as String;
            _setStr = dl[2] as String;
            Metrics.fillCurve(_curve, _curveSource);
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            _tempStr = Metrics.temperatureStr();
            if (_field1 > 0) {
                var d1 = Metrics.field(_field1);
                _f1Val = d1[0]; _f1Lbl = d1[1];
            } else { _f1Val = ""; _f1Lbl = ""; }
            if (_field2 > 0) {
                var d2 = Metrics.field(_field2);
                _f2Val = d2[0]; _f2Lbl = d2[1];
            } else { _f2Val = ""; _f2Lbl = ""; }
        }
    }

    private function drawWaveLayer(dc as Dc, w as Number, s as Float,
                                   yBase as Float, curveAmp as Float,
                                   swellAmp as Float, freq as Float, phase as Float,
                                   fillCol as Number, drawCrest as Boolean) as Float {
        var stepX = w.toFloat() / (WAVE_N - 1).toFloat();
        var buoyY = yBase * s;
        for (var i = 0; i < WAVE_N; i++) {
            var nx = i.toFloat() / (WAVE_N - 1).toFloat();
            var cOff = (_curve[i] - 0.5) * curveAmp;
            var sw = swellAmp * Math.sin(nx * freq + phase).toFloat();
            var wy = (yBase - cOff + sw) * s;
            var pt = _poly[i];
            pt[0] = i.toFloat() * stepX;
            pt[1] = wy;
            if (i == 8) { buoyY = wy; }
        }
        var pR = _poly[WAVE_N]; pR[0] = w.toFloat(); pR[1] = w.toFloat();
        var pL = _poly[WAVE_N + 1]; pL[0] = 0.0; pL[1] = w.toFloat();
        dc.setColor(fillCol, CLEAR);
        dc.fillPolygon(_poly as Array<Point2D>);

        if (drawCrest) {
            dc.setPenWidth((3 * s).toNumber());
            dc.setColor(_crest, CLEAR);
            for (var j = 1; j < WAVE_N; j++) {
                var a = _poly[j - 1];
                var b = _poly[j];
                dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                            (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
            }
        }
        return buoyY;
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
        updateCaches(ct);
        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var tSec = animMs.toFloat() / 1000.0;

        dc.setColor(_skyInk, _skyTop);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Open coastal sky gradient (16 smooth horizontal bands)
        var skyH = (264 * s).toNumber();
        var bands = 16;
        var bh = skyH / bands + 2;
        for (var b = 0; b < bands; b++) {
            var frac = b.toFloat() / (bands - 1).toFloat();
            dc.setColor(Cfg.lerp(_skyTop, _skyBot, frac), CLEAR);
            dc.fillRectangle(0, (b * skyH) / bands, w, bh);
        }

        // Soft coastal sun disc neatly clear of time numerals
        var sunX = (348 * s).toNumber();
        var sunY = (92 * s).toNumber();
        dc.setColor(Cfg.lerp(_skyBot, _sunOrb, 0.32), CLEAR);
        dc.fillCircle(sunX, sunY, (22 * s).toNumber());
        dc.setColor(_sunOrb, CLEAR);
        dc.fillCircle(sunX, sunY, (13 * s).toNumber());

        // Crisp date & temperature header floating cleanly in sky
        var headerTxt = _showDate ? (_dateStr + "  ·  " + _tempStr) : _tempStr;
        dc.setColor(_skyMuted, CLEAR);
        dc.drawText(cx, (68 * s).toNumber(), pick(_metaFont, Graphics.FONT_XTINY), headerTxt, JUST);

        // Wide calm RobotoRegular time floating in open sky
        dc.setColor(_skyInk, CLEAR);
        dc.drawText(cx, (150 * s).toNumber(), pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);

        // Three parallax filled ocean wave swells driven by live trend + smooth harmonic roll
        drawWaveLayer(dc, w, s, 234.0, 26.0, 9.0, 5.2, -tSec * 0.85, _wave1, true);
        var midBuoyY = drawWaveLayer(dc, w, s, 268.0, 18.0, 11.0, 6.4, tSec * 1.35 + 1.4, _wave2, false);
        drawWaveLayer(dc, w, s, 304.0, 10.0, 7.0, 7.8, -tSec * 1.85 + 2.6, _wave3, false);

        // Bobbing coastal marker buoy riding the middle swell crest
        var buoyX = cx + (18.0 * Math.sin(tSec * 0.9).toFloat() * s).toNumber();
        var buoyY = midBuoyY.toNumber() - (4 * s).toNumber();
        dc.setColor(_buoy, CLEAR);
        dc.fillCircle(buoyX, buoyY, (7 * s).toNumber());
        dc.setColor(_crest, CLEAR);
        dc.fillCircle(buoyX, buoyY, (3 * s).toNumber());

        // Sunrise / Sunset + swell curve label nestled on deep sea horizon
        dc.setColor(_seaMuted, CLEAR);
        dc.drawText((56 * s).toNumber(), (326 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "UP " + _riseStr, LEFT_VC);
        dc.drawText(cx, (326 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), (_curveSource == 1) ? "ELEV SWELL" : "TEMP SWELL", JUST);
        dc.drawText((398 * s).toNumber(), (326 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "DN " + _setStr, RIGHT_VC);

        // Bottom coastal telemetry readouts in calm deep sea trough
        if (_field1 > 0) {
            dc.setColor(_seaInk, CLEAR);
            dc.drawText((146 * s).toNumber(), (368 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _f1Val, JUST);
            dc.setColor(_seaMuted, CLEAR);
            dc.drawText((146 * s).toNumber(), (390 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f1Lbl, JUST);
        }
        if (_field2 > 0) {
            dc.setColor(_seaInk, CLEAR);
            dc.drawText((308 * s).toNumber(), (368 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _f2Val, JUST);
            dc.setColor(_seaMuted, CLEAR);
            dc.drawText((308 * s).toNumber(), (390 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _f2Lbl, JUST);
        }
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateCaches(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        dc.setColor(_aodWhite, CLEAR);
        dc.drawText(cx + dx, cy - (16 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        if (_aodContent == 0) {
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(_aodAcc, CLEAR);
            var wy = cy + (34 * s).toNumber() + dy;
            dc.drawLine(cx - (84 * s).toNumber() + dx, wy, cx + (84 * s).toNumber() + dx, wy);
            dc.drawText(cx + dx, cy + (62 * s).toNumber() + dy, pick(_valFont, Graphics.FONT_SMALL), _tempStr, JUST);
        }
    }
}
