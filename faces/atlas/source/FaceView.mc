import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Atlas: modular grid watch face. Strictly rectilinear dividers and flat meter bars —
// zero arcs, zero circles, and zero rounded corners. Four big-number corner cells frame
// a crisp central time band with eased flat bars and a per-second linear scan/pulse.
class FaceView extends WatchUi.WatchFace {
    // 12.5 fps while bars are easing or during the per-second scan/pulse window;
    // idle ticks skip requestUpdate() once settled to conserve battery.
    private const ANIM_INTERVAL_MS = 80;
    private const PULSE_DUR_MS = 640;
    private const BAR_ANIM_MS = 650;

    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;

    // Lifecycle & animation state
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;
    private var _lastReqSec as Number = -1;
    private var _needSettleRedraw as Boolean = false;

    // Cell bar easing state (cubic ease-out driven by System.getTimer())
    private var _barAnimStartMs as Number = -1;
    private var _barsAnimating as Boolean = false;
    private var _dispFrac as Array<Float> = [-1.0, -1.0, -1.0, -1.0];
    private var _startFrac as Array<Float> = [0.0, 0.0, 0.0, 0.0];
    private var _tgtFrac as Array<Float> = [-1.0, -1.0, -1.0, -1.0];

    // Fonts
    private var _fontW as Number = -1;
    private var _timeFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
    private var _valFont as VectorFont? = null;
    private var _lblFont as VectorFont? = null;
    private var _statusFont as VectorFont? = null;

    // Cached settings & theme colors (zero property lookups per frame)
    private var _cfgReady as Boolean = false;
    private var _acc as Number = 0x2CE59B;
    private var _grid as Number = 0x2A3A36;
    private var _pri as Number = 0xF5F8FA;
    private var _lbl as Number = 0x7E9690;
    private var _bg as Number = 0x000000;
    private var _accDim70 as Number = 0;
    private var _accDim22 as Number = 0;
    private var _lowDim22 as Number = 0;
    private var _gridDim70 as Number = 0;
    private var _priDim50 as Number = 0;
    private var _accDim50 as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _showBars as Boolean = true;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;
    private var _cellIds as Array<Number> = [1, 2, 3, 4];

    // Cached cell data & time/status strings (refreshed <= 1 Hz)
    private var _lastMetricSec as Number = -1;
    private var _lastTimeKey as Number = -1;
    private var _is24 as Boolean = true;
    private var _timeStr as String = "00:00";
    private var _suffix as String = "";
    private var _lastSecStrVal as Number = -1;
    private var _secStr as String = "00";
    private var _tagText as String = "ATLAS";
    private var _tagCol as Number = 0x2CE59B;
    private var _cellLbls as Array<String> = ["", "", "", ""];
    private var _cellVals as Array<String> = ["", "", "", ""];
    private var _cellLowBatt as Array<Boolean> = [false, false, false, false];

    function initialize() {
        WatchFace.initialize();
        _secAnchorMs = System.getTimer();
        _lowDim22 = Cfg.dim(0xFF4F5E, 0.22);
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
        _lastReqSec = -1;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
        _lastSecStrVal = -1;
        _needSettleRedraw = false;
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
        var ct = System.getClockTime();
        var nowMs = System.getTimer();
        var secChanged = (ct.sec != _lastReqSec);
        var elapsed = nowMs - _secAnchorMs;
        var inPulse = (elapsed >= 0 && elapsed < PULSE_DUR_MS) || _needSettleRedraw;
        if (secChanged || inPulse || _barsAnimating) {
            _lastReqSec = ct.sec;
            WatchUi.requestUpdate();
        }
    }

    private function resetBarAnimation() as Void {
        for (var i = 0; i < 4; i++) {
            _dispFrac[i] = 0.0;
            _startFrac[i] = 0.0;
        }
        _barAnimStartMs = -1;
        _barsAnimating = true;
    }

