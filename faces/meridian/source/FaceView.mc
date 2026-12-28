import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Meridian: high-contrast typographic digital watch face with oversized stacked time,
// smoothly animated vertical edge progress bars (steps, battery, heart rate),
// a breathing accent bar / seconds indicator, top date, and 3 bottom chips.
class FaceView extends WatchUi.WatchFace {
    // 12.5 fps (above Garmin's 50 ms minimum timer interval) for smooth bar easing & pulse.
    private const ANIM_INTERVAL_MS = 80;
    private const BREATH_PERIOD_MS = 2400;
    private const SEC_PULSE_MS = 650;
    private const BAR_ANIM_MS = 650;
    private const TWO_PI = 6.283185307179586;

    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xFFFFFF;
    private const MUTED = 0x8B94A3;

    // Lifecycle & animation state
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Vertical bar easing state (cubic ease-out driven by System.getTimer())
    private var _barAnimStartMs as Number = -1;
    private var _barsAnimating as Boolean = false;
    private var _dispSteps as Float = 0.0;
    private var _dispBat as Float = 0.0;
    private var _dispHr as Float = 0.0;
    private var _startSteps as Float = 0.0;
    private var _startBat as Float = 0.0;
    private var _startHr as Float = 0.0;
    private var _tgtSteps as Float = 0.0;
    private var _tgtBat as Float = 0.0;
    private var _tgtHr as Float = 0.0;

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _barValFont as VectorFont? = null;
    private var _barLblFont as VectorFont? = null;
    private var _chipValFont as VectorFont? = null;
    private var _chipLblFont as VectorFont? = null;

    // Cached settings & colors (zero property lookups per frame)
    private var _cfgReady as Boolean = false;
    private var _acc as Number = 0x00E5FF;
    private var _bg as Number = 0x000000;
    private var _isMono as Boolean = false;
    private var _minColor as Number = 0x00E5FF;
    private var _hrBarCol as Number = 0xFF5A6E;
    private var _mutedDim45 as Number = 0;
    private var _mutedDim30 as Number = 0;
    private var _mutedDim65 as Number = 0;
    private var _whiteDim50 as Number = 0;
    private var _accDim45 as Number = 0;
    private var _accDim22 as Number = 0;
    private var _hrDim22 as Number = 0;
    private var _whiteDim38 as Number = 0;
    private var _accDim38 as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showChips as Boolean = true;
    private var _hrMax as Number = 190;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;
    private var _chipIds as Array<Number> = [2, 3, 7];

    // Cached metrics & formatted labels (refreshed <= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _hhStr as String = "00";
    private var _mmStr as String = "00";
    private var _lastDateKey as Number = -1;
    private var _dateText as String = "";
    private var _stepsVal as String = "0";
    private var _stepsLbl as String = "STP";
    private var _batVal as String = "0%";
    private var _batLbl as String = "BAT";
    private var _batCol as Number = 0x00E5FF;
    private var _batTrackCol as Number = 0;
    private var _hrVal as String = "--";
    private var _hrLbl as String = "BPM";
    private var _chipVals as Array<String> = ["", "", ""];
    private var _chipLbls as Array<String> = ["", "", ""];

    function initialize() {
        WatchFace.initialize();
        _animAnchorMs = System.getTimer();
        _secAnchorMs = _animAnchorMs;
        refreshSettings();
    }

    function onShow() as Void {
        _visible = true;
        refreshSettings();
        resetBarAnimation();
        if (!_lowPower) {
            startAnim();
        }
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
        _lastDateKey = -1;
        _lastTimeKey = -1;
        resetBarAnimation();
        if (_visible) {
            startAnim();
        }
        WatchUi.requestUpdate();
    }

    function onAnimTick() as Void {
        if (!_visible || _lowPower) {
            stopAnim();
            return;
        }
        WatchUi.requestUpdate();
    }

