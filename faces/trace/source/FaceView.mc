import Toybox.Application;
import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Trace: PCB signal-routing watch face for Garmin fenix 8 AMOLED (454x454).
// Chamfered chip with time at center, 6 solder pads with 45-degree traces and a
// current loop as seconds indicator, WatchFaceConfig API 5.1.0 editor support,
// Hold-to-Launch, smooth 15 fps High-Power motion and 0-px-diff Always-On Display.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67;      // ~15 fps (above Garmin's 50 ms minimum)
    private const BAR_ANIM_MS = 700;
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
    private var _appSettingsLoaded as Boolean = false;
    private var _compCb as Complications.ComplicationChangedCallback? = null;
    private var _subscribedIds as Array<Complications.Id> = [] as Array<Complications.Id>;
    private var _compDirty as Boolean = false;
    private var _lastCompReqMs as Number = 0;
    private var _hlRefs as Array<WatchUi.ComplicationDrawableRef?>;
    private var _hlRectKeys as Array<String>;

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

    // Effective resolved palette (honors companion ColorTheme override when non-zero)
    private var _effAcc as Number = Cfg.DEFAULT_ACCENT;
    private var _effSec as Number = 0x38B6FF;
    private var _effData as Number = Cfg.DEFAULT_DATA;
    private var _pureBlack as Boolean = false;

    // Pre-computed palette cache (zero per-frame recomputation)
    private var _accDim48 as Number = 0;
    private var _accDim28 as Number = 0;
    private var _secDim65 as Number = 0;
    private var _secDim40 as Number = 0;
    private var _dataDim55 as Number = 0;
    private var _lblCol as Number = 0;
    private var _mutedDim65 as Number = 0;
    private var _lowDim25 as Number = 0;

    // Trace surface cache (painted only when !_pureBlack)
    private var _boardCol as Number = 0;
    private var _traceCol as Number = 0;
    private var _hatchCol as Number = 0;
    private var _blackTileBorder as Number = 0;
    private var _diamondPts as Array<Array<Numeric>>;
    private var _chipPts as Array<Array<Numeric>>;
    private var _handPts as Array<Array<Numeric>>;
    private var _loopSmall as Array<Float>;
    private var _loopBig as Array<Float>;
    private var _pulseMs as Array<Number>;

    // Phone-side Connect IQ settings cache
    private var _colorTheme as Number = Cfg.THEME_ON_WATCH;
    private var _pulseMotion as Boolean = true;
    private var _timeFormat as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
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
    private var _slotIcons as Array<Number>;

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
    private var _dateText as String = "";

    // Fonts
    private var _fontW as Number = -1;
    private var _heroTimeFont as VectorFont? = null;
    private var _insetTimeFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _tileValFont as VectorFont? = null;
    private var _tileValCompactFont as VectorFont? = null;
    private var _tileLblFont as VectorFont? = null;
    private var _aodTimeFont as VectorFont? = null;

    // Cached text widths (RC-7): slot widths per refresh/config, time/date per minute
    private var _txtWCache as Array<String>;
    private var _txtWCacheFontW as Array<Number>;
    private var _txtWCacheVals as Array<Number>;
    private var _timeWHH as Array<Number>;
    private var _timeWMM as Array<Number>;
    private var _timeWKeys as Array<Number>;
    private var _dateWCache as Number = -1;
    private var _dateWKey as Number = -1;

    // Reusable geometry & highlight drawable (zero per-frame allocations)
    private var _triPts as Array<Array<Numeric>>;
    private var _highlightDrawable as TraceHighlight;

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
        _slotIcons = [Cfg.ICON_BATT, Cfg.ICON_STEPS, Cfg.ICON_HR, Cfg.ICON_TEMP, Cfg.ICON_BODY, Cfg.ICON_CAL];
        _dispFracs = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
        _startFracs = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0];

        _hlRefs = [null, null, null, null, null, null];
        _hlRectKeys = ["", "", "", "", "", ""];
        _txtWCache = ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""];
        _txtWCacheFontW = [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1];
        _txtWCacheVals = [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1];
        _timeWHH = [-1, -1, -1, -1];
        _timeWMM = [-1, -1, -1, -1];
        _timeWKeys = [-1, -1, -1, -1];
        _triPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _diamondPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _chipPts = [
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0],
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]
        ];
        _handPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _pulseMs = [-1, -1, -1, -1, -1, -1];
        _loopSmall = sampleLoop(TraceLayout.CHIP_SMALL);
        _loopBig = sampleLoop(TraceLayout.CHIP_BIG);
        _diamondPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _highlightDrawable = new TraceHighlight();

        initDefaultComplications();
        refreshAppSettings();
        rebuildPaletteCache();
        TraceLayout.fillScaled(_style, _screenW, _slotRects);
    }

    // Samples the chamfered current-loop path (expanded 8 px around the chip) every ~12 px.
    private function sampleLoop(chip as Array<Number>) as Array<Float> {
        var x = (chip[0] - 8).toFloat();
        var y = (chip[1] - 8).toFloat();
        var w = (chip[2] + 16).toFloat();
        var h = (chip[3] + 16).toFloat();
        var c = (chip[4] + 8).toFloat();
        var corners = [
            [x + c, y], [x + w - c, y], [x + w, y + c], [x + w, y + h - c],
            [x + w - c, y + h], [x + c, y + h], [x, y + h - c], [x, y + c]
        ];
        var pts = [] as Array<Float>;
        for (var e = 0; e < 8; e++) {
            var a = corners[e];
            var b = corners[(e + 1) % 8];
            var ax = a[0] as Float;
            var ay = a[1] as Float;
            var dx = (b[0] as Float) - ax;
            var dy = (b[1] as Float) - ay;
            var segLen = Math.sqrt(dx * dx + dy * dy).toFloat();
            var steps = (segLen / 12.0).toNumber();
            if (steps < 1) { steps = 1; }
            for (var k2 = 0; k2 < steps; k2++) {
                var f = k2.toFloat() / steps.toFloat();
                pts.add(ax + dx * f);
                pts.add(ay + dy * f);
            }
        }
        return pts;
    }

    private function initDefaultComplications() as Void {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var defType = Cfg.DEFAULT_COMP_TYPES[i] as Complications.Type;
            _slotCompIds[i] = new Complications.Id(defType);
            _slotLbls[i] = ComplicationStore.defaultLabelForType(defType);
            _slotIcons[i] = ComplicationStore.iconForType(defType);
        }
    }

    private function rebuildPaletteCache() as Void {
        _pureBlack = Cfg.isPureBlackStyle(_style) || (_colorTheme == Cfg.THEME_PURE_BLACK);

        var preset = Cfg.themeColors(_colorTheme);
        if (preset != null) {
            _effAcc = preset[0];
            _effSec = preset[1];
            _effData = preset[2];
        } else {
            _effAcc = _acc;
            _effSec = Cfg.harmonicSecondary(_acc);
            _effData = _dataCol;
        }

        _accDim48 = Cfg.dim(_effAcc, 0.62);
        _accDim28 = Cfg.dim(_effAcc, 0.40);
        _secDim65 = Cfg.dim(_effSec, 0.72);
        _secDim40 = Cfg.dim(_effSec, 0.48);
        _dataDim55 = Cfg.dim(_effData, 0.62);
        _lblCol = Cfg.lerp(Cfg.MUTED_LABEL, _effSec, 0.12);
        _mutedDim65 = Cfg.dim(_lblCol, 0.82);
        _lowDim25 = Cfg.dim(Cfg.LOW_BATT_RED, 0.35);

        _boardCol = _pureBlack ? 0x000000 : Cfg.lerp(Cfg.BOARD, _effSec, 0.05);
        _traceCol = _pureBlack ? Cfg.dim(_effSec, 0.55) : Cfg.dim(Cfg.SILVER, 0.45);
        _hatchCol = Cfg.lerp(Cfg.BOARD, _effSec, 0.10);
        _blackTileBorder = Cfg.lerp(Cfg.dim(_effAcc, 0.72), _effSec, 0.28);
    }

    public function refreshAppSettings() as Void {
        // RC-9: in edit mode never re-read Properties once loaded.
        if (_editMode && _appSettingsLoaded) { return; }
        var nColorTheme = Cfg.num("ColorTheme", Cfg.THEME_ON_WATCH);
        var nTimeFormat = Cfg.num("TimeFormat", 0);
        var nShowSeconds = Cfg.flag("ShowSeconds", true);
        var nShowDate = Cfg.flag("ShowDate", true);
        var nDateFormat = Cfg.num("DateFormat", 0);
        var nPulseMotion = Cfg.flag("PulseMotion", true);
        var nCalGoal = Cfg.num("CalGoal", 2400);
        var nHrMax = Cfg.num("HrMax", 190);
        var nAodContent = Cfg.num("AodContent", 0);
        var nBurnInShift = Cfg.flag("BurnInShift", true);
        var changed = !_appSettingsLoaded
            || nColorTheme != _colorTheme || nTimeFormat != _timeFormat
            || nShowSeconds != _showSeconds || nShowDate != _showDate
            || nDateFormat != _dateFormat || nPulseMotion != _pulseMotion
            || nCalGoal != _calGoal || nHrMax != _hrMax
            || nAodContent != _aodContent || nBurnInShift != _burnInShift;
        _colorTheme = nColorTheme;
        _timeFormat = nTimeFormat;
        _showSeconds = nShowSeconds;
        _showDate = nShowDate;
        _dateFormat = nDateFormat;
        _pulseMotion = nPulseMotion;
        _calGoal = nCalGoal;
        _hrMax = nHrMax;
        _aodContent = nAodContent;
        _burnInShift = nBurnInShift;
        _appSettingsLoaded = true;
        if (changed) {
            _lastTimeKey = -1;
            _lastDateKey = -1;
            _lastMetricSec = -1;
            rebuildPaletteCache();
            refreshAllComplications(false);
        }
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
                TraceLayout.fillScaled(_style, _screenW, _slotRects);
                refreshAllComplications(false);
            }
        } else {
            TraceLayout.fillScaled(_style, _screenW, _slotRects);
            refreshAllComplications(false);
        }

        if (!_editMode) {
            syncComplicationSubscriptions();
        }
    }

    function onShow() as Void {
        _visible = true;
        refreshAppSettings();
        if (!_editMode && !_subscribed) {
            syncComplicationSubscriptions();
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
        if (_compDirty) {
            _compDirty = false;
            _lastCompReqMs = System.getTimer();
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

    public function setConfigId(id as WatchFaceConfig.Id?) as Void {
        _configId = id;
    }

    public function setEditingSlot(slotId as Number) as Void {
        _editingComplication = true;
        _selectedSlotId = slotId;
    }

    // Applies WatchFaceConfig.Settings safely with null/invalid guards for every field.
    // Full (committed) apply: diff-based palette/layout/slot refresh, one subscription sync.
    public function applyWatchFaceConfig(config as WatchFaceConfig.Settings, editedType as WatchUi.WatchFaceConfigType?) as Void {
        applyWatchFaceConfigInternal(config, editedType, true);
    }

    // Preview apply while the editor is still uncommitted (RC-2): style/accent/data color
    // and changed slots only; never unsubscribe/resubscribe, never a full refreshAll.
    public function applyWatchFaceConfigPreview(config as WatchFaceConfig.Settings, editedType as WatchUi.WatchFaceConfigType?) as Void {
        applyWatchFaceConfigInternal(config, editedType, false);
    }

    private function applyWatchFaceConfigInternal(config as WatchFaceConfig.Settings, editedType as WatchUi.WatchFaceConfigType?, committed as Boolean) as Void {
        var newStyle = Cfg.clampStyle(config.styleId);

        var newAcc = Cfg.DEFAULT_ACCENT;
        var accentObj = config.accentColor;
        if (accentObj != null && accentObj.color != null) {
            newAcc = Cfg.safeColor(accentObj.color as Number, Cfg.DEFAULT_ACCENT);
        }

        var newDataCol = Cfg.DEFAULT_DATA;
        var dataObj = config.complicationColor;
        if (dataObj != null && dataObj.color != null) {
            newDataCol = Cfg.safeColor(dataObj.color as Number, Cfg.DEFAULT_DATA);
        }

        var styleChanged = (newStyle != _style);
        var visualChanged = styleChanged || (newAcc != _acc) || (newDataCol != _dataCol);
        _style = newStyle;
        _acc = newAcc;
        _dataCol = newDataCol;

        if (visualChanged) {
            rebuildPaletteCache();
        }
        if (styleChanged) {
            TraceLayout.fillScaled(_style, _screenW, _slotRects);
            for (var h = 0; h < Cfg.SLOT_COUNT; h++) {
                _hlRefs[h] = null;
                _hlRectKeys[h] = "";
            }
        }

        var compsChanged = false;
        var compSettings = config.complicationSettings;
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
                    refreshSlot(slotIdx, false);
                }
            }
        }
        // Preview of the selected complication: refresh only that slot.
        if (!committed && editedType == WatchUi.WATCH_FACE_CONFIG_TYPE_COMPLICATION
            && _selectedSlotId >= 1 && _selectedSlotId <= Cfg.SLOT_COUNT) {
            refreshSlot(_selectedSlotId - 1, false);
        }

        if (committed && compsChanged && !_editMode) {
            syncComplicationSubscriptions();
        }

        _editingComplication = (editedType == WatchUi.WATCH_FACE_CONFIG_TYPE_COMPLICATION);
        if (!_editingComplication) {
            _selectedSlotId = -1;
        }
        if (visualChanged || compsChanged) {
            WatchUi.requestUpdate();
        }
    }

    public function endComplicationEditing() as Void {
        _editingComplication = false;
        _selectedSlotId = -1;
        WatchUi.requestUpdate();
    }

    // Single tile-font decision shared by drawTile() and the editor highlight (RC-7):
    // compact when len>=6, or len>=5 in narrow/capsule tiles, or len>=4 in very narrow tiles.
    private function tileUseCompact(val as String, w as Number, variant as Number) as Boolean {
        var isNarrow = (w <= (94 * _screenW / 454));
        var isVeryNarrow = (w <= (76 * _screenW / 454));
        return ((val.length() >= 5 && (isNarrow || variant == 1)) ||
                (val.length() >= 4 && isVeryNarrow) ||
                val.length() >= 6);
    }

    private function chooseTileFonts(val as String, w as Number, variant as Number) as Array<FontType> {
        var useCompact = tileUseCompact(val, w, variant);
        var vf = useCompact
            ? pick(_tileValCompactFont, Graphics.FONT_XTINY)
            : pick(_tileValFont, Graphics.FONT_SMALL);
        var lf = pick(_tileLblFont, Graphics.FONT_XTINY);
        return [vf, lf];
    }

    private function rectKeyOf(rect as Array<Number>) as String {
        return rect[0].toString() + "," + rect[1].toString() + "," + rect[2].toString() + ","
            + rect[3].toString() + "," + rect[4].toString() + "," + rect[5].toString();
    }

    // Native Watch Face Editor: returns highlight drawable + bounding box for a complication slot.
    // Cache-only (RC-1): never requests an update; refreshes the slot only when its cid changed.
    public function getHighlightDrawableRef(complication as WatchFaceConfig.ComplicationRef) as WatchUi.ComplicationDrawableRef or Null {
        var uid = complication.uniqueIdentifier;
        if (uid == null || uid < 1 || uid > Cfg.SLOT_COUNT) {
            return null;
        }
        var slotIdx = uid - 1;
        var cid = complication.complicationId;
        if (cid != null) {
            var prev = _slotCompIds[slotIdx];
            if (prev == null || !prev.equals(cid)) {
                _slotCompIds[slotIdx] = cid;
                refreshSlot(slotIdx, false);
            }
        }

        _editingComplication = true;
        _selectedSlotId = uid;

        var rect = _slotRects[slotIdx];
        var val = _slotVals[slotIdx];
        var lbl = _slotLbls[slotIdx];
        var frac = _slotFracs[slotIdx];
        var fonts = chooseTileFonts(val, rect[2], rect[5]);
        var vf = fonts[0];
        var lf = fonts[1];
        var valCol = _slotLowBatt[slotIdx] ? Cfg.LOW_BATT_RED : _effData;

        _highlightDrawable.configure(rect, val, lbl, frac, _effAcc, _effSec, valCol, _pureBlack, vf, lf);

        var key = rectKeyOf(rect);
        var cached = _hlRefs[slotIdx];
        if (cached != null && _hlRectKeys[slotIdx].equals(key)) {
            return cached;
        }
        var refr = new WatchUi.ComplicationDrawableRef({
            :drawable => _highlightDrawable,
            :boundingBox => _highlightDrawable.getBoundingBox()
        });
        _hlRefs[slotIdx] = refr;
        _hlRectKeys[slotIdx] = key;
        return refr;
    }

    // Returns 1..6 if (x, y) lies within a tile in the active style, otherwise null.
    public function hitTestSlot(x as Number, y as Number) as Number? {
        return TraceLayout.hitTest(_slotRects, x, y);
    }

    // Returns active Complications.Id at screen coordinates (x, y), or null.
    public function getComplicationIdAt(x as Number, y as Number) as Complications.Id? {
        var slotId = TraceLayout.hitTest(_slotRects, x, y);
        if (slotId == null || slotId < 1 || slotId > Cfg.SLOT_COUNT) {
            return null;
        }
        return _slotCompIds[slotId - 1];
    }

    public function getStyle() as Number {
        return _style;
    }

    public function getAccentColor() as Number {
        return _effAcc;
    }

    public function getSecondaryColor() as Number {
        return _effSec;
    }

    public function getDataColor() as Number {
        return _effData;
    }

    public function isPureBlackMode() as Boolean {
        return _pureBlack;
    }

    // RC-3: diff-based subscription sync. Signature = ordered unique active IDs;
    // unchanged signature is a no-op. Only removed IDs unsubscribe, only new IDs subscribe.
    public function syncComplicationSubscriptions() as Void {
        if (!(Toybox has :Complications)) { return; }
        var desired = [] as Array<Complications.Id>;
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var cid = _slotCompIds[i];
            if (cid == null) { continue; }
            var dup = false;
            for (var j = 0; j < desired.size(); j++) {
                if (desired[j].equals(cid)) {
                    dup = true;
                    break;
                }
            }
            if (!dup) {
                desired.add(cid);
            }
        }
        var same = _subscribed && (desired.size() == _subscribedIds.size());
        if (same) {
            for (var k = 0; k < desired.size(); k++) {
                if (!_subscribedIds[k].equals(desired[k])) {
                    same = false;
                    break;
                }
            }
        }
        if (same) { return; }
        try {
            if (_compCb == null) {
                _compCb = method(:onComplicationChanged);
            }
            Complications.registerComplicationChangeCallback(_compCb);
            for (var o = 0; o < _subscribedIds.size(); o++) {
                var oldId = _subscribedIds[o];
                var kept = false;
                for (var p = 0; p < desired.size(); p++) {
                    if (desired[p].equals(oldId)) {
                        kept = true;
                        break;
                    }
                }
                if (!kept) {
                    try {
                        if (Complications has :unsubscribeFromUpdates) {
                            Complications.unsubscribeFromUpdates(oldId);
                        }
                    } catch (e) {
                        // Gracefully skip unavailable complications
                    }
                }
            }
            for (var n = 0; n < desired.size(); n++) {
                var newId = desired[n];
                var already = false;
                for (var q = 0; q < _subscribedIds.size(); q++) {
                    if (_subscribedIds[q].equals(newId)) {
                        already = true;
                        break;
                    }
                }
                if (!already) {
                    try {
                        Complications.subscribeToUpdates(newId);
                    } catch (e) {
                        // Gracefully skip unavailable complications
                    }
                }
            }
            _subscribedIds = desired;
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
        _subscribedIds = [] as Array<Complications.Id>;
        _subscribed = false;
    }

    // RC-10: coalesce bursts - at most one requestUpdate per 50 ms, no bar animation in edit/low-power.
    public function onComplicationChanged(id as Complications.Id) as Void {
        var updated = false;
        var animate = (!_editMode && !_lowPower);
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var cid = _slotCompIds[i];
            if (cid != null && cid.equals(id)) {
                refreshSlot(i, animate);
                updated = true;
            }
        }
        if (updated) {
            _compDirty = true;
            flushCompDirty(System.getTimer());
        }
    }

    private function flushCompDirty(nowMs as Number) as Void {
        if (!_compDirty || !_visible || _lowPower) { return; }
        if (nowMs - _lastCompReqMs < 50) { return; }
        _compDirty = false;
        _lastCompReqMs = nowMs;
        WatchUi.requestUpdate();
    }

    private function refreshAllComplications(animateBars as Boolean) as Void {
        ComplicationStore.beginRefresh();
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
        if ((res[0] as String) != _slotVals[slotIdx]) {
            _pulseMs[slotIdx] = System.getTimer();
        }
        _slotVals[slotIdx] = res[0] as String;
        _slotLbls[slotIdx] = res[1] as String;
        var newFrac = res[2] as Float;
        var prevFrac = _slotFracs[slotIdx];
        _slotFracs[slotIdx] = newFrac;
        _slotLowBatt[slotIdx] = res[3] as Boolean;
        _slotIcons[slotIdx] = res[4] as Number;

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
        // Damped-spring ease-out with slight overshoot (VU needle ballistics).
        var ease = 1.0 - 2.70158 * inv * inv * inv + 1.70158 * inv * inv;
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var tgt = (_slotFracs[i] >= 0.0) ? _slotFracs[i] : 0.0;
            _dispFracs[i] = _startFracs[i] + (tgt - _startFracs[i]) * ease;
        }
    }

    // RC-7: cached text widths. kind 0 = value, 1 = label, 2 = compact value.
    private function textWidthCached(dc as Dc, slotIdx as Number, kind as Number, txt as String, f as FontType) as Number {
        var idx = slotIdx * 3 + kind;
        if (_txtWCacheVals[idx] >= 0 && _txtWCacheFontW[idx] == _fontW && _txtWCache[idx].equals(txt)) {
            return _txtWCacheVals[idx];
        }
        var w = dc.getTextWidthInPixels(txt, f);
        _txtWCache[idx] = txt;
        _txtWCacheFontW[idx] = _fontW;
        _txtWCacheVals[idx] = w;
        return w;
    }

    private function timeTextWidths(dc as Dc, hf as FontType, tag as Number) as Array<Number> {
        var key = _lastTimeKey + _fontW * 10000 + tag * 10000000;
        if (_timeWKeys[tag] == key && _timeWHH[tag] >= 0) {
            return [_timeWHH[tag], _timeWMM[tag]];
        }
        var hhW = dc.getTextWidthInPixels(_hhStr, hf);
        var mmW = dc.getTextWidthInPixels(_mmStr, hf);
        _timeWHH[tag] = hhW;
        _timeWMM[tag] = mmW;
        _timeWKeys[tag] = key;
        return [hhW, mmW];
    }

    private function dateTextWidth(dc as Dc, df as FontType) as Number {
        var key = _lastDateKey + _fontW * 10000;
        if (_dateWKey == key && _dateWCache >= 0) {
            return _dateWCache;
        }
        var w = dc.getTextWidthInPixels(_dateText, df);
        _dateWCache = w;
        _dateWKey = key;
        return w;
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _heroTimeFont = vfont(true, Cfg.FONT_HERO_TIME, w);
        _insetTimeFont = vfont(true, Cfg.FONT_INSET_TIME, w);
        _dateFont = vfont(true, Cfg.FONT_DATE, w);
        _tileValFont = vfont(true, Cfg.FONT_TILE_VAL, w);
        _tileValCompactFont = vfont(true, Cfg.FONT_TILE_VAL_COMPACT, w);
        _tileLblFont = vfont(true, Cfg.FONT_TILE_LBL, w);
        _aodTimeFont = vfont(true, Cfg.FONT_AOD_TIME, w);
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
            TraceLayout.fillScaled(_style, _screenW, _slotRects);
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
        if (!_editMode && ct.sec != _lastMetricSec) {
            _lastMetricSec = ct.sec;
            refreshAllComplications(true);
        }
        if (!_editMode) {
            stepBarEasing(nowMs);
        }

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

        var animMs = nowMs - _animAnchorMs;
        if (animMs < 0) {
            _animAnchorMs = nowMs;
            animMs = 0;
        }

        dc.setColor(WHITE, BLACK);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        drawTrace(dc, cx, cy, s, ct, smoothSec, nowMs);
    }

    // ==================== TRACE BOARD (chip + traces + current loop + pads) ====================
    private function drawTrace(dc as Dc, cx as Number, cy as Number, s as Float,
                               ct as System.ClockTime, smoothSec as Float, nowMs as Number) as Void {
        if (!_pureBlack) {
            dc.setColor(Cfg.CANVAS, CLEAR);
            dc.fillRectangle(0, 0, (454 * s).toNumber(), (454 * s).toNumber());
            if (_style != Cfg.STYLE_BARE) {
                // ground-plane hatch in the corners
                dc.setPenWidth(1);
                dc.setColor(_hatchCol, CLEAR);
                for (var k = 0; k < 5; k++) {
                    var off = (k * 9 * s).toNumber();
                    dc.drawLine((18 * s).toNumber() + off, (32 * s).toNumber(), (32 * s).toNumber() + off, (18 * s).toNumber());
                    dc.drawLine((454 * s).toNumber() - (32 * s).toNumber() - off, (454 * s).toNumber() - (18 * s).toNumber(),
                                (454 * s).toNumber() - (18 * s).toNumber() - off, (454 * s).toNumber() - (32 * s).toNumber());
                }
            }
        }

        var chip = TraceLayout.chipRect(_style);
        var chipX = (chip[0] * s).toNumber();
        var chipY = (chip[1] * s).toNumber();
        var chipW = (chip[2] * s).toNumber();
        var chipH = (chip[3] * s).toNumber();
        var cham = (chip[4] * s).toNumber();

        drawTraces(dc, s, chipX, chipY, chipW, chipH, cham, nowMs);
        drawLoop(dc, s, ct, smoothSec);

        fillChipPts(chipX, chipY, chipW, chipH, cham);
        if (!_pureBlack && _style != Cfg.STYLE_BARE) {
            dc.setColor(_boardCol, CLEAR);
            dc.fillPolygon(_chipPts as Array<Point2D>);
        }
        dc.setPenWidth((_pureBlack || _style == Cfg.STYLE_BARE) ? 1 : 2);
        dc.setColor(_pureBlack ? _blackTileBorder : _accDim48, CLEAR);
        strokeChip(dc);

        drawChipContent(dc, cx, cy, s, ct);
        drawAllPads(dc, s);
    }

    private function fillChipPts(x as Number, y as Number, w as Number, h as Number, c as Number) as Void {
        var p0 = _chipPts[0]; p0[0] = (x + c).toFloat(); p0[1] = y.toFloat();
        var p1 = _chipPts[1]; p1[0] = (x + w - c).toFloat(); p1[1] = y.toFloat();
        var p2 = _chipPts[2]; p2[0] = (x + w).toFloat(); p2[1] = (y + c).toFloat();
        var p3 = _chipPts[3]; p3[0] = (x + w).toFloat(); p3[1] = (y + h - c).toFloat();
        var p4 = _chipPts[4]; p4[0] = (x + w - c).toFloat(); p4[1] = (y + h).toFloat();
        var p5 = _chipPts[5]; p5[0] = (x + c).toFloat(); p5[1] = (y + h).toFloat();
        var p6 = _chipPts[6]; p6[0] = x.toFloat(); p6[1] = (y + h - c).toFloat();
        var p7 = _chipPts[7]; p7[0] = x.toFloat(); p7[1] = (y + c).toFloat();
    }

    private function strokeChip(dc as Dc) as Void {
        for (var i = 0; i < 8; i++) {
            var a = _chipPts[i];
            var b = _chipPts[(i + 1) % 8];
            dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                        (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
        }
    }

    // Trace endpoints per slot: [chipX, chipY, padX, padY] in scaled px.
    private function traceEnds(slotIdx as Number, s as Float, chipX as Number, chipY as Number, chipW as Number, chipH as Number, cham as Number) as Array<Number> {
        var r = _slotRects[slotIdx];
        var px = r[0]; var py = r[1]; var pw = r[2]; var ph = r[3];
        var ccx = chipX + chipW / 2;
        var padCx = px + pw / 2;
        if (slotIdx == 0) { return [ccx, chipY, padCx, py + ph]; }
        if (slotIdx == 2) { return [ccx, chipY + chipH, padCx, py]; }
        if (slotIdx == 3) { return [chipX, ccx, px + pw, py + ph / 2]; }
        if (slotIdx == 1) { return [chipX + chipW, ccx, px, py + ph / 2]; }
        if (slotIdx == 4) { return [chipX + chipW - cham / 2, chipY + cham / 2, px + pw / 2, py + ph]; }
        return [chipX + cham / 2, chipY + chipH - cham / 2, px + pw / 2, py];
    }

    private function drawTraces(dc as Dc, s as Float, chipX as Number, chipY as Number, chipW as Number, chipH as Number, cham as Number, nowMs as Number) as Void {
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var e = traceEnds(i, s, chipX, chipY, chipW, chipH, cham);
            dc.setColor(_traceCol, CLEAR);
            dc.drawLine(e[0], e[1], e[2], e[3]);
            // via at pad end
            dc.setPenWidth(1);
            dc.setColor(_secDim65, CLEAR);
            dc.drawCircle(e[2], e[3], (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            // travelling current pulse after a value change (600 ms)
            if (_pulseMotion && !_editMode && _pulseMs[i] >= 0) {
                var el = nowMs - _pulseMs[i];
                if (el >= 0 && el < 600) {
                    var f = el.toFloat() / 600.0;
                    var ease = 1.0 - (1.0 - f) * (1.0 - f);
                    var pxp = (e[0].toFloat() + (e[2] - e[0]).toFloat() * ease).toNumber();
                    var pyp = (e[1].toFloat() + (e[3] - e[1]).toFloat() * ease).toNumber();
                    dc.setColor(_effAcc, CLEAR);
                    dc.fillCircle(pxp, pyp, (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
                }
            }
        }
    }

    private function drawLoop(dc as Dc, s as Float, ct as System.ClockTime, smoothSec as Float) as Void {
        var loop = (_style == Cfg.STYLE_BOARD || _style == Cfg.STYLE_SIGNAL) ? _loopSmall : _loopBig;
        var n = loop.size() / 2;
        if (n < 4) { return; }
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _secDim40 : _traceCol, CLEAR);
        for (var i = 0; i < n; i++) {
            var j = (i + 1) % n;
            dc.drawLine((loop[i * 2] * s).toNumber(), (loop[i * 2 + 1] * s).toNumber(),
                        (loop[j * 2] * s).toNumber(), (loop[j * 2 + 1] * s).toNumber());
        }
        // 12 test points (hours)
        var curH = ct.hour % 12;
        for (var h = 0; h < 12; h++) {
            var idx = (h * n / 12).toNumber();
            var txp = (loop[idx * 2] * s).toNumber();
            var typ = (loop[idx * 2 + 1] * s).toNumber();
            if (h == curH) {
                dc.setColor(_effAcc, CLEAR);
                dc.fillCircle(txp, typ, (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
            } else {
                dc.setColor(_secDim65, CLEAR);
                dc.fillCircle(txp, typ, 2);
            }
        }
        // current dot (seconds) + short trail; frozen at 12 in edit mode
        if (_showSeconds && !_editMode) {
            var fi = ((smoothSec / 60.0) * n.toFloat()).toNumber() % n;
            var txp2 = (loop[fi * 2] * s).toNumber();
            var typ2 = (loop[fi * 2 + 1] * s).toNumber();
            var pi2 = (fi + n - 2) % n;
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_effSec, CLEAR);
            dc.drawLine((loop[pi2 * 2] * s).toNumber(), (loop[pi2 * 2 + 1] * s).toNumber(), txp2, typ2);
            dc.setColor(_effAcc, CLEAR);
            dc.fillCircle(txp2, typ2, (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        }
    }

    private function drawTraceHand(dc as Dc, cx as Number, cy as Number, ang as Float, len as Float, hw as Float, col as Number) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var pxv = -sa;
        var pyv = ca;
        var p0 = _handPts[0]; p0[0] = cx.toFloat() + pxv * hw; p0[1] = cy.toFloat() + pyv * hw;
        var p1 = _handPts[1]; p1[0] = cx.toFloat() + ca * len + pxv * hw * 0.28; p1[1] = cy.toFloat() + sa * len + pyv * hw * 0.28;
        var p2 = _handPts[2]; p2[0] = cx.toFloat() + ca * len - pxv * hw * 0.28; p2[1] = cy.toFloat() + sa * len - pyv * hw * 0.28;
        var p3 = _handPts[3]; p3[0] = cx.toFloat() - pxv * hw; p3[1] = cy.toFloat() - pyv * hw;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_handPts as Array<Point2D>);
    }

    private function drawChipContent(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        if (_style == Cfg.STYLE_BOARD || _style == Cfg.STYLE_SIGNAL) {
            var secFrac = 0.0;
            var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
            var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
            drawTraceHand(dc, cx, cy, hrFrac * TWO_PI - HALF_PI, 58.0 * s, 5.0 * s, _effData);
            drawTraceHand(dc, cx, cy, minFrac * TWO_PI - HALF_PI, 82.0 * s, 3.6 * s, _effAcc);
            dc.setColor(_effData, CLEAR);
            dc.fillCircle(cx, cy, (5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
            if (_showDate) {
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(cx, (168 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
            }
            if (_style == Cfg.STYLE_BOARD) {
                dc.setColor(_effData, CLEAR);
                dc.drawText(cx, (286 * s).toNumber(), pick(_insetTimeFont, Graphics.FONT_SMALL), _timeStr, JUST);
            }
        } else {
            var hf = pick(_heroTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
            var timeWs = timeTextWidths(dc, hf, 0);
            var hhW = timeWs[0];
            var mmW = timeWs[1];
            var colonGap = (18 * s).toNumber();
            var totalW = hhW + colonGap + mmW;
            var startX = cx - totalW / 2;
            dc.setColor(_effData, CLEAR);
            dc.drawText(startX + hhW / 2, (200 * s).toNumber(), hf, _hhStr, JUST);
            dc.setColor(_effAcc, CLEAR);
            dc.drawText(startX + hhW + colonGap + mmW / 2, (200 * s).toNumber(), hf, _mmStr, JUST);
            if (_showDate) {
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(cx, (262 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
            }
        }
    }

    private function drawAllPads(dc as Dc, s as Float) as Void {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            if (_editingComplication && _selectedSlotId == (i + 1)) {
                continue;
            }
            drawPad(dc, i, s);
        }
    }

    private function drawPad(dc as Dc, idx as Number, s as Float) as Void {
        var r = _slotRects[idx];
        var x = r[0];
        var y = r[1];
        var w = r[2];
        var h = r[3];
        var rad = r[4];
        var val = _slotVals[idx];
        var lbl = _slotLbls[idx];
        var isLow = _slotLowBatt[idx];

        if (_pureBlack) {
            dc.setColor(BLACK, CLEAR);
            dc.fillRoundedRectangle(x, y, w, h, rad);
            dc.setPenWidth(1);
            dc.setColor(isLow ? Cfg.LOW_BATT_RED : _blackTileBorder, CLEAR);
            dc.drawRoundedRectangle(x, y, w, h, rad);
        } else if (_style == Cfg.STYLE_BARE) {
            dc.setPenWidth(1);
            dc.setColor(_secDim40, CLEAR);
            dc.drawRoundedRectangle(x, y, w, h, rad);
        } else {
            dc.setColor(_boardCol, CLEAR);
            dc.fillRoundedRectangle(x, y, w, h, rad);
            dc.setPenWidth(1);
            dc.setColor(isLow ? Cfg.LOW_BATT_RED : _accDim48, CLEAR);
            dc.drawRoundedRectangle(x, y, w, h, rad);
        }

        // solder eyes
        dc.setPenWidth(1);
        dc.setColor(_traceCol, CLEAR);
        dc.drawCircle(x + (10 * s).toNumber(), y + (10 * s).toNumber(), (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        dc.drawCircle(x + w - (10 * s).toNumber(), y + (10 * s).toNumber(), (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());

        var fonts = chooseTileFonts(val, w, 0);
        var vf = fonts[0];
        if (!tileUseCompact(val, w, 0) && textWidthCached(dc, idx, 0, val, vf) > (w - (14 * s).toNumber())) {
            vf = pick(_tileValCompactFont, Graphics.FONT_XTINY);
        }
        var mcx = x + w / 2;
        dc.setColor(isLow ? Cfg.LOW_BATT_RED : _effData, CLEAR);
        dc.drawText(mcx, y + (h * 42) / 100, vf, val, JUST);
        dc.setColor(_lblCol, CLEAR);
        dc.drawText(mcx, y + (h * 64) / 100, fonts[1], lbl, JUST);

        if (_slotFracs[idx] >= 0.0) {
            var pad = (w * 14) / 100;
            var barW = w - pad * 2;
            var barY = y + h - (7 * s).toNumber();
            if (barW > 8) {
                dc.setColor(isLow ? _lowDim25 : _accDim28, CLEAR);
                dc.fillRoundedRectangle(x + pad, barY, barW, 2, 1);
                var fillW = (barW.toFloat() * Cfg.clamp01(_dispFracs[idx])).toNumber();
                if (fillW > 2) {
                    dc.setColor(isLow ? Cfg.LOW_BATT_RED : _effSec, CLEAR);
                    dc.fillRoundedRectangle(x + pad, barY, fillW, 2, 1);
                }
            }
        }
    }

    private function drawMicroIcon(dc as Dc, kind as Number, cx as Number, cy as Number, s as Float, col as Number) as Void {
        var k = s * 1.25;
        var r = (4.0 * k);
        dc.setColor(col, CLEAR);
        dc.setPenWidth(1);

        if (kind == Cfg.ICON_BATT) {
            var bw = (9 * k).toNumber();
            var bh = (5 * k).toNumber();
            if (bw < 8) { bw = 8; }
            if (bh < 5) { bh = 5; }
            dc.drawRoundedRectangle(cx - bw / 2, cy - bh / 2, bw, bh, 1);
            dc.fillRectangle(cx + bw / 2, cy - 1, 2, 3);
            var fillW = ((bw - 3) * 65) / 100;
            if (fillW < 3) { fillW = 3; }
            dc.fillRectangle(cx - bw / 2 + 2, cy - bh / 2 + 1, fillW, bh - 2);
        } else if (kind == Cfg.ICON_STEPS) {
            var dr = (2.0 * k).toNumber();
            if (dr < 2) { dr = 2; }
            dc.fillCircle(cx - (2 * k).toNumber(), cy - (1 * k).toNumber(), dr);
            dc.fillCircle(cx + (2 * k).toNumber(), cy + (2 * k).toNumber(), dr);
            dc.drawLine(cx - (3 * k).toNumber(), cy - (4 * k).toNumber(), cx - (1 * k).toNumber(), cy - (4 * k).toNumber());
            dc.drawLine(cx + (1 * k).toNumber(), cy - (1 * k).toNumber(), cx + (3 * k).toNumber(), cy - (1 * k).toNumber());
        } else if (kind == Cfg.ICON_HR) {
            var hr = (2.3 * k).toNumber();
            if (hr < 2) { hr = 2; }
            dc.fillCircle(cx - hr + 1, cy - 1, hr);
            dc.fillCircle(cx + hr - 1, cy - 1, hr);
            var t0 = _triPts[0]; t0[0] = (cx - 2 * hr + 1).toFloat(); t0[1] = cy.toFloat();
            var t1 = _triPts[1]; t1[0] = (cx + 2 * hr - 1).toFloat(); t1[1] = cy.toFloat();
            var t2 = _triPts[2]; t2[0] = cx.toFloat(); t2[1] = (cy + (4.5 * k)).toFloat();
            dc.fillPolygon(_triPts as Array<Point2D>);
        } else if (kind == Cfg.ICON_TEMP) {
            var br = (2.3 * k).toNumber();
            if (br < 2) { br = 2; }
            dc.fillCircle(cx, cy + (2 * k).toNumber(), br);
            dc.setPenWidth((2 * s).toNumber() < 2 ? 2 : (2 * s).toNumber());
            dc.drawLine(cx, cy - (4 * k).toNumber(), cx, cy + (2 * k).toNumber());
        } else if (kind == Cfg.ICON_BODY) {
            // Crisp energy bolt
            dc.setPenWidth((2 * s).toNumber() < 2 ? 2 : (2 * s).toNumber());
            dc.drawLine(cx + (1 * k).toNumber(), cy - (4 * k).toNumber(), cx - (2 * k).toNumber(), cy);
            dc.drawLine(cx - (2 * k).toNumber(), cy, cx + (2 * k).toNumber(), cy);
            dc.drawLine(cx + (2 * k).toNumber(), cy, cx - (1 * k).toNumber(), cy + (4 * k).toNumber());
        } else if (kind == Cfg.ICON_CAL) {
            // Sculpted flame diamond with luminous center
            drawDiamond(dc, cx, cy, r, col);
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(cx, cy + 1, 1);
        } else if (kind == Cfg.ICON_WEATHER) {
            var sr = (2.2 * k).toNumber();
            if (sr < 2) { sr = 2; }
            dc.fillCircle(cx, cy, sr);
            var d = (4.5 * k).toNumber();
            dc.drawLine(cx - d, cy, cx - sr - 1, cy);
            dc.drawLine(cx + sr + 1, cy, cx + d, cy);
            dc.drawLine(cx, cy - d, cx, cy - sr - 1);
            dc.drawLine(cx, cy + sr + 1, cx, cy + d);
        } else if (kind == Cfg.ICON_TIME) {
            dc.drawLine(cx - (4 * k).toNumber(), cy + (2 * k).toNumber(), cx + (4 * k).toNumber(), cy + (2 * k).toNumber());
            dc.drawArc(cx, cy + (2 * k).toNumber(), (3 * k).toNumber(), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        } else if (kind == Cfg.ICON_MSG) {
            var mw = (8 * k).toNumber();
            var mh = (6 * k).toNumber();
            dc.drawRoundedRectangle(cx - mw / 2, cy - mh / 2, mw, mh, 1);
            dc.drawLine(cx - mw / 2 + 1, cy - mh / 2 + 1, cx, cy);
            dc.drawLine(cx, cy, cx + mw / 2 - 1, cy - mh / 2 + 1);
        } else if (kind == Cfg.ICON_TREND) {
            dc.setPenWidth((2 * s).toNumber() < 2 ? 2 : (2 * s).toNumber());
            dc.drawLine(cx - (3 * k).toNumber(), cy + (3 * k).toNumber(), cx - (3 * k).toNumber(), cy + (1 * k).toNumber());
            dc.drawLine(cx, cy + (3 * k).toNumber(), cx, cy - (1 * k).toNumber());
            dc.drawLine(cx + (3 * k).toNumber(), cy + (3 * k).toNumber(), cx + (3 * k).toNumber(), cy - (3 * k).toNumber());
        }
    }

    private function drawDiamond(dc as Dc, cx as Number, cy as Number, r as Float, col as Number) as Void {
        var d0 = _diamondPts[0]; d0[0] = cx.toFloat(); d0[1] = cy.toFloat() - r;
        var d1 = _diamondPts[1]; d1[0] = cx.toFloat() + r; d1[1] = cy.toFloat();
        var d2 = _diamondPts[2]; d2[0] = cx.toFloat(); d2[1] = cy.toFloat() + r;
        var d3 = _diamondPts[3]; d3[0] = cx.toFloat() - r; d3[1] = cy.toFloat();
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_diamondPts as Array<Point2D>);
    }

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

        if (_style == Cfg.STYLE_BOARD || _style == Cfg.STYLE_SIGNAL) {
            var chip = TraceLayout.chipRect(_style);
            var chipW = (chip[2] * s).toNumber();
            var chipH = (chip[3] * s).toNumber();
            var cham = (chip[4] * s).toNumber();
            fillChipPts(ax - chipW / 2, ay - chipH / 2, chipW, chipH, cham);
            dc.setPenWidth(1);
            dc.setColor(_secDim40, CLEAR);
            strokeChip(dc);
            var minFrac = ct.min.toFloat() / 60.0;
            var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
            drawTraceHand(dc, ax, ay, hrFrac * TWO_PI - HALF_PI, 58.0 * s, 5.0 * s, _dataDim55);
            drawTraceHand(dc, ax, ay, minFrac * TWO_PI - HALF_PI, 82.0 * s, 3.6 * s, _accDim48);
        } else {
            dc.setColor(_dataDim55, CLEAR);
            dc.drawText(ax, ay - (6 * s).toNumber(), pick(_aodTimeFont, Graphics.FONT_NUMBER_THAI_HOT), _timeStr, JUST);
        }

        if (_aodContent == 0) {
            var batt = System.getSystemStats().battery.toNumber();
            var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
            dc.setColor(_mutedDim65, CLEAR);
            dc.drawText(ax, ay + (118 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
        }
    }
}