    private function startAnim() as Void {
        if (_timerRunning || !_visible || _lowPower) {
            return;
        }
        _secAnchorMs = System.getTimer();
        _lastSec = -1;
        _lastReqSec = -1;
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
        _grid = Cfg.gridLine();
        _pri = Cfg.primary();
        _lbl = Cfg.label();
        _bg = Cfg.background();
        _accDim70 = Cfg.dim(_acc, 0.7);
        _accDim22 = Cfg.dim(_acc, 0.22);
        _gridDim70 = Cfg.dim(_grid, 0.7);
        _priDim50 = Cfg.dim(_pri, 0.5);
        _accDim50 = Cfg.dim(_acc, 0.5);
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showSeconds = Cfg.flag("ShowSeconds", true);
        _showBars = Cfg.flag("ShowBars", true);
        _aodContent = Cfg.num("AodContent", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _cellIds[0] = Cfg.num("TL", 1);
        _cellIds[1] = Cfg.num("TR", 2);
        _cellIds[2] = Cfg.num("BL", 3);
        _cellIds[3] = Cfg.num("BR", 4);
        _tagCol = _acc;
        _cfgReady = true;
        _lastMetricSec = -1;
        _lastTimeKey = -1;
        _lastSecStrVal = -1;
    }

    private function absDiff(a as Float, b as Float) as Float {
        var d = a - b;
        return (d < 0.0) ? -d : d;
    }

    private function updateTimeStrings(ct as System.ClockTime) as Void {
        var timeKey = ct.hour * 60 + ct.min;
        if (timeKey != _lastTimeKey) {
            _lastTimeKey = timeKey;
            _is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
            var h = ct.hour;
            if (!_is24) {
                _suffix = (h >= 12) ? "PM" : "AM";
                h = h % 12;
                if (h == 0) { h = 12; }
            } else {
                _suffix = "";
            }
            _timeStr = (_is24 ? h.format("%02d") : h.format("%d")) + ":" + ct.min.format("%02d");
        }
        if (ct.sec != _lastSecStrVal) {
            _lastSecStrVal = ct.sec;
            _secStr = ct.sec.format("%02d");
        }
    }

    private function refreshCaches(ct as System.ClockTime, nowMs as Number) as Void {
        if (!_cfgReady) {
            refreshSettings();
        }
        updateTimeStrings(ct);
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            var stats = System.getSystemStats();
            var isChg = (stats has :charging) && stats.charging;
            var isLowBatt = !isChg && stats.battery <= 20;
            var phoneOk = System.getDeviceSettings().phoneConnected;
            _tagText = isChg ? "CHG" : (phoneOk ? "ATLAS" : "NO PHONE");
            _tagCol = (!isChg && !phoneOk) ? 0xFF4F5E : _acc;

            var changed = (_barAnimStartMs < 0);
            for (var i = 0; i < 4; i++) {
                var id = _cellIds[i];
                if (id == 0) {
                    _cellLbls[i] = "";
                    _cellVals[i] = "";
                    _cellLowBatt[i] = false;
                    _tgtFrac[i] = -1.0;
                    _dispFrac[i] = -1.0;
                } else {
                    var data = Metrics.cell(id);
                    var newFrac = data[2] as Float;
                    _cellLbls[i] = data[0] as String;
                    _cellVals[i] = data[1] as String;
                    _cellLowBatt[i] = (id == 2 && isLowBatt);
                    if (newFrac < 0.0) {
                        _tgtFrac[i] = -1.0;
                        _dispFrac[i] = -1.0;
                    } else if (_tgtFrac[i] < 0.0 || absDiff(newFrac, _tgtFrac[i]) > 0.001) {
                        _tgtFrac[i] = newFrac;
                        changed = true;
                    }
                }
            }
            if (changed) {
                for (var j = 0; j < 4; j++) {
                    _startFrac[j] = (_dispFrac[j] >= 0.0) ? _dispFrac[j] : 0.0;
                }
                _barAnimStartMs = nowMs;
                _barsAnimating = true;
            }
        }
    }

    private function stepBarEasing(nowMs as Number) as Void {
        if (!_barsAnimating || _barAnimStartMs < 0) {
            for (var i = 0; i < 4; i++) {
                _dispFrac[i] = _tgtFrac[i];
            }
            return;
        }
        var elapsed = nowMs - _barAnimStartMs;
        if (elapsed < 0 || elapsed >= BAR_ANIM_MS) {
            for (var i = 0; i < 4; i++) {
                _dispFrac[i] = _tgtFrac[i];
            }
            _barsAnimating = false;
            return;
        }
        var p = elapsed.toFloat() / BAR_ANIM_MS.toFloat();
        var inv = 1.0 - p;
        var ease = 1.0 - inv * inv * inv; // cubic ease-out
        for (var i = 0; i < 4; i++) {
            if (_tgtFrac[i] >= 0.0) {
                _dispFrac[i] = _startFrac[i] + (_tgtFrac[i] - _startFrac[i]) * ease;
            } else {
                _dispFrac[i] = -1.0;
            }
        }
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _timeFont = vfont(true, 92.0, w);
        _secFont = vfont(true, 26.0, w);
        _valFont = vfont(true, 36.0, w);
        _lblFont = vfont(false, 12.5, w);
        _statusFont = vfont(true, 11.0, w);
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

        // Trigger a short rectilinear scan/pulse window on each real second transition.
        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _lastReqSec = ct.sec;
            _secAnchorMs = nowMs;
            _needSettleRedraw = true;
        }
        var subMs = nowMs - _secAnchorMs;
        var scanP = 1.0;
        var pulse = 0.0;
        if (subMs >= 0 && subMs < PULSE_DUR_MS) {
            scanP = subMs.toFloat() / PULSE_DUR_MS.toFloat();
            var inv = 1.0 - scanP;
            pulse = inv * inv;
        } else {
            _needSettleRedraw = false;
        }

