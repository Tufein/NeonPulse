import Toybox.Application;
import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Mosaic: flagship customizable modular watch face for Garmin fenix 8 AMOLED (454x454).
// Features 4 distinct on-watch styles (Studio Hybrid, Grid Digital, Chrono Analog, Minimal Editorial),
// 6 native on-watch configurable complication tiles (WatchFaceConfig API 5.1.0),
// official Hold-to-Launch navigation via WatchFaceDelegate.onPress + Complications.exitTo,
// smooth ~15 fps High-Power motion, and burn-in-safe 0-px-diff Always-On Display.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67;      // ~15 fps (above Garmin's 50 ms minimum)
    private const BREATH_PERIOD_MS = 3200;
    private const BAR_ANIM_MS = 650;
    private const SEC_PULSE_MS = 600;
    private const TWO_PI = 6.283185307179586;
    private const HALF_PI = 1.5707963267948966;

    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xFFFFFF;
    private const BLACK = 0x000000;

    // Lifecycle & mode state
    private var _editMode as Boolean = false;
    private var _configId as WatchFaceConfig.Id? = null;
    private var _lowPower as Boolean = false;
    private var _visible as Boolean = false;
    private var _subscribed as Boolean = false;
    private var _editingComplication as Boolean = false;
    private var _selectedSlotId as Number = -1;

    // High-power timer & monotonic anchors
    private var _animTimer as Timer.Timer? = null;
    private var _timerRunning as Boolean = false;
    private var _animAnchorMs as Number = 0;
    private var _secAnchorMs as Number = 0;
    private var _lastSec as Number = -1;

    // Native WatchFaceConfig state (style, accent, data color, 6 complication IDs)
    private var _style as Number = Cfg.DEFAULT_STYLE;
    private var _acc as Number = Cfg.DEFAULT_ACCENT;
    private var _dataCol as Number = Cfg.DEFAULT_DATA;
    private var _slotCompIds as Array<Complications.Id?>;

    // Pre-dimmed palette cache (zero per-frame recomputation)
    private var _accDim65 as Number = 0;
    private var _accDim42 as Number = 0;
    private var _accDim25 as Number = 0;
    private var _accDim14 as Number = 0;
    private var _dataDim50 as Number = 0;
    private var _dataDim32 as Number = 0;
    private var _mutedDim60 as Number = 0;
    private var _mutedDim40 as Number = 0;
    private var _mutedDim22 as Number = 0;
    private var _tileBorder as Number = 0;
    private var _lowDim25 as Number = 0;

    // Phone-side Connect IQ settings cache
    private var _timeFormat as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _tileFrames as Boolean = true;
    private var _ambientGlow as Boolean = true;
    private var _calGoal as Number = 2400;
    private var _hrMax as Number = 190;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Screen geometry & pre-allocated tile buffers
    private var _screenW as Number = 454;
    private var _slotRects as Array<Array<Number>>;
    private var _slotVals as Array<String>;
    private var _slotLbls as Array<String>;
    private var _slotFracs as Array<Float>;
    private var _slotLowBatt as Array<Boolean>;

    // Smooth bar easing state (cubic ease-out)
    private var _barAnimStartMs as Number = -1;
    private var _barsAnimating as Boolean = false;
    private var _dispFracs as Array<Float>;
    private var _startFracs as Array<Float>;

    // Cached time & date strings
    private var _lastTimeKey as Number = -1;
    private var _lastDateKey as Number = -1;
    private var _lastSecStrVal as Number = -1;
    private var _lastMetricSec as Number = -1;
    private var _is24 as Boolean = true;
    private var _hhStr as String = "10";
    private var _mmStr as String = "09";
    private var _timeStr as String = "10:09";
    private var _secStr as String = "00";
    private var _dateText as String = "";

    // Fonts
    private var _fontW as Number = -1;
    private var _heroTimeFont as VectorFont? = null;
    private var _minTimeFont as VectorFont? = null;
    private var _insetTimeFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _tileValFont as VectorFont? = null;
    private var _tileValCompactFont as VectorFont? = null;
    private var _tileLblFont as VectorFont? = null;
    private var _aodTimeFont as VectorFont? = null;

    // Reusable geometry & highlight drawable (zero per-frame allocations)
    private var _facetA as Array<Array<Numeric>>;
    private var _facetB as Array<Array<Numeric>>;
    private var _batonPts as Array<Array<Numeric>>;
    private var _highlightDrawable as TileHighlightDrawable;

    function initialize(editMode as Boolean, configId as WatchFaceConfig.Id?) {
        WatchFace.initialize();
        _editMode = editMode;
        _configId = configId;
        _animAnchorMs = System.getTimer();
        _secAnchorMs = _animAnchorMs;

        _slotCompIds = [null, null, null, null, null, null];
        _slotRects = [
            [0, 0, 96, 64, 16, 0],
            [0, 0, 96, 64, 16, 0],
            [0, 0, 96, 64, 16, 0],
            [0, 0, 96, 64, 16, 0],
            [0, 0, 96, 64, 16, 0],
            [0, 0, 96, 64, 16, 0]
        ];
        _slotVals = ["--", "--", "--", "--", "--", "--"];
        _slotLbls = ["BAT", "STEPS", "HR", "TEMP", "BODY", "KCAL"];
        _slotFracs = [-1.0, -1.0, -1.0, -1.0, -1.0, -1.0];
        _slotLowBatt = [false, false, false, false, false, false];
        _dispFracs = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
        _startFracs = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0];

        _facetA = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _facetB = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _batonPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _highlightDrawable = new TileHighlightDrawable();

        initDefaultComplications();
        refreshAppSettings();
        rebuildPaletteCache();
        TileLayout.fillScaled(_style, _screenW, _slotRects);
    }

    private function initDefaultComplications() as Void {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var defType = Cfg.DEFAULT_COMP_TYPES[i] as Complications.Type;
            _slotCompIds[i] = new Complications.Id(defType);
            _slotLbls[i] = ComplicationStore.defaultLabelForType(defType);
        }
    }

    private function rebuildPaletteCache() as Void {
        _accDim65 = Cfg.dim(_acc, 0.65);
        _accDim42 = Cfg.dim(_acc, 0.42);
        _accDim25 = Cfg.dim(_acc, 0.25);
        _accDim14 = Cfg.dim(_acc, 0.14);
        _dataDim50 = Cfg.dim(_dataCol, 0.50);
        _dataDim32 = Cfg.dim(_dataCol, 0.32);
        _mutedDim60 = Cfg.dim(Cfg.MUTED_LABEL, 0.60);
        _mutedDim40 = Cfg.dim(Cfg.MUTED_LABEL, 0.40);
        _mutedDim22 = Cfg.dim(Cfg.MUTED_LABEL, 0.22);
        _tileBorder = Cfg.lerp(0x222E40, _acc, 0.24);
        _lowDim25 = Cfg.dim(Cfg.LOW_BATT_RED, 0.25);
    }

    public function refreshAppSettings() as Void {
        _timeFormat = Cfg.num("TimeFormat", 0);
        _showSeconds = Cfg.flag("ShowSeconds", true);
        _showDate = Cfg.flag("ShowDate", true);
        _dateFormat = Cfg.num("DateFormat", 0);
        _tileFrames = Cfg.flag("TileFrames", true);
        _ambientGlow = Cfg.flag("AmbientGlow", true);
        _calGoal = Cfg.num("CalGoal", 2400);
        _hrMax = Cfg.num("HrMax", 190);
        _aodContent = Cfg.num("AodContent", 0);
        _burnInShift = Cfg.flag("BurnInShift", true);
        _lastTimeKey = -1;
        _lastDateKey = -1;
        _lastMetricSec = -1;
        refreshAllComplications(false);
    }

    function onLayout(dc as Dc) as Void {
        _screenW = dc.getWidth();
        loadFonts(_screenW);

        if (Toybox.Application has :WatchFaceConfig) {
            var settings = WatchFaceConfig.getSettings(_configId);
            if (settings == null && _configId != null) {
                settings = WatchFaceConfig.getSettings(null);
            }
            if (settings != null) {
                applyWatchFaceConfig(settings, null);
            } else {
                TileLayout.fillScaled(_style, _screenW, _slotRects);
                refreshAllComplications(false);
            }
        } else {
            TileLayout.fillScaled(_style, _screenW, _slotRects);
            refreshAllComplications(false);
        }

        if (!_editMode) {
            subscribeAllComplications();
        }
    }

    function onShow() as Void {
        _visible = true;
        refreshAppSettings();
        if (!_editMode && !_subscribed) {
            subscribeAllComplications();
        }
        resetBarAnimation();
        if (!_lowPower && !_editMode) {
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
        _lastTimeKey = -1;
        _lastDateKey = -1;
        _lastSecStrVal = -1;
        _lastMetricSec = -1;
        refreshAllComplications(true);
        resetBarAnimation();
        if (_visible && !_editMode) {
            startAnim();
        }
        WatchUi.requestUpdate();
    }

    function onAnimTick() as Void {
        if (!_visible || _lowPower || _editMode) {
            stopAnim();
            return;
        }
        WatchUi.requestUpdate();
    }

    private function startAnim() as Void {
        if (_timerRunning || !_visible || _lowPower || _editMode) {
            return;
        }
        var nowMs = System.getTimer();
        _animAnchorMs = nowMs;
        _secAnchorMs = nowMs;
        _lastSec = -1;
        if (_animTimer == null) {
            _animTimer = new Timer.Timer();
        }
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

    public function cleanup() as Void {
        stopAnim();
        unsubscribeAllComplications();
    }

    private function resetBarAnimation() as Void {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            _dispFracs[i] = 0.0;
            _startFracs[i] = 0.0;
        }
        _barAnimStartMs = -1;
        _barsAnimating = true;
    }

    // Applies WatchFaceConfig.Settings safely with null/invalid guards for every field.
    public function applyWatchFaceConfig(config as WatchFaceConfig.Settings, editedType as WatchUi.WatchFaceConfigType?) as Void {
        _style = Cfg.clampStyle(config.styleId);

        var accentObj = config.accentColor;
        if (accentObj != null && accentObj.color != null) {
            _acc = Cfg.safeColor(accentObj.color as Number, Cfg.DEFAULT_ACCENT);
        } else {
            _acc = Cfg.DEFAULT_ACCENT;
        }

        var dataObj = config.complicationColor;
        if (dataObj != null && dataObj.color != null) {
            _dataCol = Cfg.safeColor(dataObj.color as Number, Cfg.DEFAULT_DATA);
        } else {
            _dataCol = Cfg.DEFAULT_DATA;
        }

        rebuildPaletteCache();
        TileLayout.fillScaled(_style, _screenW, _slotRects);

        var compSettings = config.complicationSettings;
        var compsChanged = false;
        if (compSettings != null) {
            var count = compSettings.size();
            for (var i = 0; i < count; i++) {
                var item = compSettings[i];
                var uid = item.uniqueIdentifier;
                if (uid == null || uid < 1 || uid > Cfg.SLOT_COUNT) {
                    continue;
                }
                var slotIdx = uid - 1;
                var cid = item.complicationId;
                if (cid == null) {
                    cid = new Complications.Id(Cfg.DEFAULT_COMP_TYPES[slotIdx] as Complications.Type);
                }
                var prev = _slotCompIds[slotIdx];
                if (prev == null || !prev.equals(cid)) {
                    _slotCompIds[slotIdx] = cid;
                    compsChanged = true;
                }
                refreshSlot(slotIdx, false);
            }
        }

        if (compsChanged && !_editMode) {
            subscribeAllComplications();
        }

        _editingComplication = (editedType == WatchUi.WATCH_FACE_CONFIG_TYPE_COMPLICATION);
        if (!_editingComplication) {
            _selectedSlotId = -1;
        }
        WatchUi.requestUpdate();
    }

    public function endComplicationEditing() as Void {
        _editingComplication = false;
        _selectedSlotId = -1;
        WatchUi.requestUpdate();
    }

    // Native Watch Face Editor: returns highlight drawable + bounding box for a complication slot.
    public function getHighlightDrawableRef(complication as WatchFaceConfig.ComplicationRef) as WatchUi.ComplicationDrawableRef or Null {
        var uid = complication.uniqueIdentifier;
        if (uid == null || uid < 1 || uid > Cfg.SLOT_COUNT) {
            return null;
        }
        var slotIdx = uid - 1;
        var cid = complication.complicationId;
        if (cid != null) {
            _slotCompIds[slotIdx] = cid;
            refreshSlot(slotIdx, false);
        }

        _editingComplication = true;
        _selectedSlotId = uid;

        var rect = _slotRects[slotIdx];
        var val = _slotVals[slotIdx];
        var lbl = _slotLbls[slotIdx];
        var frac = _slotFracs[slotIdx];
        var isNarrow = (rect[2] <= (94 * _screenW / 454));
        var vf = (val.length() >= 5 && isNarrow)
            ? pick(_tileValCompactFont, Graphics.FONT_XTINY)
            : pick(_tileValFont, Graphics.FONT_SMALL);
        var lf = pick(_tileLblFont, Graphics.FONT_XTINY);
        var valCol = _slotLowBatt[slotIdx] ? Cfg.LOW_BATT_RED : _dataCol;

        _highlightDrawable.configure(rect, val, lbl, frac, _acc, valCol, vf, lf);
        WatchUi.requestUpdate();

        return new WatchUi.ComplicationDrawableRef({
            :drawable => _highlightDrawable,
            :boundingBox => _highlightDrawable.getBoundingBox()
        });
    }

    // Returns 1..6 if (x, y) lies within a tile in the active style, otherwise null.
    public function hitTestSlot(x as Number, y as Number) as Number? {
        return TileLayout.hitTest(_slotRects, x, y);
    }

    // Returns active Complications.Id at screen coordinates (x, y), or null.
    public function getComplicationIdAt(x as Number, y as Number) as Complications.Id? {
        var slotId = TileLayout.hitTest(_slotRects, x, y);
        if (slotId == null || slotId < 1 || slotId > Cfg.SLOT_COUNT) {
            return null;
        }
        return _slotCompIds[slotId - 1];
    }

    public function getStyle() as Number {
        return _style;
    }

    public function getAccentColor() as Number {
        return _acc;
    }

    public function getDataColor() as Number {
        return _dataCol;
    }

    private function subscribeAllComplications() as Void {
        if (!(Toybox has :Complications)) { return; }
        unsubscribeAllComplications();
        try {
            Complications.registerComplicationChangeCallback(method(:onComplicationChanged));
            for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
                var cid = _slotCompIds[i];
                if (cid == null) { continue; }
                // Deduplicate subscriptions when two slots share the same complication
                var dup = false;
                for (var j = 0; j < i; j++) {
                    var other = _slotCompIds[j];
                    if (other != null && other.equals(cid)) {
                        dup = true;
                        break;
                    }
                }
                if (dup) { continue; }
                try {
                    Complications.subscribeToUpdates(cid);
                } catch (e) {
                    // Gracefully skip unavailable or wheelchair-replaced complications
                }
            }
            _subscribed = true;
        } catch (e) {
            _subscribed = false;
        }
    }

    private function unsubscribeAllComplications() as Void {
        if (!(Toybox has :Complications)) { return; }
        try {
            if (Complications has :unsubscribeFromAllUpdates) {
                Complications.unsubscribeFromAllUpdates();
            }
            Complications.registerComplicationChangeCallback(null);
        } catch (e) {
            // Safe cleanup
        }
        _subscribed = false;
    }

    public function onComplicationChanged(id as Complications.Id) as Void {
        var updated = false;
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var cid = _slotCompIds[i];
            if (cid != null && cid.equals(id)) {
                refreshSlot(i, true);
                updated = true;
            }
        }
        if (updated && _visible && !_lowPower) {
            WatchUi.requestUpdate();
        }
    }

    private function refreshAllComplications(animateBars as Boolean) as Void {
        var is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
        _is24 = is24;
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            refreshSlot(i, animateBars);
        }
    }

    private function refreshSlot(slotIdx as Number, animateBars as Boolean) as Void {
        if (slotIdx < 0 || slotIdx >= Cfg.SLOT_COUNT) { return; }
        var cid = _slotCompIds[slotIdx];
        var res = ComplicationStore.readLive(cid, _is24, _calGoal, _hrMax);
        _slotVals[slotIdx] = res[0] as String;
        _slotLbls[slotIdx] = res[1] as String;
        var newFrac = res[2] as Float;
        var prevFrac = _slotFracs[slotIdx];
        _slotFracs[slotIdx] = newFrac;
        _slotLowBatt[slotIdx] = res[3] as Boolean;

        if (!animateBars || _editMode || _lowPower) {
            _dispFracs[slotIdx] = (newFrac >= 0.0) ? newFrac : 0.0;
            _startFracs[slotIdx] = _dispFracs[slotIdx];
        } else if (newFrac >= 0.0) {
            var diff = newFrac - prevFrac;
            if (diff < 0.0) { diff = -diff; }
            if (_barAnimStartMs < 0 || diff > 0.005) {
                for (var k = 0; k < Cfg.SLOT_COUNT; k++) {
                    _startFracs[k] = _dispFracs[k];
                }
                _barAnimStartMs = System.getTimer();
                _barsAnimating = true;
            }
        }
    }

    private function stepBarEasing(nowMs as Number) as Void {
        if (_editMode || !_barsAnimating || _barAnimStartMs < 0) {
            for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
                _dispFracs[i] = (_slotFracs[i] >= 0.0) ? _slotFracs[i] : 0.0;
            }
            _barsAnimating = false;
            return;
        }
        var elapsed = nowMs - _barAnimStartMs;
        if (elapsed < 0 || elapsed >= BAR_ANIM_MS) {
            for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
                _dispFracs[i] = (_slotFracs[i] >= 0.0) ? _slotFracs[i] : 0.0;
            }
            _barsAnimating = false;
            return;
        }
        var p = elapsed.toFloat() / BAR_ANIM_MS.toFloat();
        var inv = 1.0 - p;
        var ease = 1.0 - inv * inv * inv;
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var tgt = (_slotFracs[i] >= 0.0) ? _slotFracs[i] : 0.0;
            _dispFracs[i] = _startFracs[i] + (tgt - _startFracs[i]) * ease;
        }
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _heroTimeFont = vfont(true, 92.0, w);
        _minTimeFont = vfont(true, 100.0, w);
        _insetTimeFont = vfont(true, 28.0, w);
        _secFont = vfont(true, 20.0, w);
        _dateFont = vfont(true, 16.0, w);
        _tileValFont = vfont(true, 22.0, w);
        _tileValCompactFont = vfont(true, 18.0, w);
        _tileLblFont = vfont(false, 11.0, w);
        _aodTimeFont = vfont(true, 86.0, w);
    }

    private function vfont(bold as Boolean, size as Float, w as Number) as VectorFont? {
        var faces = bold ? ["RobotoCondensedBold", "RobotoCondensedRegular", "RobotoRegular"]
                         : ["RobotoCondensedRegular", "RobotoCondensedBold", "RobotoRegular"];
        return Graphics.getVectorFont({ :face => faces, :size => (size * w / 454.0).toNumber() });
    }

    private function pick(v as VectorFont?, fallback as FontType) as FontType {
        return (v != null) ? v : fallback;
    }

    private function updateClockStrings(ct as System.ClockTime) as Void {
        var timeKey = ct.hour * 60 + ct.min;
        if (timeKey != _lastTimeKey) {
            _lastTimeKey = timeKey;
            _is24 = (_timeFormat == 0) ? System.getDeviceSettings().is24Hour : (_timeFormat == 2);
            var h = ct.hour;
            if (!_is24) {
                h = h % 12;
                if (h == 0) { h = 12; }
            }
            _hhStr = _is24 ? h.format("%02d") : h.format("%d");
            _mmStr = ct.min.format("%02d");
            _timeStr = _hhStr + ":" + _mmStr;
        }
        if (ct.sec != _lastSecStrVal) {
            _lastSecStrVal = ct.sec;
            _secStr = ct.sec.format("%02d");
        }
        var dateKey = timeKey;
        if (dateKey != _lastDateKey) {
            _lastDateKey = dateKey;
            if (_showDate) {
                _dateText = ComplicationStore.dateLabel(_dateFormat);
            }
        }
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var cx = w / 2;
        var cy = dc.getHeight() / 2;
        var s = w.toFloat() / 454.0;
        if (w != _screenW) {
            _screenW = w;
            TileLayout.fillScaled(_style, _screenW, _slotRects);
        }
        loadFonts(w);

        var ct = System.getClockTime();
        updateClockStrings(ct);

        if (_lowPower && !_editMode) {
            stopAnim();
            dc.setColor(WHITE, BLACK);
            dc.clear();
            if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
            drawAlwaysOn(dc, cx, cy, s, ct);
            return;
        }

        var nowMs = System.getTimer();
        if (ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            // Lightweight periodic sync (covers devices/simulators where some native
            // complications update passively without firing change callbacks)
            refreshAllComplications(!_editMode);
        }
        stepBarEasing(nowMs);

        if (ct.sec != _lastSec) {
            _lastSec = ct.sec;
            _secAnchorMs = nowMs;
        }
        var subMs = _editMode ? 0 : (nowMs - _secAnchorMs);
        if (subMs < 0 || subMs > 1200) {
            _secAnchorMs = nowMs;
            subMs = 0;
        }
        var smoothSec = ct.sec.toFloat() + (subMs.toFloat() / 1000.0);

        var secPulse = 0.0;
        if (!_editMode && subMs < SEC_PULSE_MS) {
            var sp = subMs.toFloat() / SEC_PULSE_MS.toFloat();
            var inv = 1.0 - sp;
            secPulse = inv * inv;
        }

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) {
            _animAnchorMs = nowMs;
            animMs = 0;
        }
        var breath = _editMode ? 0.5 : (0.5 - 0.5 * Math.cos(((animMs % BREATH_PERIOD_MS).toFloat() / BREATH_PERIOD_MS.toFloat()) * TWO_PI)).toFloat();

        dc.setColor(WHITE, BLACK);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        if (_style == Cfg.STYLE_GRID) {
            drawStyleGrid(dc, cx, cy, s, smoothSec, breath, secPulse);
        } else if (_style == Cfg.STYLE_CHRONO) {
            drawStyleChrono(dc, cx, cy, s, ct, smoothSec, breath);
        } else if (_style == Cfg.STYLE_MINIMAL) {
            drawStyleMinimal(dc, cx, cy, s, smoothSec, breath, secPulse);
        } else {
            drawStyleStudio(dc, cx, cy, s, ct, smoothSec, breath, secPulse);
        }
    }

    // ==================== STYLE 1: STUDIO (Flagship Hybrid) ====================
    private function drawStyleStudio(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float,
                                     breath as Float, secPulse as Float) as Void {
        drawOrbitalBezel(dc, cx, cy, s, smoothSec, breath, true);

        // Date header tucked under Top Crown capsule (Slot 1)
        if (_showDate) {
            dc.setColor(_mutedDim60, CLEAR);
            dc.drawText(cx, (92 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
        }

        // All 6 modular mosaic tiles
        drawAllTiles(dc, s);

        // Central architectural hybrid dial (cx, 198*s, r=86*s)
        var dcy = (198 * s).toNumber();
        var rDial = 86.0 * s;

        // Recessed dial plate + hairline rim
        dc.setColor(0x090E16, CLEAR);
        dc.fillCircle(cx, dcy, rDial.toNumber());
        if (_ambientGlow) {
            dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
            dc.setColor(_accDim14, CLEAR);
            dc.drawCircle(cx, dcy, (rDial + 2.0 * s).toNumber());
        }
        dc.setPenWidth(1);
        dc.setColor(_tileBorder, CLEAR);
        dc.drawCircle(cx, dcy, rDial.toNumber());

        // 12 precision baton indices
        for (var i = 0; i < 12; i++) {
            var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            var isCard = (i % 3 == 0);
            var inner = isCard ? (rDial - 12.0 * s) : (rDial - 7.0 * s);
            var outer = rDial - 3.0 * s;
            dc.setPenWidth(isCard ? ((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber()) : 1);
            dc.setColor(i == 0 ? Cfg.lerp(_acc, WHITE, 0.30 * breath) : (isCard ? _dataCol : _mutedDim60), CLEAR);
            dc.drawLine((cx + ca * inner).toNumber(), (dcy + sa * inner).toNumber(),
                        (cx + ca * outer).toNumber(), (dcy + sa * outer).toNumber());
        }

        // Crisp digital time inset in lower half of hybrid dial
        var insetY = dcy + (36 * s).toNumber();
        dc.setColor(_dataCol, CLEAR);
        dc.drawText(cx, insetY, pick(_insetTimeFont, Graphics.FONT_SMALL), _timeStr, JUST);
        if (_showSeconds) {
            dc.setColor(_acc, CLEAR);
            dc.drawText(cx, insetY + (22 * s).toNumber(), pick(_tileLblFont, Graphics.FONT_XTINY), _secStr, JUST);
        }

        // Faceted two-tone lance hands + sweeping seconds
        var secFrac = smoothSec / 60.0;
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawFacetedHand(dc, cx, dcy, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 12.0 * s, 5.2 * s, _dataCol, Cfg.dim(_dataCol, 0.55));
        drawFacetedHand(dc, cx, dcy, minFrac * TWO_PI - HALF_PI, rDial * 0.82, 14.0 * s, 3.8 * s, WHITE, Cfg.lerp(_acc, WHITE, 0.35));

        if (_showSeconds) {
            drawSweepSecondHand(dc, cx, dcy, secFrac * TWO_PI - HALF_PI, rDial * 0.88, 18.0 * s, s);
        }

        // Sculpted center cap
        var capR = (6 * s).toNumber();
        if (capR < 4) { capR = 4; }
        dc.setColor(_acc, CLEAR);
        dc.fillCircle(cx, dcy, capR);
        dc.setColor(BLACK, CLEAR);
        dc.fillCircle(cx, dcy, capR / 2);
    }

    // ==================== STYLE 2: GRID (Modular Digital Dashboard) ====================
    private function drawStyleGrid(dc as Dc, cx as Number, cy as Number, s as Float,
                                   smoothSec as Float, breath as Float, secPulse as Float) as Void {
        drawOrbitalBezel(dc, cx, cy, s, smoothSec, breath, false);

        // Date eyebrow
        if (_showDate) {
            dc.setColor(_mutedDim60, CLEAR);
            dc.drawText(cx, (44 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
        }

        // Oversized two-tone digital clock (y=164*s)
        var ty = (162 * s).toNumber();
        var hf = pick(_heroTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var colonW = dc.getTextWidthInPixels(":", hf);
        var hhW = dc.getTextWidthInPixels(_hhStr, hf);
        var mmW = dc.getTextWidthInPixels(_mmStr, hf);
        var totalW = hhW + colonW + mmW;
        var startX = cx - totalW / 2;

        if (_ambientGlow) {
            dc.setColor(_accDim14, CLEAR);
            dc.drawText(startX + hhW + colonW + mmW / 2, ty + (2 * s).toNumber(), hf, _mmStr, JUST);
        }
        dc.setColor(_dataCol, CLEAR);
        dc.drawText(startX + hhW / 2, ty, hf, _hhStr, JUST);
        dc.setColor(Cfg.dim(_acc, 0.55 + 0.45 * breath), CLEAR);
        dc.drawText(startX + hhW + colonW / 2, ty - (4 * s).toNumber(), hf, ":", JUST);
        dc.setColor(_acc, CLEAR);
        dc.drawText(startX + hhW + colonW + mmW / 2, ty, hf, _mmStr, JUST);

        // Optional compact seconds badge to the right of time
        if (_showSeconds) {
            var sx = startX + totalW + (22 * s).toNumber();
            var maxSx = (394 * s).toNumber();
            if (sx > maxSx) { sx = maxSx; }
            dc.setColor(Cfg.TILE_BG, CLEAR);
            var bw = (38 * s).toNumber();
            var bh = (28 * s).toNumber();
            dc.fillRoundedRectangle(sx - bw / 2, ty + (14 * s).toNumber() - bh / 2, bw, bh, (8 * s).toNumber());
            dc.setPenWidth(1);
            dc.setColor(_accDim42, CLEAR);
            dc.drawRoundedRectangle(sx - bw / 2, ty + (14 * s).toNumber() - bh / 2, bw, bh, (8 * s).toNumber());
            dc.setColor(_acc, CLEAR);
            dc.drawText(sx, ty + (14 * s).toNumber(), pick(_secFont, Graphics.FONT_XTINY), _secStr, JUST);
        }

        // Luminous horizon rule separating clock & 3+2 mosaic deck
        var ruleY = (216 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_mutedDim22, CLEAR);
        dc.drawLine(cx - (156 * s).toNumber(), ruleY, cx + (156 * s).toNumber(), ruleY);
        var pHalf = ((26.0 + 22.0 * breath + 18.0 * secPulse) * s).toNumber();
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(Cfg.lerp(_accDim65, WHITE, 0.25 * secPulse), CLEAR);
        dc.drawLine(cx - pHalf, ruleY, cx + pHalf, ruleY);

        // 1 (header capsule) + 3 + 2 tiles
        drawAllTiles(dc, s);
    }

    // ==================== STYLE 3: CHRONO (Full-Dial Architectural Analog) ====================
    private function drawStyleChrono(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float, breath as Float) as Void {
        // Brushed obsidian outer chapter ring
        var rOut = (214 * s).toNumber();
        var rIn = (192 * s).toNumber();
        dc.setColor(0x0A1019, CLEAR);
        dc.fillCircle(cx, cy, rOut);
        dc.setColor(BLACK, CLEAR);
        dc.fillCircle(cx, cy, rIn);
        dc.setPenWidth(1);
        dc.setColor(_mutedDim22, CLEAR);
        dc.drawCircle(cx, cy, rOut);
        dc.drawCircle(cx, cy, rIn);

        // 60 engraved minute ticks + 12 faceted hour batons
        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            if (i % 5 == 0) {
                var isCard = (i % 15 == 0);
                var len = isCard ? 18.0 * s : 13.0 * s;
                var hw = isCard ? 2.6 * s : 1.8 * s;
                var col = (i == 0) ? Cfg.lerp(_acc, WHITE, 0.25 * breath) : (isCard ? _acc : _dataCol);
                drawRadialBaton(dc, cx, cy, a, rOut - len, rOut - 2.0 * s, hw, col);
            } else {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim40, CLEAR);
                dc.drawLine((cx + ca * (rOut - 6.0 * s)).toNumber(), (cy + sa * (rOut - 6.0 * s)).toNumber(),
                            (cx + ca * (rOut - 2.0 * s)).toNumber(), (cy + sa * (rOut - 2.0 * s)).toNumber());
            }
        }

        // Subtle recessed date window between 12 o'clock subdial and center hub
        if (_showDate) {
            var dw = (108 * s).toNumber();
            var dh = (22 * s).toNumber();
            var dy = (130 * s).toNumber();
            dc.setColor(Cfg.TILE_BG, CLEAR);
            dc.fillRoundedRectangle(cx - dw / 2, dy - dh / 2, dw, dh, (7 * s).toNumber());
            dc.setPenWidth(1);
            dc.setColor(_mutedDim40, CLEAR);
            dc.drawRoundedRectangle(cx - dw / 2, dy - dh / 2, dw, dh, (7 * s).toNumber());
            dc.setColor(_dataCol, CLEAR);
            dc.drawText(cx, dy, pick(_tileLblFont, Graphics.FONT_XTINY), _dateText, JUST);
        }

        // 6 symmetrical orbital subdial complication modules (drawn beneath hands)
        drawAllTiles(dc, s);

        // Full-diameter architectural hands with dark backing halo for universal legibility
        var secFrac = smoothSec / 60.0;
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
        var hrAng = hrFrac * TWO_PI - HALF_PI;
        var minAng = minFrac * TWO_PI - HALF_PI;

        // Subtle obsidian contrast outline behind hands so they never clash with subdial digits
        drawFacetedHand(dc, cx, cy, hrAng, 108.0 * s, 20.0 * s, 8.2 * s, BLACK, BLACK);
        drawFacetedHand(dc, cx, cy, hrAng, 106.0 * s, 18.0 * s, 6.2 * s, _dataCol, Cfg.dim(_dataCol, 0.58));

        drawFacetedHand(dc, cx, cy, minAng, 162.0 * s, 24.0 * s, 6.4 * s, BLACK, BLACK);
        drawFacetedHand(dc, cx, cy, minAng, 160.0 * s, 22.0 * s, 4.6 * s, WHITE, Cfg.lerp(_acc, WHITE, 0.35));

        if (_showSeconds) {
            drawSweepSecondHand(dc, cx, cy, secFrac * TWO_PI - HALF_PI, 186.0 * s, 30.0 * s, s);
        }

        var capR = (8 * s).toNumber();
        if (capR < 5) { capR = 5; }
        dc.setColor(_acc, CLEAR);
        dc.fillCircle(cx, cy, capR);
        dc.setColor(BLACK, CLEAR);
        dc.fillCircle(cx, cy, capR / 2);
    }

    // ==================== STYLE 4: MINIMAL (Editorial Focus) ====================
    private function drawStyleMinimal(dc as Dc, cx as Number, cy as Number, s as Float,
                                      smoothSec as Float, breath as Float, secPulse as Float) as Void {
        // Ultra-clean perimeter track + gliding luminous seconds arc
        var rRing = (217 * s).toNumber();
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_mutedDim22, CLEAR);
        dc.drawCircle(cx, cy, rRing);

        if (_showSeconds) {
            var degHead = 90.0 - (smoothSec / 60.0) * 360.0;
            var degTail = degHead + 28.0;
            if (_ambientGlow) {
                dc.setPenWidth((6 * s).toNumber() < 3 ? 3 : (6 * s).toNumber());
                dc.setColor(_accDim25, CLEAR);
                dc.drawArc(cx, cy, rRing, Graphics.ARC_CLOCKWISE, degTail.toNumber(), degHead.toNumber());
            }
            dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
            dc.setColor(_acc, CLEAR);
            dc.drawArc(cx, cy, rRing, Graphics.ARC_CLOCKWISE, degTail.toNumber(), degHead.toNumber());
        }

        // Date eyebrow
        if (_showDate) {
            dc.setColor(_mutedDim60, CLEAR);
            dc.drawText(cx, (132 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
        }

        // Giant editorial digital time centered between left/right edge pills
        var ty = (212 * s).toNumber();
        var mf = pick(_minTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var colonW = dc.getTextWidthInPixels(":", mf);
        var hhW = dc.getTextWidthInPixels(_hhStr, mf);
        var mmW = dc.getTextWidthInPixels(_mmStr, mf);
        var totalW = hhW + colonW + mmW;
        var startX = cx - totalW / 2;

        dc.setColor(_dataCol, CLEAR);
        dc.drawText(startX + hhW / 2, ty, mf, _hhStr, JUST);
        dc.setColor(Cfg.dim(_acc, 0.50 + 0.50 * breath), CLEAR);
        dc.drawText(startX + hhW + colonW / 2, ty - (5 * s).toNumber(), mf, ":", JUST);
        dc.setColor(WHITE, CLEAR);
        dc.drawText(startX + hhW + colonW + mmW / 2, ty, mf, _mmStr, JUST);

        // Breathing minimal horizon rule + optional seconds numeral
        var lineY = (274 * s).toNumber();
        var halfLine = ((36.0 + 16.0 * breath + 10.0 * secPulse) * s).toNumber();
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.drawLine(cx - halfLine, lineY, cx + halfLine, lineY);

        if (_showSeconds) {
            dc.setColor(_mutedDim60, CLEAR);
            dc.drawText(cx, (295 * s).toNumber(), pick(_secFont, Graphics.FONT_XTINY), _secStr, JUST);
        }

        // 6 slim perimeter tiles (2 top, 2 side wings, 2 bottom)
        drawAllTiles(dc, s);
    }

    // ==================== SHARED RENDERING PRIMITIVES ====================
    private function drawOrbitalBezel(dc as Dc, cx as Number, cy as Number, s as Float,
                                      smoothSec as Float, breath as Float, accentHours as Boolean) as Void {
        var rOut = 223.0 * s;
        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            var isHr = (i % 5 == 0);
            var len = isHr ? 8.0 * s : 4.0 * s;
            dc.setPenWidth(isHr ? ((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber()) : 1);
            var col = isHr ? (accentHours ? _accDim65 : _mutedDim60) : _mutedDim22;
            dc.setColor(col, CLEAR);
            dc.drawLine((cx + ca * (rOut - len)).toNumber(), (cy + sa * (rOut - len)).toNumber(),
                        (cx + ca * rOut).toNumber(), (cy + sa * rOut).toNumber());
        }

        if (_showSeconds) {
            var secAng = (smoothSec / 60.0) * TWO_PI - HALF_PI;
            var rDot = 219.0 * s;
            var dx = (cx + Math.cos(secAng).toFloat() * rDot).toNumber();
            var dy = (cy + Math.sin(secAng).toFloat() * rDot).toNumber();
            if (_ambientGlow) {
                dc.setColor(_accDim25, CLEAR);
                dc.fillCircle(dx, dy, (7 * s).toNumber() < 4 ? 4 : (7 * s).toNumber());
            }
            dc.setColor(Cfg.lerp(_acc, WHITE, 0.35 * breath), CLEAR);
            dc.fillCircle(dx, dy, (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        }
    }

    private function drawAllTiles(dc as Dc, s as Float) as Void {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            // Hide the tile currently being pulsed by the native Watch Face Editor
            if (_editingComplication && _selectedSlotId == (i + 1)) {
                continue;
            }
            drawTile(dc, i, s);
        }
    }

    private function drawTile(dc as Dc, idx as Number, s as Float) as Void {
        var r = _slotRects[idx];
        var x = r[0];
        var y = r[1];
        var w = r[2];
        var h = r[3];
        var rad = r[4];
        var variant = r[5];

        var val = _slotVals[idx];
        var lbl = _slotLbls[idx];
        var hasBar = (_slotFracs[idx] >= 0.0);
        var dispFrac = _dispFracs[idx];
        var isLow = _slotLowBatt[idx];
        var barCol = isLow ? Cfg.LOW_BATT_RED : _acc;
        var trackCol = isLow ? _lowDim25 : _accDim25;
        var valCol = isLow ? Cfg.LOW_BATT_RED : _dataCol;

        if (_tileFrames) {
            var bgCol = (variant == 4) ? 0x0A0F17 : Cfg.TILE_BG;
            dc.setColor(bgCol, CLEAR);
            dc.fillRoundedRectangle(x, y, w, h, rad);
            dc.setPenWidth(1);
            var bCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.55)
                             : ((variant == 4) ? _mutedDim22 : _tileBorder);
            dc.setColor(bCol, CLEAR);
            dc.drawRoundedRectangle(x, y, w, h, rad);
        }

        var isNarrow = (w <= (94 * s).toNumber());
        var vf = (val.length() >= 5 && isNarrow)
            ? pick(_tileValCompactFont, Graphics.FONT_XTINY)
            : pick(_tileValFont, Graphics.FONT_SMALL);
        var lf = pick(_tileLblFont, Graphics.FONT_XTINY);
        var mcx = x + w / 2;

        if (variant == 1) {
            // Horizontal crown capsule: label left, value right, micro track along bottom
            var midY = hasBar ? (y + (h * 45) / 100) : (y + h / 2);
            dc.setColor(Cfg.MUTED_LABEL, CLEAR);
            dc.drawText(x + (w * 28) / 100, midY, lf, lbl, JUST);
            dc.setColor(valCol, CLEAR);
            dc.drawText(x + (w * 68) / 100, midY, vf, val, JUST);
        } else if (variant == 4) {
            // Slim editorial perimeter pill
            var valY = hasBar ? (y + (h * 34) / 100) : (y + (h * 40) / 100);
            var lblY = hasBar ? (y + (h * 66) / 100) : (y + (h * 74) / 100);
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, (val.length() >= 5) ? pick(_tileValCompactFont, Graphics.FONT_XTINY) : vf, val, JUST);
            dc.setColor(Cfg.MUTED_LABEL, CLEAR);
            dc.drawText(mcx, lblY, lf, lbl, JUST);
        } else {
            // Standard vertical mosaic card / side wing / Chrono subdial
            var valY = hasBar ? (y + (h * 36) / 100) : (y + (h * 40) / 100);
            var lblY = hasBar ? (y + (h * 68) / 100) : (y + (h * 74) / 100);
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, vf, val, JUST);
            dc.setColor(Cfg.MUTED_LABEL, CLEAR);
            dc.drawText(mcx, lblY, lf, lbl, JUST);
        }

        // Micro progress bar tucked cleanly inside lower tile margin
        if (hasBar && _tileFrames) {
            var pad = (variant == 1) ? (w * 16) / 100 : (w * 18) / 100;
            var barW = w - pad * 2;
            var barH = (3 * s).toNumber();
            if (barH < 2) { barH = 2; }
            var barY = y + h - (7 * s).toNumber();
            if (barW > 8) {
                dc.setColor(trackCol, CLEAR);
                dc.fillRoundedRectangle(x + pad, barY, barW, barH, 1);
                var fillW = (barW * Cfg.clamp01(dispFrac)).toNumber();
                if (fillW > 2) {
                    dc.setColor(barCol, CLEAR);
                    dc.fillRoundedRectangle(x + pad, barY, fillW, barH, 1);
                }
            }
        }
    }

    private function drawRadialBaton(dc as Dc, cx as Number, cy as Number, ang as Float,
                                     r0 as Float, r1 as Float, hw as Float, col as Number) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa * hw;
        var py = ca * hw;
        var x0 = cx.toFloat() + ca * r0;
        var y0 = cy.toFloat() + sa * r0;
        var x1 = cx.toFloat() + ca * r1;
        var y1 = cy.toFloat() + sa * r1;
        var p0 = _batonPts[0]; p0[0] = x0 + px; p0[1] = y0 + py;
        var p1 = _batonPts[1]; p1[0] = x1 + px; p1[1] = y1 + py;
        var p2 = _batonPts[2]; p2[0] = x1 - px; p2[1] = y1 - py;
        var p3 = _batonPts[3]; p3[0] = x0 - px; p3[1] = y0 - py;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_batonPts as Array<Point2D>);
    }

    private function drawFacetedHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                     len as Float, tail as Float, hw as Float,
                                     colLight as Number, colDark as Number) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;
        var bx = cx.toFloat() - ca * tail;
        var by = cy.toFloat() - sa * tail;
        var midX = cx.toFloat() + ca * (len * 0.22);
        var midY = cy.toFloat() + sa * (len * 0.22);
        var tx = cx.toFloat() + ca * len;
        var ty = cy.toFloat() + sa * len;
        var tailHw = hw * 0.45;

        // Bright upper facet
        var a0 = _facetA[0]; a0[0] = bx; a0[1] = by;
        var a1 = _facetA[1]; a1[0] = bx + px * tailHw; a1[1] = by + py * tailHw;
        var a2 = _facetA[2]; a2[0] = midX + px * hw; a2[1] = midY + py * hw;
        var a3 = _facetA[3]; a3[0] = tx; a3[1] = ty;
        dc.setColor(colLight, CLEAR);
        dc.fillPolygon(_facetA as Array<Point2D>);

        // Shaded lower facet
        var b0 = _facetB[0]; b0[0] = bx; b0[1] = by;
        var b1 = _facetB[1]; b1[0] = tx; b1[1] = ty;
        var b2 = _facetB[2]; b2[0] = midX - px * hw; b2[1] = midY - py * hw;
        var b3 = _facetB[3]; b3[0] = bx - px * tailHw; b3[1] = by - py * tailHw;
        dc.setColor(colDark, CLEAR);
        dc.fillPolygon(_facetB as Array<Point2D>);
    }

    private function drawSweepSecondHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                         len as Float, tail as Float, s as Float) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var tx = (cx + ca * len).toNumber();
        var ty = (cy + sa * len).toNumber();
        var bx = (cx - ca * tail).toNumber();
        var by = (cy - sa * tail).toNumber();
        if (_ambientGlow) {
            dc.setPenWidth((5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
            dc.setColor(_accDim25, CLEAR);
            dc.drawLine(bx, by, tx, ty);
        }
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_acc, CLEAR);
        dc.drawLine(bx, by, tx, ty);

        // Luminous needle tip dot
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(tx, ty, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
    }

    // ==================== ALWAYS-ON DISPLAY (Pure Black, 0 px diff) ====================
    private function drawAlwaysOn(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        var m = ct.min;
        var dx = 0;
        var dy = 0;
        if (_burnInShift) {
            dx = (((m % 5) - 2) * 3 * s).toNumber();
            dy = ((((m / 5) % 5) - 2) * 3 * s).toNumber();
        }
        var ax = cx + dx;
        var ay = cy + dy;

        var isAnalogAod = (_style == Cfg.STYLE_STUDIO || _style == Cfg.STYLE_CHRONO);
        if (isAnalogAod) {
            var rDial = 136.0 * s;
            for (var i = 0; i < 12; i++) {
                var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
                var ca = Math.cos(a).toFloat();
                var sa = Math.sin(a).toFloat();
                var len = (i % 3 == 0) ? 12.0 * s : 6.0 * s;
                dc.setPenWidth((i % 3 == 0) ? 2 : 1);
                dc.setColor((i == 0) ? _accDim42 : _mutedDim40, CLEAR);
                dc.drawLine((ax + ca * (rDial - len)).toNumber(), (ay + sa * (rDial - len)).toNumber(),
                            (ax + ca * rDial).toNumber(), (ay + sa * rDial).toNumber());
            }
            var minFrac = ct.min.toFloat() / 60.0;
            var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
            drawFacetedHand(dc, ax, ay, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 12.0 * s, 5.2 * s, _dataDim50, _dataDim32);
            drawFacetedHand(dc, ax, ay, minFrac * TWO_PI - HALF_PI, rDial * 0.84, 14.0 * s, 3.8 * s, _accDim42, Cfg.dim(_acc, 0.28));
            dc.setColor(_accDim42, CLEAR);
            dc.fillCircle(ax, ay, (5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
            dc.setColor(BLACK, CLEAR);
            dc.fillCircle(ax, ay, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());

            if (_aodContent == 0) {
                var batt = System.getSystemStats().battery.toNumber();
                var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
                dc.setColor(_mutedDim40, CLEAR);
                dc.drawText(ax, ay + (164 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
            }
        } else {
            var tf = pick(_aodTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
            dc.setColor(_dataDim50, CLEAR);
            dc.drawText(ax, ay - (12 * s).toNumber(), tf, _timeStr, JUST);

            dc.setPenWidth(1);
            dc.setColor(_accDim42, CLEAR);
            dc.drawLine(ax - (48 * s).toNumber(), ay + (46 * s).toNumber(), ax + (48 * s).toNumber(), ay + (46 * s).toNumber());

            if (_aodContent == 0) {
                var batt = System.getSystemStats().battery.toNumber();
                var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
                dc.setColor(_mutedDim40, CLEAR);
                dc.drawText(ax, ay + (74 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
            }
        }
    }
}
