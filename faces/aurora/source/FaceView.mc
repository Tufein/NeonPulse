import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Aurora: organic multi-layer flowing northern lights curtains over a calm Arctic fjord silhouette,
// zero circular rings, asymmetric wide Roboto typography, horizontal goal bar, and drifting shimmer dust.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67; // ~15 fps fluid aurora motion
    private const EASE_MS = 750;
    private const TWO_PI = 6.283185307179586;
    private const HALF_PI = 1.5707963267948966;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const LEFT_VC = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const RIGHT_VC = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CENTER_VC = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    private const CURTAIN_N = 15;
    private const PARTICLE_X = [68, 108, 148, 186, 224, 266, 306, 344, 382, 130, 290, 208];
    private const PARTICLE_Y = [92, 146, 78, 128, 66, 152, 86, 134, 102, 186, 174, 198];
    private const PARTICLE_P = [0.0, 1.1, 2.3, 0.7, 3.4, 1.8, 4.2, 2.9, 5.1, 0.4, 3.8, 2.0];
    private const GOAL_LABELS = ["STEPS", "BATTERY", "KCAL", "ACTIVE", "BODY", "FLOORS", "DIST"];

    // Lifecycle & animation
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;
    private var _dialStyle as Number = 0;
    private var _handPoly as Array<Array<Numeric>>;

    // Eased goal bar fraction
    private var _easeStartMs as Number = -1;
    private var _dispGoal as Float = 0.0;
    private var _startGoal as Float = 0.0;
    private var _tgtGoal as Float = 0.0;

    // Fonts
    private var _fontW as Number = -1;
    private var _hrFont as VectorFont? = null;
    private var _minFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _aodFont as VectorFont? = null;

    // Cached palette & settings
    private var _cfgReady as Boolean = false;
    private var _skyTop as Number = 0x040B14;
    private var _skyLow as Number = 0x0A2430;
    private var _rib1 as Number = 0x1DF2A4;
    private var _rib2 as Number = 0x00C4D4;
    private var _rib3 as Number = 0x7A6BFF;
    private var _fjord as Number = 0x050C12;
    private var _ink as Number = 0xF2FAF7;
    private var _muted as Number = 0xA3CEBF;
    private var _inkAod as Number = 0;
    private var _ribAod as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showParticles as Boolean = true;
    private var _goalMetric as Number = 0;
    private var _bottomField as Number = 3;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Cached strings (<= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _hrStr as String = "10";
    private var _minStr as String = "09";
    private var _timeFull as String = "10:09";
    private var _ampmStr as String = "";
    private var _dateStr as String = "SUN 22 NOV";
    private var _botVal as String = "--";
    private var _botLbl as String = "BPM";
    private var _goalLbl as String = "STEPS";
    private var _goalPctStr as String = "0%";
    private var _batStr as String = "86%";
    private var _lowBat as Boolean = false;

    // Reusable pre-allocated polygon buffers (zero per-frame alloc)
    private var _curtainPts as Array<Array<Numeric>>;

    // Precomputed curtain/shimmer trig tables (per layer freqs 4.4/7.2, 5.1/8.6, 5.8/9.4, 6.2/9.8)
    private var _curSin1 as Array<Float>;
    private var _curCos1 as Array<Float>;
    private var _curSin2 as Array<Float>;
    private var _curCos2 as Array<Float>;
    private var _curSinB as Array<Float>;
    private var _curCosB as Array<Float>;
    private var _shimSin9 as Array<Float>;
    private var _shimCos9 as Array<Float>;
    private var _shimSin5 as Array<Float>;
    private var _shimCos5 as Array<Float>;
    private var _shimSin4 as Array<Float>;
    private var _shimCos4 as Array<Float>;
    private var _ridgeFar as Array<Array<Numeric>>;
    private var _ridgeNear as Array<Array<Numeric>>;

    function initialize() {
        WatchFace.initialize();
        var initNow = System.getTimer();
        _animAnchorMs = initNow;
        _secAnchorMs = initNow;
        _handPoly = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _curtainPts = new Array<Array<Numeric>>[CURTAIN_N * 2];
        for (var i = 0; i < CURTAIN_N * 2; i++) {
            _curtainPts[i] = [0.0, 0.0];
        }
        _curSin1 = [] as Array<Float>;
        _curCos1 = [] as Array<Float>;
        _curSin2 = [] as Array<Float>;
        _curCos2 = [] as Array<Float>;
        _curSinB = [] as Array<Float>;
        _curCosB = [] as Array<Float>;
        var freqs1 = [4.4, 5.1, 5.8, 6.2];
        var freqs2 = [7.2, 8.6, 9.4, 9.8];
        for (var li = 0; li < 4; li++) {
            for (var ci = 0; ci < CURTAIN_N; ci++) {
                var cnx = ci.toFloat() / (CURTAIN_N - 1).toFloat();
                _curSin1.add(Math.sin(cnx * (freqs1[li] as Float)).toFloat());
                _curCos1.add(Math.cos(cnx * (freqs1[li] as Float)).toFloat());
                _curSin2.add(Math.sin(cnx * (freqs2[li] as Float)).toFloat());
                _curCos2.add(Math.cos(cnx * (freqs2[li] as Float)).toFloat());
            }
        }
        for (var bi = 0; bi < CURTAIN_N; bi++) {
            var bnx = bi.toFloat() / (CURTAIN_N - 1).toFloat();
            _curSinB.add(Math.sin(bnx * 5.0).toFloat());
            _curCosB.add(Math.cos(bnx * 5.0).toFloat());
        }
        _shimSin9 = [] as Array<Float>;
        _shimCos9 = [] as Array<Float>;
        _shimSin5 = [] as Array<Float>;
        _shimCos5 = [] as Array<Float>;
        _shimSin4 = [] as Array<Float>;
        _shimCos4 = [] as Array<Float>;
        for (var si = 0; si < 12; si++) {
            var snx = (si.toFloat() + 0.5) / 12.0;
            _shimSin9.add(Math.sin(snx * 9.0).toFloat());
            _shimCos9.add(Math.cos(snx * 9.0).toFloat());
            _shimSin5.add(Math.sin(snx * 5.0).toFloat());
            _shimCos5.add(Math.cos(snx * 5.0).toFloat());
            _shimSin4.add(Math.sin(snx * 4.0).toFloat());
            _shimCos4.add(Math.cos(snx * 4.0).toFloat());
        }
        _ridgeFar = [
            [0.0, 260.0], [56.0, 234.0], [116.0, 248.0], [176.0, 222.0], [238.0, 242.0],
            [302.0, 214.0], [364.0, 238.0], [412.0, 226.0], [454.0, 250.0], [454.0, 454.0], [0.0, 454.0]
        ];
        _ridgeNear = [
            [0.0, 266.0], [74.0, 252.0], [148.0, 260.0], [228.0, 246.0], [312.0, 258.0],
            [390.0, 248.0], [454.0, 262.0], [454.0, 454.0], [0.0, 454.0]
        ];
        refreshSettings();
    }

    function onShow() as Void {
        _visible = true;
        refreshSettings();
        _dispGoal = 0.0;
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
        _lastMetricSec = -1;
        _lastTimeKey = -1;
        _dispGoal = 0.0;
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
        _skyLow = pal[1];
        _rib1 = pal[2];
        _rib2 = pal[3];
        _rib3 = pal[4];
        _fjord = pal[5];
        _ink = pal[6];
        _muted = pal[7];
        _inkAod = Cfg.dim(_ink, 0.46);
        _ribAod = Cfg.dim(_rib1, 0.36);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showParticles = Cfg.flag("ShowParticles", true);
        _goalMetric = Cfg.num("GoalMetric", 0);
        if (_goalMetric < 0 || _goalMetric >= GOAL_LABELS.size()) { _goalMetric = 0; }
        _goalLbl = GOAL_LABELS[_goalMetric] as String;
        _bottomField = Cfg.num("BottomField", 3);
        _aodContent = Cfg.num("AodContent", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _dialStyle = Cfg.num("DialStyle", 0);
        _cfgReady = true;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _hrFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular", "RobotoCondensedBold"], :size => (82.0 * w / 454.0).toNumber() });
        _minFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoCondensedRegular"], :size => (82.0 * w / 454.0).toNumber() });
        _dateFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular", "RobotoCondensedBold"], :size => (18.0 * w / 454.0).toNumber() });
        _valFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoCondensedBold"], :size => (27.0 * w / 454.0).toNumber() });
        _lblFont = Graphics.getVectorFont({ :face => ["RobotoMedium", "RobotoRegular", "RobotoCondensedBold"], :size => (16.0 * w / 454.0).toNumber() });
        _aodFont = Graphics.getVectorFont({ :face => ["RobotoRegular", "RobotoMedium"], :size => (84.0 * w / 454.0).toNumber() });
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
            _hrStr = h.format("%d");
        } else {
            _ampmStr = "";
            _hrStr = h.format("%02d");
        }
        _minStr = ct.min.format("%02d");
        _timeFull = _hrStr + ":" + _minStr;
        if (_showDate) {
            _dateStr = Metrics.dateLabel(_dateFormat);
        }
    }

    private function refreshMetrics(ct as System.ClockTime, nowMs as Number) as Void {
        if (ct.sec == _lastMetricSec) { return; }
        _lastMetricSec = ct.sec;
        var ng = Metrics.ringFrac(_goalMetric, 2400);
        _goalPctStr = (ng * 100.0).toNumber().toString() + "%";
        _batStr = Metrics.batteryPct().toString() + "%";
        _lowBat = Metrics.lowBattery();
        if (_bottomField > 0) {
            var d = Metrics.field(_bottomField);
            _botVal = d[0];
            _botLbl = d[1];
        } else {
            _botVal = "";
            _botLbl = "";
        }
        if (_easeStartMs < 0 || (ng - _tgtGoal).abs() > 0.002) {
            _startGoal = _dispGoal;
            _tgtGoal = ng;
            _easeStartMs = nowMs;
        }
    }

    // layerIdx selects the precomputed freq tables; waves evaluated via angle addition.
    private function drawCurtain(dc as Dc, w as Number, s as Float,
                                 yBase as Float, thickness as Float,
                                 amp1 as Float, phase1 as Float,
                                 amp2 as Float, phase2 as Float,
                                 col as Number, layerIdx as Number) as Void {
        var stepX = w.toFloat() / (CURTAIN_N - 1).toFloat();
        var base = layerIdx * CURTAIN_N;
        var cosP1 = Math.cos(phase1).toFloat();
        var sinP1 = Math.sin(phase1).toFloat();
        var cosP2 = Math.cos(phase2).toFloat();
        var sinP2 = Math.sin(phase2).toFloat();
        var cosP1b = Math.cos(phase1 * 0.7).toFloat();
        var sinP1b = Math.sin(phase1 * 0.7).toFloat();
        for (var i = 0; i < CURTAIN_N; i++) {
            var x = i.toFloat() * stepX;
            var wave = amp1 * (_curSin1[base + i] * cosP1 + _curCos1[base + i] * sinP1)
                     + amp2 * (_curCos2[base + i] * cosP2 + _curSin2[base + i] * sinP2);
            var topY = (yBase + wave) * s;
            var botY = topY + (thickness + 14.0 * (_curSinB[i] * cosP1b + _curCosB[i] * sinP1b)) * s;
            var ptTop = _curtainPts[i];
            ptTop[0] = x;
            ptTop[1] = topY;
            var ptBot = _curtainPts[CURTAIN_N * 2 - 1 - i];
            ptBot[0] = x;
            ptBot[1] = botY;
        }
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_curtainPts as Array<Point2D>);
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

        // Ease goal horizon bar
        var el = nowMs - _easeStartMs;
        if (_easeStartMs < 0 || el >= EASE_MS || el < 0) {
            _dispGoal = _tgtGoal;
        } else {
            var p = el.toFloat() / EASE_MS.toFloat();
            var inv = 1.0 - p;
            _dispGoal = _startGoal + (_tgtGoal - _startGoal) * (1.0 - inv * inv * inv);
        }

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) { _animAnchorMs = nowMs; animMs = 0; }
        var tSec = animMs.toFloat() / 1000.0;

        dc.setColor(_ink, _skyTop);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Smooth vertical Arctic twilight sky gradient (10 horizontal bands)
        var skyH = (264 * s).toNumber();
        var bands = 10;
        var bh = skyH / bands + 2;
        for (var b = 0; b < bands; b++) {
            var frac = b.toFloat() / (bands - 1).toFloat();
            dc.setColor(Cfg.lerp(_skyTop, _skyLow, frac), CLEAR);
            dc.fillRectangle(0, (b * skyH) / bands, w, bh);
        }

        // Layer 1: Upper violet/tertiary wide aurora veil
        drawCurtain(dc, w, s, 72.0, 96.0,
                    22.0, tSec * 0.55,
                    11.0, tSec * 0.38,
                    Cfg.lerp(_skyLow, _rib3, 0.34), 0);

        // Soft luminous vertical aurora shimmer rays (broad organic curtains, no harsh streaks)
        dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        var shimCosA = Math.cos(tSec * 1.6).toFloat();
        var shimSinA = Math.sin(tSec * 1.6).toFloat();
        var shimCosB = Math.cos(tSec * 0.9).toFloat();
        var shimSinB = Math.sin(tSec * 0.9).toFloat();
        var shimCosC = Math.cos(tSec * 0.7).toFloat();
        var shimSinC = Math.sin(tSec * 0.7).toFloat();
        for (var colIdx = 0; colIdx < 12; colIdx++) {
            var nx = (colIdx.toFloat() + 0.5) / 12.0;
            var shimmer = 0.5 + 0.5 * (_shimSin9[colIdx] * shimCosA - _shimCos9[colIdx] * shimSinA);
            if (shimmer < 0.44) { continue; }
            var sx = (nx * w.toFloat()).toNumber();
            var rayTop = ((66.0 + 24.0 * (_shimSin5[colIdx] * shimCosB + _shimCos5[colIdx] * shimSinB)) * s).toNumber();
            var rayBot = ((154.0 + 16.0 * (_shimCos4[colIdx] * shimCosC + _shimSin4[colIdx] * shimSinC)) * s).toNumber();
            dc.setColor(Cfg.lerp(_skyLow, _rib2, 0.38 + (shimmer - 0.44) * 0.46), CLEAR);
            dc.drawLine(sx, rayTop, sx, rayBot);
        }

        // Layer 2: Mid cyan-teal flowing borealis curtain
        drawCurtain(dc, w, s, 108.0, 88.0,
                    24.0, tSec * 0.82 + 1.2,
                    12.0, tSec * 0.50,
                    Cfg.lerp(_skyLow, _rib2, 0.50), 1);

        // Layer 3: Bright emerald/signature core curtain
        drawCurtain(dc, w, s, 144.0, 62.0,
                    20.0, tSec * 1.05 + 2.5,
                    10.0, tSec * 0.65,
                    Cfg.lerp(_skyLow, _rib1, 0.66), 2);

        // Layer 4: Luminous bright crest edge
        drawCurtain(dc, w, s, 168.0, 24.0,
                    18.0, tSec * 1.15 + 2.7,
                    8.0, tSec * 0.72,
                    Cfg.lerp(_rib1, _ink, 0.25), 3);

        // Optional drifting polar shimmer particles (softly tinted so none look like dead pixels)
        if (_showParticles) {
            for (var p = 0; p < PARTICLE_X.size(); p++) {
                var ph = (PARTICLE_P[p] as Float) + tSec * 1.4;
                var tw = 0.5 + 0.5 * Math.sin(ph).toFloat();
                if (tw < 0.25) { continue; }
                var px = ((PARTICLE_X[p] as Number) * s).toNumber();
                var drift = ((tSec * 9.0 + (p * 17).toFloat()).toNumber()) % 42;
                var py = (((PARTICLE_Y[p] as Number) - drift) * s).toNumber();
                if (py < (34 * s).toNumber()) { py += (170 * s).toNumber(); }
                dc.setColor(Cfg.lerp(_rib2, _ink, 0.25 + 0.55 * tw), CLEAR);
                dc.fillCircle(px, py, (tw > 0.68) ? (2 * s).toNumber() : 1);
            }
        }

        // Far mountain ridge silhouette
        var fFar = _ridgeFar;
        var rawFarX = [0.0, 56.0, 116.0, 176.0, 238.0, 302.0, 364.0, 412.0, 454.0, 454.0, 0.0];
        var rawFarY = [254.0, 224.0, 240.0, 212.0, 234.0, 206.0, 232.0, 218.0, 244.0, 454.0, 454.0];
        for (var k = 0; k < fFar.size(); k++) {
            var pt = fFar[k];
            pt[0] = (rawFarX[k] as Float) * s;
            pt[1] = (rawFarY[k] as Float) * s;
        }
        dc.setColor(Cfg.lerp(_fjord, _rib2, 0.14), CLEAR);
        dc.fillPolygon(fFar as Array<Point2D>);

        // Near calm dark Arctic fjord foreground
        var fNear = _ridgeNear;
        var rawNearX = [0.0, 74.0, 148.0, 228.0, 312.0, 390.0, 454.0, 454.0, 0.0];
        var rawNearY = [252.0, 238.0, 248.0, 234.0, 246.0, 238.0, 250.0, 454.0, 454.0];
        for (var j = 0; j < fNear.size(); j++) {
            var pt2 = fNear[j];
            pt2[0] = (rawNearX[j] as Float) * s;
            pt2[1] = (rawNearY[j] as Float) * s;
        }
        dc.setColor(_fjord, CLEAR);
        dc.fillPolygon(fNear as Array<Point2D>);

        if (_dialStyle == 0) {
            if (ct.sec != _lastSec) {
                _lastSec = ct.sec;
                _secAnchorMs = nowMs;
            }
            var subMsA = nowMs - _secAnchorMs;
            if (subMsA < 0 || subMsA > 1200) { subMsA = 0; }
            var smoothSec = ct.sec.toFloat() + (subMsA.toFloat() / 1000.0);
            drawAnalogAurora(dc, cx, cy, s, ct, smoothSec, false);
        } else {
            // Asymmetric editorial date (left) & battery (right) floating just below ridge
            var hiMuted = Cfg.lerp(_muted, _ink, 0.34);
            if (_showDate) {
                dc.setColor(hiMuted, CLEAR);
                dc.drawText((68 * s).toNumber(), (258 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, LEFT_VC);
            }
            dc.setColor(_lowBat ? 0xFF5A6E : hiMuted, CLEAR);
            dc.drawText((386 * s).toNumber(), (258 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _batStr, RIGHT_VC);

            // Asymmetric wide Roboto time left-aligned (dual weight: Medium hours + Regular minutes)
            var tx = (64 * s).toNumber();
            var ty = (306 * s).toNumber();
            var fHr = pick(_hrFont, Graphics.FONT_NUMBER_THAI_HOT);
            var fMin = pick(_minFont, Graphics.FONT_NUMBER_THAI_HOT);
            dc.setColor(_ink, CLEAR);
            dc.drawText(tx, ty, fHr, _hrStr, LEFT_VC);
            var hrW = dc.getTextWidthInPixels(_hrStr, fHr);
            var colBlink = 0.55 + 0.45 * Math.sin(tSec * 3.14159).toFloat();
            dc.setColor(Cfg.lerp(_fjord, _rib1, colBlink), CLEAR);
            var colX = tx + hrW + (6 * s).toNumber();
            dc.fillCircle(colX, ty - (12 * s).toNumber(), (3 * s).toNumber());
            dc.fillCircle(colX, ty + (12 * s).toNumber(), (3 * s).toNumber());
            dc.setColor(Cfg.lerp(_ink, _rib1, 0.24), CLEAR);
            dc.drawText(colX + (8 * s).toNumber(), ty, fMin, _minStr, LEFT_VC);
            if (_ampmStr.length() > 0) {
                var minW = dc.getTextWidthInPixels(_minStr, fMin);
                dc.setColor(hiMuted, CLEAR);
                dc.drawText(colX + (12 * s).toNumber() + minW, ty - (18 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _ampmStr, LEFT_VC);
            }

            // Right-aligned quiet secondary metric
            if (_bottomField > 0) {
                dc.setColor(Cfg.lerp(_rib1, _ink, 0.14), CLEAR);
                dc.drawText((388 * s).toNumber(), (296 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _botVal, RIGHT_VC);
                dc.setColor(hiMuted, CLEAR);
                dc.drawText((388 * s).toNumber(), (324 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _botLbl, RIGHT_VC);
            }
        }

        // Sleek horizontal aurora horizon goal bar (no circular rings!)
        var bx = (88 * s).toNumber();
        var bw = (278 * s).toNumber();
        var by = (356 * s).toNumber();
        var bhBar = (8 * s).toNumber();
        if (bhBar < 4) { bhBar = 4; }
        dc.setColor(Cfg.lerp(_fjord, _rib2, 0.30), CLEAR);
        dc.fillRoundedRectangle(bx, by, bw, bhBar, bhBar / 2);
        var fw = (bw.toFloat() * _dispGoal).toNumber();
        if (fw > 2) {
            dc.setColor(_rib1, CLEAR);
            dc.fillRoundedRectangle(bx, by, fw, bhBar, bhBar / 2);
            // Travelling subtle shimmer glint along filled bar
            var gx = bx + (((tSec * 90.0).toNumber()) % fw);
            var gw = (26 * s).toNumber();
            if (gx + gw > bx + fw) { gw = (bx + fw) - gx; }
            if (gw > 2) {
                dc.setColor(Cfg.lerp(_rib1, _ink, 0.55), CLEAR);
                dc.fillRoundedRectangle(gx, by, gw, bhBar, bhBar / 2);
            }
        }
        dc.setColor(Cfg.lerp(_muted, _ink, 0.34), CLEAR);
        dc.drawText(cx, (382 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _goalLbl + "  " + _goalPctStr, CENTER_VC);
    }

    private function drawSpearHand(dc as Dc, cx as Number, cy as Number, angRad as Float,
                                   len as Float, tail as Float, hw as Float, col as Number) as Void {
        var ca = Math.cos(angRad).toFloat();
        var sa = Math.sin(angRad).toFloat();
        var pxv = -sa;
        var pyv = ca;
        var p0 = _handPoly[0]; p0[0] = cx.toFloat() - ca * tail + pxv * (hw * 0.45); p0[1] = cy.toFloat() - sa * tail + pyv * (hw * 0.45);
        var p1 = _handPoly[1]; p1[0] = cx.toFloat() + ca * len;                     p1[1] = cy.toFloat() + sa * len;
        var p2 = _handPoly[2]; p2[0] = cx.toFloat() - ca * tail - pxv * (hw * 0.45); p2[1] = cy.toFloat() - sa * tail - pyv * (hw * 0.45);
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_handPoly as Array<Point2D>);
    }

    private function drawAnalogAurora(dc as Dc, cx as Number, cy as Number, s as Float,
                                      ct as System.ClockTime, smoothSec as Float, aod as Boolean) as Void {
        var rIdx = aod ? (162.0 * s) : (180.0 * s);
        var hrCol = aod ? _inkAod : _ink;
        var minCol = aod ? _ribAod : Cfg.lerp(_ink, _rib1, 0.35);

        // Floating polar star-diamond indices (zero heavy rings!)
        for (var i = 0; i < 12; i++) {
            var isCard = (i % 3 == 0);
            if (aod && !isCard) { continue; }
            var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
            var ix = (cx.toFloat() + Math.cos(a).toFloat() * rIdx).toNumber();
            var iy = (cy.toFloat() + Math.sin(a).toFloat() * rIdx).toNumber();
            var arm = (isCard ? 6 : 3) * s;
            if (isCard) {
                dc.setColor(aod ? _ribAod : _ink, CLEAR);
                dc.fillCircle(ix, iy, (3.2 * s).toNumber());
                dc.setPenWidth(1);
                dc.drawLine(ix - arm.toNumber(), iy, ix + arm.toNumber(), iy);
                dc.drawLine(ix, iy - arm.toNumber(), ix, iy + arm.toNumber());
            } else {
                dc.setColor(Cfg.lerp(_rib2, _ink, 0.45), CLEAR);
                dc.fillCircle(ix, iy, (2.2 * s).toNumber());
            }
        }

        var secFrac = aod ? 0.0 : (smoothSec / 60.0);
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        // Subtle dark halo behind hands so bright aurora curtains never mask readability
        if (!aod) {
            drawSpearHand(dc, cx, cy, hrFrac * TWO_PI - HALF_PI, 96.0 * s, 18.0 * s, 11.5 * s, _fjord);
            drawSpearHand(dc, cx, cy, minFrac * TWO_PI - HALF_PI, 144.0 * s, 22.0 * s, 8.8 * s, _fjord);
        }
        drawSpearHand(dc, cx, cy, hrFrac * TWO_PI - HALF_PI, 94.0 * s, 16.0 * s, 9.0 * s, hrCol);
        drawSpearHand(dc, cx, cy, minFrac * TWO_PI - HALF_PI, 142.0 * s, 20.0 * s, 6.2 * s, minCol);

        // Sweeping comet seconds needle with glowing aurora orb tip
        if (!aod) {
            var sAng = secFrac * TWO_PI - HALF_PI;
            var sc = Math.cos(sAng).toFloat();
            var ss = Math.sin(sAng).toFloat();
            var sx1 = (cx.toFloat() + sc * 158.0 * s).toNumber();
            var sy1 = (cy.toFloat() + ss * 158.0 * s).toNumber();
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_rib1, CLEAR);
            dc.drawLine((cx.toFloat() - sc * 24.0 * s).toNumber(), (cy.toFloat() - ss * 24.0 * s).toNumber(), sx1, sy1);
            dc.setColor(Cfg.lerp(_rib2, _ink, 0.4), CLEAR);
            dc.fillCircle(sx1, sy1, (6 * s).toNumber());
            dc.setColor(_ink, CLEAR);
            dc.fillCircle(sx1, sy1, (3 * s).toNumber());
        }

        // Hub
        dc.setColor(aod ? _ribAod : _rib1, CLEAR);
        dc.fillCircle(cx, cy, (6 * s).toNumber());
        dc.setColor(aod ? 0x000000 : _fjord, CLEAR);
        dc.fillCircle(cx, cy, (3 * s).toNumber());

        // Draw fjord-coloured plates over the hands, then the metadata, so the numbers stay clear.
        if (!aod) {
            dc.setColor(_fjord, CLEAR);
            dc.fillRectangle((84 * s).toNumber(), (311 * s).toNumber(), (116 * s).toNumber(), (22 * s).toNumber());
            dc.fillRectangle((204 * s).toNumber(), (311 * s).toNumber(), (160 * s).toNumber(), (22 * s).toNumber());
            if (_showDate) {
                dc.setColor(Cfg.lerp(_muted, _ink, 0.34), CLEAR);
                dc.drawText((90 * s).toNumber(), (322 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateStr, LEFT_VC);
            }
            var batLabel = (_bottomField > 0) ? (_botVal + " " + _botLbl + " · " + _batStr) : _batStr;
            dc.setColor(_lowBat ? 0xFF5A6E : Cfg.lerp(_rib1, _ink, 0.18), CLEAR);
            dc.drawText((364 * s).toNumber(), (322 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), batLabel, RIGHT_VC);
        }
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        updateTime(ct);
        var m = ct.min;
        var dx = _burnInShift ? (((m % 5) - 2) * 3 * s).toNumber() : 0;
        var dy = _burnInShift ? ((((m / 5) % 5) - 2) * 3 * s).toNumber() : 0;
        if (_dialStyle == 0) {
            if (_aodContent == 0) {
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_ribAod, CLEAR);
                dc.drawLine(cx - (90 * s).toNumber() + dx, cy + (116 * s).toNumber() + dy,
                            cx + (90 * s).toNumber() + dx, cy + (116 * s).toNumber() + dy);
            }
            drawAnalogAurora(dc, cx + dx, cy + dy, s, ct, 0.0, true);
            return;
        }
        if (_aodContent == 0) {
            dc.setPenWidth((2 * s).toNumber());
            dc.setColor(_ribAod, CLEAR);
            dc.drawLine(cx - (110 * s).toNumber() + dx, cy + (48 * s).toNumber() + dy,
                        cx + (110 * s).toNumber() + dx, cy + (48 * s).toNumber() + dy);
        }
        dc.setColor(_inkAod, CLEAR);
        dc.drawText(cx + dx, cy - (4 * s).toNumber() + dy, pick(_aodFont, Graphics.FONT_NUMBER_THAI_HOT), _timeFull, CENTER_VC);
    }
}