        dc.setColor(Graphics.COLOR_WHITE, _bg);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        var yTop = (168 * s).toNumber();
        var yBot = (286 * s).toNumber();
        var hHalf = (182 * s).toNumber(); // chord-safe horizontal span inside 454px circle
        var gridPen = (2 * s).toNumber();
        var tickPen = (3 * s).toNumber();
        if (gridPen < 1) { gridPen = 1; }
        if (tickPen < 1) { tickPen = 1; }

        // Crisp hairline grid
        dc.setPenWidth(gridPen);
        dc.setColor(_grid, CLEAR);
        dc.drawLine(cx - hHalf, yTop, cx + hHalf, yTop);
        dc.drawLine(cx - hHalf, yBot, cx + hHalf, yBot);
        dc.drawLine(cx, (62 * s).toNumber(), cx, yTop);
        dc.drawLine(cx, yBot, cx, (392 * s).toNumber());

        // Opposite-direction linear scan highlight along the grid rails on second ticks
        if (pulse > 0.01) {
            var scanW = (34 * s).toNumber();
            var travel = (hHalf - scanW) * scanP;
            var scanCol = Cfg.dim(_acc, 0.72 * pulse);
            var scanH = (2 * s).toNumber();
            if (scanH < 1) { scanH = 1; }
            dc.setColor(scanCol, CLEAR);
            dc.fillRectangle((cx - travel - scanW).toNumber(), yTop - scanH / 2, scanW, scanH);
            dc.fillRectangle((cx + travel).toNumber(), yBot - scanH / 2, scanW, scanH);
        }

        // Accent corner ticks at the central grid intersections (subtle width & brightness pulse)
        var tk = ((14.0 + 10.0 * pulse) * s).toNumber();
        var tickCol = Cfg.lerp(_acc, _pri, 0.55 * pulse);
        dc.setColor(tickCol, CLEAR);
        dc.setPenWidth(tickPen);
        dc.drawLine(cx - tk, yTop, cx + tk, yTop);
        dc.drawLine(cx - tk, yBot, cx + tk, yBot);

        // Top rectangular micro-status tag
        var tagBarCol = (pulse > 0.01) ? Cfg.dim(_tagCol, 0.72 + 0.28 * pulse) : _tagCol;
        dc.setColor(tagBarCol, CLEAR);
        dc.fillRectangle(cx - (18 * s).toNumber(), (36 * s).toNumber(), (36 * s).toNumber(), (3 * s).toNumber());
        dc.setColor(_lbl, CLEAR);
        dc.drawText(cx, (50 * s).toNumber(), pick(_statusFont, Graphics.FONT_XTINY), _tagText, JUST);

        // Central digital time band
        var timeX = (_showSeconds || !_is24) ? cx - (22 * s).toNumber() : cx;
        dc.setColor(_pri, CLEAR);
        dc.drawText(timeX, cy, pick(_timeFont, Graphics.FONT_NUMBER_HOT), _timeStr, JUST);

        if (_showSeconds) {
            dc.setColor(Cfg.lerp(_acc, _pri, 0.55 * pulse), CLEAR);
            dc.drawText(cx + (132 * s).toNumber(), cy + ((_is24 ? 10 : 18) * s).toNumber(),
                pick(_secFont, Graphics.FONT_TINY), _secStr, JUST);
        }
        if (!_is24) {
            dc.setColor(_lbl, CLEAR);
            dc.drawText(cx + (132 * s).toNumber(), cy - (18 * s).toNumber(),
                pick(_statusFont, Graphics.FONT_XTINY), _suffix, JUST);
        }

        // Four corner cells (strictly rectangular flat progress bars, active-cell tick highlight)
        var activeCell = ct.sec % 4;
        var dxCell = (82 * s).toNumber();
        var yUpper = (120 * s).toNumber();
        var yLower = (336 * s).toNumber();
        drawCell(dc, cx - dxCell, yUpper, s, 0, activeCell == 0 ? pulse : 0.0);
        drawCell(dc, cx + dxCell, yUpper, s, 1, activeCell == 1 ? pulse : 0.0);
        drawCell(dc, cx - dxCell, yLower, s, 2, activeCell == 2 ? pulse : 0.0);
        drawCell(dc, cx + dxCell, yLower, s, 3, activeCell == 3 ? pulse : 0.0);