    private function resetBarAnimation() as Void {
        _dispSteps = 0.0;
        _dispBat = 0.0;
        _dispHr = 0.0;
        _startSteps = 0.0;
        _startBat = 0.0;
        _startHr = 0.0;
        _barAnimStartMs = -1;
        _barsAnimating = true;
    }

    private function startAnim() as Void {
        if (_timerRunning || !_visible || _lowPower) {
            return;
        }
        var nowMs = System.getTimer();
        _animAnchorMs = nowMs;
        _secAnchorMs = nowMs;
        _lastSec = -1;
        if (_animTimer == null) {
            _animTimer = new Timer.Timer();
        }
        // Guard against OS sleep-transition races where Timer.start() is disallowed.
        _timerRunning = true;
        try {
            (_animTimer as Timer.Timer).start(method(:onAnimTick), ANIM_INTERVAL_MS, true);
        } catch (e) {
            _timerRunning = false;
        }
    }

    public function stopAnim() as Void {
        var wasRunning = _timerRunning;
        _timerRunning = false;
        if (wasRunning && _animTimer != null) {
            (_animTimer as Timer.Timer).stop();
        }
    }

    public function refreshSettings() as Void {
        _acc = Cfg.accent();
        _bg = Cfg.background();
        _isMono = Cfg.isMono();
        _minColor = (Cfg.flag("AccentMinutes", true) && !_isMono) ? _acc : WHITE;
        // Match preview.html and store assets: muted light gray HR bar in Monochrome theme.
        _hrBarCol = _isMono ? 0xCCCCCC : 0xFF5A6E;
        _mutedDim45 = Cfg.dim(MUTED, 0.45);
        _mutedDim30 = Cfg.dim(MUTED, 0.3);
        _mutedDim65 = Cfg.dim(MUTED, 0.65);
        _whiteDim50 = Cfg.dim(WHITE, 0.5);
        _accDim45 = Cfg.dim(_acc, 0.45);
        _accDim22 = Cfg.dim(_acc, 0.22);
        _hrDim22 = Cfg.dim(_hrBarCol, 0.22);
        _whiteDim38 = Cfg.dim(WHITE, 0.38);
        _accDim38 = Cfg.dim(_acc, 0.38);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _showChips = Cfg.flag("ShowChips", true);
        _hrMax = Cfg.num("HrMax", 190);
        _aodContent = Cfg.num("AodContent", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _chipIds[0] = Cfg.num("Chip1", 2);
        _chipIds[1] = Cfg.num("Chip2", 3);
        _chipIds[2] = Cfg.num("Chip3", 7);
        _batCol = _isMono ? WHITE : _acc;
        _batTrackCol = Cfg.dim(_batCol, 0.22);
        _cfgReady = true;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
        _lastDateKey = -1;
    }

    private function absDiff(a as Float, b as Float) as Float {
        var d = a - b;
        return (d < 0.0) ? -d : d;
    }

    private function updateTimeStrings(ct as System.ClockTime) as Void {
        var timeKey = ct.hour * 60 + ct.min;
        if (timeKey == _lastTimeKey) { return; }
        _lastTimeKey = timeKey;
        var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
        var h = ct.hour;
        if (!is24) {
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        _hhStr = is24 ? h.format("%02d") : h.format("%d");
        _mmStr = ct.min.format("%02d");
    }

    private function refreshCaches(ct as System.ClockTime, nowMs as Number) as Void {
        if (!_cfgReady) {
            refreshSettings();
        }
        updateTimeStrings(ct);
        var dateKey = ct.hour * 60 + ct.min;
        if (dateKey != _lastDateKey) {
            _lastDateKey = dateKey;
            if (_showDate) {
                _dateText = Metrics.dateLabel(_dateFormat);
            }
        }
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            var st = Metrics.stepsPair();
            var bat = Metrics.batteryPair();
            var hr = Metrics.hrPair(_hrMax);
            var newSteps = st[0] as Float;
            var newBat = bat[0] as Float;
            var newHr = hr[0] as Float;

            _stepsVal = st[1] as String;
            _stepsLbl = st[2] as String;
            _batVal = bat[1] as String;
            _batLbl = bat[2] as String;
            _hrVal = hr[1] as String;
            _hrLbl = hr[2] as String;

            var sysStats = System.getSystemStats();
            var isLowBatt = !((sysStats has :charging) && sysStats.charging) && sysStats.battery <= 20;
            _batCol = isLowBatt ? 0xFF4557 : (_isMono ? WHITE : _acc);
            _batTrackCol = Cfg.dim(_batCol, 0.22);

            if (_showChips) {
                for (var i = 0; i < 3; i++) {
                    var id = _chipIds[i];
                    if (id == 0) {
                        _chipVals[i] = "";
                        _chipLbls[i] = "";
                    } else {
                        var data = Metrics.chip(id);
                        _chipVals[i] = data[0];
                        _chipLbls[i] = data[1];
                    }
                }
            }

            if (_barAnimStartMs < 0 ||
                absDiff(newSteps, _tgtSteps) > 0.001 ||
                absDiff(newBat, _tgtBat) > 0.001 ||
                absDiff(newHr, _tgtHr) > 0.001) {
                _startSteps = _dispSteps;
                _startBat = _dispBat;
                _startHr = _dispHr;
                _tgtSteps = newSteps;
                _tgtBat = newBat;
                _tgtHr = newHr;
                _barAnimStartMs = nowMs;
                _barsAnimating = true;
            }
        }
    }

    private function stepBarEasing(nowMs as Number) as Void {
        if (!_barsAnimating || _barAnimStartMs < 0) {
            _dispSteps = _tgtSteps;
            _dispBat = _tgtBat;
            _dispHr = _tgtHr;
            return;
        }
        var elapsed = nowMs - _barAnimStartMs;
        if (elapsed < 0 || elapsed >= BAR_ANIM_MS) {
            _dispSteps = _tgtSteps;
            _dispBat = _tgtBat;
            _dispHr = _tgtHr;
            _barsAnimating = false;
            return;
        }
        var p = elapsed.toFloat() / BAR_ANIM_MS.toFloat();
        var inv = 1.0 - p;
        var ease = 1.0 - inv * inv * inv; // cubic ease-out
        _dispSteps = _startSteps + (_tgtSteps - _startSteps) * ease;
        _dispBat = _startBat + (_tgtBat - _startBat) * ease;
        _dispHr = _startHr + (_tgtHr - _startHr) * ease;
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _timeFont = vfont(true, 118.0, w);
        _dateFont = vfont(true, 19.0, w);
        _barValFont = vfont(true, 16.0, w);
        _barLblFont = vfont(false, 11.0, w);
        _chipValFont = vfont(true, 20.0, w);
        _chipLblFont = vfont(false, 10.5, w);
    }

    private function vfont(bold as Boolean, size as Float, w as Number) as VectorFont? {
        var faces = bold ? ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"]
                         : ["RobotoCondensedRegular", "RobotoCondensedBold", "RobotoRegular"];
        return Graphics.getVectorFont({ :face => faces, :size => (size * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fallback as FontType) as FontType {
        return (v != null) ? v : fallback;
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var cx = w / 2;
        var cy = dc.getHeight() / 2;
        var s = w / 454.0;
        loadFonts(w);
        if (!_cfgReady) {
            refreshSettings();
        }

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
        stepBarEasing(nowMs);

        // Anchor monotonic sub-second timer to each observed ClockTime second transition.
        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = nowMs - _secAnchorMs;
        if (subMs < 0) {
            _secAnchorMs = nowMs;
            subMs = 0;
        }
        var secPulse = 0.0;
        if (subMs < SEC_PULSE_MS) {
            var sp = subMs.toFloat() / SEC_PULSE_MS.toFloat();
            var sInv = 1.0 - sp;
            secPulse = sInv * sInv;
        }

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) {
            _animAnchorMs = nowMs;
            animMs = 0;
        }
        var breathPhase = (animMs % BREATH_PERIOD_MS).toFloat() / BREATH_PERIOD_MS.toFloat();
        var breath = (0.5 - 0.5 * Math.cos(breathPhase * TWO_PI)).toFloat();

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        // Date header + breathing accent rule / seconds pulse indicator
        var rulePen = (2 * s).toNumber();
        if (rulePen < 1) { rulePen = 1; }
        var ruleY = (82 * s).toNumber();
        if (_showDate) {
            dc.setColor(WHITE, CLEAR);
            dc.drawText(cx, (62 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
            dc.setPenWidth(rulePen);
            dc.setColor(_mutedDim45, CLEAR);
            dc.drawLine(cx - (100 * s).toNumber(), ruleY, cx + (100 * s).toNumber(), ruleY);
            var barHalf = ((20.0 + 12.0 * breath + 4.0 * secPulse) * s).toNumber();
            var pulseCol = Cfg.lerp(Cfg.dim(_acc, 0.58 + 0.42 * breath), WHITE, 0.25 * secPulse);
            dc.setColor(pulseCol, CLEAR);
            dc.drawLine(cx - barHalf, ruleY, cx + barHalf, ruleY);
        } else {
            dc.setPenWidth(rulePen);
            var miniHalf = ((14.0 + 10.0 * breath + 4.0 * secPulse) * s).toNumber();
            dc.setColor(Cfg.dim(_acc, 0.45 + 0.35 * breath + 0.20 * secPulse), CLEAR);
            dc.drawLine(cx - miniHalf, ruleY, cx + miniHalf, ruleY);
        }

        // Giant stacked digital time
        var timeFont = pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT);
        dc.setColor(WHITE, CLEAR);
        dc.drawText(cx, (162 * s).toNumber(), timeFont, _hhStr, JUST);
        dc.setColor(_minColor, CLEAR);
        dc.drawText(cx, (268 * s).toNumber(), timeFont, _mmStr, JUST);

        // Slim vertical progress bars on left & right edges (eased via System.getTimer())
        var bw = (8 * s).toNumber();
        if (bw < 4) { bw = 4; }
        drawVerticalBar(dc, (54 * s).toNumber(), (122 * s).toNumber(), (182 * s).toNumber(), bw, s,
            _dispSteps, WHITE, _acc, _accDim22, _stepsVal, _stepsLbl, true);
        drawVerticalBar(dc, (400 * s).toNumber(), (122 * s).toNumber(), (80 * s).toNumber(), bw, s,
            _dispBat, _batCol, _batCol, _batTrackCol, _batVal, _batLbl, false);
        drawVerticalBar(dc, (400 * s).toNumber(), (224 * s).toNumber(), (80 * s).toNumber(), bw, s,
            _dispHr, WHITE, _hrBarCol, _hrDim22, _hrVal, _hrLbl, false);

        // Subtle horizontal micro divider with seconds tick expansion
        var divY = (336 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_mutedDim30, CLEAR);
        dc.drawLine(cx - (128 * s).toNumber(), divY, cx + (128 * s).toNumber(), divY);
        if (secPulse > 0.02) {
            var divPulseHalf = ((10.0 + 26.0 * secPulse) * s).toNumber();
            dc.setPenWidth(rulePen);
            dc.setColor(Cfg.dim(_acc, 0.20 + 0.55 * secPulse), CLEAR);
            dc.drawLine(cx - divPulseHalf, divY, cx + divPulseHalf, divY);
        }

        // Bottom 3 complication chips
        if (_showChips) {
            var cw = (86 * s).toNumber();
            var ch = (52 * s).toNumber();
            var gap = (10 * s).toNumber();
            var cyChip = (376 * s).toNumber();
            var totalW = 3 * cw + 2 * gap;
            var x0 = cx - totalW / 2;
            var y0 = cyChip - ch / 2;
            for (var i = 0; i < 3; i++) {
                if (_chipIds[i] == 0) { continue; }
                var x = x0 + i * (cw + gap);
                var valCol = (i == 1) ? _acc : WHITE;
                var borderCol = (i == 1) ? _accDim38 : _whiteDim38;
                drawChip(dc, x, y0, cw, ch, s, _chipVals[i], _chipLbls[i], valCol, borderCol);
            }
        }
    }

    private function drawVerticalBar(dc as Dc, x as Number, yTop as Number, height as Number, bw as Number, s as Float,
                                     frac as Float, textCol as Number, barCol as Number, trackCol as Number,
                                     val as String, lbl as String, leftSide as Boolean) as Void {
        var r = bw / 2;
        dc.setColor(trackCol, CLEAR);
        dc.fillRoundedRectangle(x - r, yTop, bw, height, r);

        var clamped = Metrics.clamp(frac);
        var fillH = (height * clamped).toNumber();
        if (fillH > 0) {
            // Shrink corner radius smoothly while fillH < bw so bars grow without jumping.
            var fillR = (fillH < bw) ? (fillH / 2) : r;
            dc.setColor(barCol, CLEAR);
            dc.fillRoundedRectangle(x - r, yTop + height - fillH, bw, fillH, fillR);
        }

        var tx = leftSide ? x + (34 * s).toNumber() : x - (34 * s).toNumber();
        var midY = yTop + height / 2;
        dc.setColor(textCol, CLEAR);
        dc.drawText(tx, midY - (8 * s).toNumber(), pick(_barValFont, Graphics.FONT_XTINY), val, JUST);
        dc.setColor(MUTED, CLEAR);
        dc.drawText(tx, midY + (11 * s).toNumber(), pick(_barLblFont, Graphics.FONT_XTINY), lbl, JUST);
    }

    private function drawChip(dc as Dc, x as Number, y as Number, w as Number, h as Number, s as Float,
                              val as String, lbl as String, valCol as Number, borderCol as Number) as Void {
        var rad = (14 * s).toNumber();
        dc.setColor(0x11161F, CLEAR);
        dc.fillRoundedRectangle(x, y, w, h, rad);
        dc.setPenWidth(1);
        dc.setColor(borderCol, CLEAR);
        dc.drawRoundedRectangle(x, y, w, h, rad);

        var mcx = x + w / 2;
        dc.setColor(valCol, CLEAR);
        dc.drawText(mcx, y + (19 * s).toNumber(), pick(_chipValFont, Graphics.FONT_XTINY), val, JUST);
        dc.setColor(MUTED, CLEAR);
        dc.drawText(mcx, y + (38 * s).toNumber(), pick(_chipLblFont, Graphics.FONT_XTINY), lbl, JUST);
    }

    private function drawLowPower(dc as Dc, cx as Number, cy as Number, s as Float,
                                  ct as System.ClockTime) as Void {
        updateTimeStrings(ct);
        var m = ct.min;
        var dx = 0;
        var dy = 0;
        if (_burnInShift) {
            dx = (((m % 5) - 2) * 3 * s).toNumber();
            dy = ((((m / 5) % 5) - 2) * 3 * s).toNumber();
        }
        var timeFont = pick(_timeFont, Graphics.FONT_NUMBER_THAI_HOT);
        dc.setColor(_whiteDim50, CLEAR);
        dc.drawText(cx + dx, cy - (56 * s).toNumber() + dy, timeFont, _hhStr, JUST);
        dc.setColor(_accDim45, CLEAR);
        dc.drawText(cx + dx, cy + (48 * s).toNumber() + dy, timeFont, _mmStr, JUST);

        if (_aodContent == 0) {
            var batt = System.getSystemStats().battery.toNumber();
            dc.setColor(_mutedDim65, CLEAR);
            dc.drawText(cx + dx, cy + (126 * s).toNumber() + dy, pick(_barValFont, Graphics.FONT_XTINY), batt + "%", JUST);
        }
    }
}