        // Flat bottom accent rule with a linear scanning highlight block on second ticks
        var ruleX = cx - (26 * s).toNumber();
        var ruleY = (412 * s).toNumber();
        var ruleW = (52 * s).toNumber();
        var ruleH = (3 * s).toNumber();
        if (ruleH < 2) { ruleH = 2; }
        dc.setColor(_accDim70, CLEAR);
        dc.fillRectangle(ruleX, ruleY, ruleW, ruleH);
        if (pulse > 0.01) {
            var blockW = (10 * s).toNumber();
            var blockX = ruleX + ((ruleW - blockW) * scanP).toNumber();
            dc.setColor(Cfg.lerp(_acc, _pri, 0.75 * pulse), CLEAR);
            dc.fillRectangle(blockX, ruleY, blockW, ruleH);
        }
    }

    private function drawCell(dc as Dc, x as Number, y as Number, s as Float,
                              idx as Number, cellPulse as Float) as Void {
        var id = _cellIds[idx];
        if (id == 0) { return; }
        var isLowBatt = _cellLowBatt[idx];
        var baseVCol = isLowBatt ? 0xFF4F5E : (id == 2 ? _acc : _pri);
        var vCol = (cellPulse > 0.01) ? Cfg.lerp(baseVCol, _pri, 0.22 * cellPulse) : baseVCol;
        var barCol = isLowBatt ? 0xFF4F5E : _acc;
        var trackCol = isLowBatt ? _lowDim22 : _accDim22;

        // Subtle rectilinear pip over the active cell label during the second pulse
        if (cellPulse > 0.01) {
            var pipW = (16 * s).toNumber();
            var pipH = (2 * s).toNumber();
            if (pipH < 1) { pipH = 1; }
            dc.setColor(Cfg.dim(_acc, 0.70 * cellPulse), CLEAR);
            dc.fillRectangle(x - pipW / 2, y - (36 * s).toNumber(), pipW, pipH);
        }

        dc.setColor(_lbl, CLEAR);
        dc.drawText(x, y - (24 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), _cellLbls[idx], JUST);
        dc.setColor(vCol, CLEAR);
        dc.drawText(x, y + (4 * s).toNumber(), pick(_valFont, Graphics.FONT_SMALL), _cellVals[idx], JUST);

        var frac = _dispFrac[idx];
        if (_showBars && frac >= 0.0) {
            var bw = (88 * s).toNumber();
            var bh = (4 * s).toNumber();
            if (bh < 2) { bh = 2; }
            var bx = x - bw / 2;
            var by = y + (28 * s).toNumber();
            dc.setColor(trackCol, CLEAR);
            dc.fillRectangle(bx, by, bw, bh);
            var clamped = Metrics.clamp(frac);
            var fw = (bw * clamped).toNumber();
            if (fw > 0) {
                dc.setColor(barCol, CLEAR);
                dc.fillRectangle(bx, by, fw, bh);
                // Crisp 2 px leading edge while the meter bar is actively filling.
                if (_barsAnimating && fw > 2 && fw < bw) {
                    var edgeW = (2 * s).toNumber();
                    if (edgeW < 1) { edgeW = 1; }
                    dc.setColor(_pri, CLEAR);
                    dc.fillRectangle(bx + fw - edgeW, by, edgeW, bh);
                }
            }
        }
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

        if (_aodContent == 0) {
            var half = (140 * s).toNumber();
            dc.setPenWidth(1);
            dc.setColor(_gridDim70, CLEAR);
            dc.drawLine(cx + dx - half, cy + dy - (58 * s).toNumber(), cx + dx + half, cy + dy - (58 * s).toNumber());
            dc.drawLine(cx + dx - half, cy + dy + (58 * s).toNumber(), cx + dx + half, cy + dy + (58 * s).toNumber());
            var batt = System.getSystemStats().battery.toNumber();
            dc.setColor(_accDim50, CLEAR);
            dc.drawText(cx + dx, cy + dy + (82 * s).toNumber(), pick(_lblFont, Graphics.FONT_XTINY), "BAT " + batt + "%", JUST);
        }
        dc.setColor(_priDim50, CLEAR);
        dc.drawText(cx + dx, cy + dy, pick(_timeFont, Graphics.FONT_NUMBER_HOT), _timeStr, JUST);
    }
}
