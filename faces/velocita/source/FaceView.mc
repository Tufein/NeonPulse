import Toybox.Application;
import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Velocita: flagship motorsport & aviation cockpit instrument cluster watch face for
// Garmin fenix 8 AMOLED (454x454).
// Features 5 on-watch styles (Apex Tachometer, Pitwall Telemetry, Avionics HUD,
// Chrono GT, and Full AMOLED Black Pitwall #000000), 6 configurable cockpit telemetry
// pods (WatchFaceConfig API 5.1.0), 16 motorsport accent palettes + 10 data colors,
// live F1 shift-light LEDs, HR-zone telemetry bar, woven carbon-fiber dial texture,
// smooth ~15 fps High-Power motion, Hold-to-Launch navigation, and burn-in-safe AOD.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67;      // ~15 fps (above Garmin's 50 ms minimum)
    private const BREATH_PERIOD_MS = 2800;
    private const SHEEN_PERIOD_MS = 5200;
    private const ROLL_PERIOD_MS = 6400;
    private const BAR_ANIM_MS = 600;
    private const SEC_PULSE_MS = 520;
    private const TWO_PI = 6.283185307179586;
    private const HALF_PI = 1.5707963267948966;
    private const DEG_TO_RAD = 0.017453292519943295;
    private const INV_SQRT2 = 0.7071067811865476;

    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;
    private const WHITE = 0xFFFFFF;
    private const BLACK = 0x000000;

    // Classic GT tachymeter bezel calibration marks: [label, secondsPosition]
    private const TACHY_LABELS = ["60", "400", "300", "240", "200", "150", "120", "100", "80", "70"];
    private const TACHY_SECS = [0.0, 9.0, 12.0, 15.0, 18.0, 24.0, 30.0, 36.0, 45.0, 51.4];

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

    // Native WatchFaceConfig state
    private var _style as Number = Cfg.DEFAULT_STYLE;
    private var _acc as Number = Cfg.DEFAULT_ACCENT;
    private var _dataCol as Number = Cfg.DEFAULT_DATA;
    private var _slotCompIds as Array<Complications.Id?>;

    // Effective resolved palette
    private var _effAcc as Number = Cfg.DEFAULT_ACCENT;
    private var _effSec as Number = 0xFF9F1C;
    private var _effData as Number = Cfg.DEFAULT_DATA;
    private var _pureBlack as Boolean = false;

    // Pre-computed palette cache (zero per-frame color allocation)
    private var _accBright as Number = 0;
    private var _accDim55 as Number = 0;
    private var _accDim30 as Number = 0;
    private var _secDim65 as Number = 0;
    private var _secDim40 as Number = 0;
    private var _secDim22 as Number = 0;
    private var _dataDim55 as Number = 0;
    private var _dataDim34 as Number = 0;
    private var _lblCol as Number = 0;
    private var _mutedDim68 as Number = 0;
    private var _mutedDim44 as Number = 0;
    private var _mutedDim24 as Number = 0;
    private var _lowDim25 as Number = 0;

    // Carbon cockpit surface cache (never painted when _pureBlack is true)
    private var _bgRing1 as Number = 0;
    private var _bgRing2 as Number = 0;
    private var _bgRing3 as Number = 0;
    private var _bgRing4 as Number = 0;
    private var _carbonTwillA as Number = 0;
    private var _carbonTwillB as Number = 0;
    private var _carbonSpec as Number = 0;
    private var _dialPlate as Number = 0;
    private var _dialPlateInner as Number = 0;
    private var _podFillBot as Number = 0;
    private var _podFillTop as Number = 0;
    private var _podBorderOuter as Number = 0;
    private var _podBorderInner as Number = 0;
    private var _podSpec as Number = 0;
    private var _bezelRingFill as Number = 0;
    private var _bezelRimBright as Number = 0;
    private var _blackPodBorder as Number = 0;
    private var _blackPodSpec as Number = 0;
    private var _ledOffFill as Number = 0;

    // Companion settings cache (exact keys from tools/face_specs/velocita.json)
    private var _colorTheme as Number = Cfg.THEME_ON_WATCH;
    private var _carbonDetail as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _shiftLights as Boolean = true;
    private var _podFrames as Boolean = true;
    private var _calGoal as Number = 2400;
    private var _hrMax as Number = 190;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Screen geometry & pre-allocated cockpit pod buffers
    private var _screenW as Number = 454;
    private var _slotRects as Array<Array<Number>>;
    private var _slotVals as Array<String>;
    private var _slotLbls as Array<String>;
    private var _slotFracs as Array<Float>;
    private var _slotLowBatt as Array<Boolean>;
    private var _slotIcons as Array<Number>;
    private var _liveHrFrac as Float = 0.36;

    // Smooth cubic-eased segmented telemetry bar state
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

    // Vector fonts
    private var _fontW as Number = -1;
    private var _heroTimeFont as VectorFont? = null;
    private var _hudTimeFont as VectorFont? = null;
    private var _insetTimeFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _podValFont as VectorFont? = null;
    private var _podValCompactFont as VectorFont? = null;
    private var _podLblFont as VectorFont? = null;
    private var _microFont as VectorFont? = null;
    private var _aodTimeFont as VectorFont? = null;

    // Reusable polygon buffers (zero per-frame heap allocations)
    // Cached text widths (RC-7): slot widths per refresh/config, time/date per minute
    private var _txtWCache as Array<String>;
    private var _txtWCacheFontW as Array<Number>;
    private var _txtWCacheVals as Array<Number>;
    private var _timeWHH as Array<Number>;
    private var _timeWMM as Array<Number>;
    private var _timeWKeys as Array<Number>;
    private var _dateWCache as Number = -1;
    private var _dateWKey as Number = -1;

    // Precomputed 60-tick trig table
    private var _tickCos as Array<Float>;
    private var _tickSin as Array<Float>;

    // Cached carbon-weave chord/glint geometry, keyed by (cx, maxWeaveR)
    private var _weaveA as Array<Number>;
    private var _weaveB as Array<Number>;
    private var _weaveGlints as Array<Number>;
    private var _weaveKey as Number = -1;

    private var _chamferPts as Array<Array<Numeric>>;
    private var _facetA as Array<Array<Numeric>>;
    private var _facetB as Array<Array<Numeric>>;
    private var _quadPts as Array<Array<Numeric>>;
    private var _triPts as Array<Array<Numeric>>;
    private var _diamondPts as Array<Array<Numeric>>;
    private var _highlightDrawable as TileHighlightDrawable;

    function initialize(editMode as Boolean, configId as WatchFaceConfig.Id?) {
        WatchFace.initialize();
        _editMode = editMode;
        _configId = configId;
        _animAnchorMs = System.getTimer();
        _secAnchorMs = _animAnchorMs;

        _slotCompIds = [null, null, null, null, null, null];
        _slotRects = [
            [0, 0, 94, 62, 9, 0],
            [0, 0, 94, 62, 9, 0],
            [0, 0, 94, 62, 9, 0],
            [0, 0, 94, 62, 9, 0],
            [0, 0, 94, 62, 9, 0],
            [0, 0, 94, 62, 9, 0]
        ];
        _slotVals = ["--", "--", "--", "--", "--", "--"];
        _slotLbls = ["BAT", "HR", "STEPS", "KCAL", "BODY", "TEMP"];
        _slotFracs = [-1.0, -1.0, -1.0, -1.0, -1.0, -1.0];
        _slotLowBatt = [false, false, false, false, false, false];
        _slotIcons = [Cfg.ICON_BATT, Cfg.ICON_HR, Cfg.ICON_STEPS, Cfg.ICON_CAL, Cfg.ICON_BODY, Cfg.ICON_TEMP];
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
        _tickCos = [] as Array<Float>;
        _tickSin = [] as Array<Float>;
        for (var ti = 0; ti < 60; ti++) {
            var ta = (ti.toFloat() / 60.0) * TWO_PI - HALF_PI;
            _tickCos.add(Math.cos(ta).toFloat());
            _tickSin.add(Math.sin(ta).toFloat());
        }
        _weaveA = [] as Array<Number>;
        _weaveB = [] as Array<Number>;
        _weaveGlints = [] as Array<Number>;

        _chamferPts = [
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0],
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]
        ];
        _facetA = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _facetB = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _quadPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _triPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _diamondPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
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

        _accBright = Cfg.lerp(_effAcc, WHITE, 0.42);
        _accDim55 = Cfg.dim(_effAcc, 0.55);
        _accDim30 = Cfg.dim(_effAcc, 0.34);

        _secDim65 = Cfg.dim(_effSec, 0.72);
        _secDim40 = Cfg.dim(_effSec, 0.48);
        _secDim22 = Cfg.dim(_effSec, 0.26);

        _dataDim55 = Cfg.dim(_effData, 0.55);
        _dataDim34 = Cfg.dim(_effData, 0.34);

        _lblCol = _pureBlack
            ? Cfg.lerp(Cfg.lerp(Cfg.MUTED_LABEL, WHITE, 0.16), _effSec, 0.14)
            : Cfg.lerp(Cfg.MUTED_LABEL, _effSec, 0.18);
        _mutedDim68 = Cfg.dim(_lblCol, 0.80);
        _mutedDim44 = Cfg.dim(_lblCol, 0.56);
        _mutedDim24 = Cfg.dim(_lblCol, 0.32);
        _lowDim25 = Cfg.dim(Cfg.LOW_BATT_RED, 0.25);

        // Dark motorsport woven carbon & anodized gunmetal surfaces (skipped in pure black mode)
        _bgRing1 = 0x05070B;
        _bgRing2 = 0x080B11;
        _bgRing3 = 0x0B0F17;
        _bgRing4 = 0x0E131D;
        _carbonTwillA = 0x121823;
        _carbonTwillB = 0x0C1018;
        _carbonSpec = Cfg.lerp(0x161D29, _effAcc, 0.04);

        _dialPlate = Cfg.lerp(0x0B0F16, _effAcc, 0.04);
        _dialPlateInner = Cfg.lerp(0x101621, _effSec, 0.05);

        _podFillBot = Cfg.lerp(Cfg.POD_BG, _effSec, 0.04);
        _podFillTop = Cfg.lerp(Cfg.POD_BG_TOP, _effAcc, 0.06);
        _podBorderOuter = Cfg.lerp(0x364458, _effAcc, 0.40);
        _podBorderInner = 0x06080D;
        _podSpec = Cfg.lerp(_effSec, WHITE, 0.46);

        _bezelRingFill = 0x10151F;
        _bezelRimBright = Cfg.lerp(0x3E4F66, _effSec, 0.30);

        _blackPodBorder = Cfg.lerp(Cfg.dim(_effAcc, 0.78), _effSec, 0.26);
        _blackPodSpec = Cfg.lerp(_effAcc, WHITE, 0.52);
        _ledOffFill = 0x171D28;
    }

    public function refreshAppSettings() as Void {
        // RC-9: in edit mode never re-read Properties once loaded.
        if (_editMode && _appSettingsLoaded) { return; }
        var nColorTheme = Cfg.num("ColorTheme", Cfg.THEME_ON_WATCH);
        var nCarbonDetail = Cfg.num("CarbonDetail", 0);
        var nTimeFormat = Cfg.num("TimeFormat", 0);
        var nShowSeconds = Cfg.flag("ShowSeconds", true);
        var nShowDate = Cfg.flag("ShowDate", true);
        var nDateFormat = Cfg.num("DateFormat", 0);
        var nShiftLights = Cfg.flag("ShiftLights", true);
        var nPodFrames = Cfg.flag("PodFrames", true);
        var nCalGoal = Cfg.num("CalGoal", 2400);
        var nHrMax = Cfg.num("HrMax", 190);
        var nAodContent = Cfg.num("AodContent", 0);
        var nBurnInShift = Cfg.flag("BurnInShift", true);
        var changed = !_appSettingsLoaded || nColorTheme != _colorTheme || nCarbonDetail != _carbonDetail || nTimeFormat != _timeFormat || nShowSeconds != _showSeconds || nShowDate != _showDate || nDateFormat != _dateFormat || nShiftLights != _shiftLights || nPodFrames != _podFrames || nCalGoal != _calGoal || nHrMax != _hrMax || nAodContent != _aodContent || nBurnInShift != _burnInShift;
        _colorTheme = nColorTheme;
        _carbonDetail = nCarbonDetail;
        _timeFormat = nTimeFormat;
        _showSeconds = nShowSeconds;
        _showDate = nShowDate;
        _dateFormat = nDateFormat;
        _shiftLights = nShiftLights;
        _podFrames = nPodFrames;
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
                TileLayout.fillScaled(_style, _screenW, _slotRects);
                refreshAllComplications(false);
            }
        } else {
            TileLayout.fillScaled(_style, _screenW, _slotRects);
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
            TileLayout.fillScaled(_style, _screenW, _slotRects);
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

    private function tileUseCompact(val as String, w as Number, variant as Number) as Boolean {
        var isNarrow = (w <= (96 * _screenW / 454));
        return ((val.length() >= 5 && isNarrow) || val.length() >= 6 || (w <= (82 * _screenW / 454) && val.length() >= 4));
    }

    private function chooseTileFonts(val as String, w as Number, variant as Number) as Array<FontType> {
        var useCompact = tileUseCompact(val, w, variant);
        var vf = useCompact
            ? pick(_podValCompactFont, Graphics.FONT_XTINY)
            : pick(_podValFont, Graphics.FONT_SMALL);
        var lf = pick(_podLblFont, Graphics.FONT_XTINY);
        return [vf, lf];
    }

    private function rectKeyOf(rect as Array<Number>) as String {
        return rect[0].toString() + "," + rect[1].toString() + "," + rect[2].toString() + ","
            + rect[3].toString() + "," + rect[4].toString() + "," + rect[5].toString();
    }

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

    public function hitTestSlot(x as Number, y as Number) as Number? {
        return TileLayout.hitTest(_slotRects, x, y);
    }

    public function getComplicationIdAt(x as Number, y as Number) as Complications.Id? {
        var slotId = TileLayout.hitTest(_slotRects, x, y);
        if (slotId == null || slotId < 1 || slotId > Cfg.SLOT_COUNT) {
            return null;
        }
        return _slotCompIds[slotId - 1];
    }

    public function getStyle() as Number { return _style; }
    public function getAccentColor() as Number { return _effAcc; }
    public function getSecondaryColor() as Number { return _effSec; }
    public function getDataColor() as Number { return _effData; }
    public function isPureBlackMode() as Boolean { return _pureBlack; }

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
        _slotVals[slotIdx] = res[0] as String;
        _slotLbls[slotIdx] = res[1] as String;
        var newFrac = res[2] as Float;
        var prevFrac = _slotFracs[slotIdx];
        _slotFracs[slotIdx] = newFrac;
        _slotLowBatt[slotIdx] = res[3] as Boolean;
        _slotIcons[slotIdx] = res[4] as Number;

        if (cid != null && cid.getType() == Complications.COMPLICATION_TYPE_HEART_RATE && newFrac >= 0.0) {
            _liveHrFrac = newFrac;
        }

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
        var timeWs = timeTextWidths(dc, hf, 0);
        var hhW = timeWs[0];
        var mmW = timeWs[1];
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
        _heroTimeFont = vfont(true, 94.0, w);
        _hudTimeFont = vfont(true, 88.0, w);
        _insetTimeFont = vfont(true, 30.0, w);
        _secFont = vfont(true, 22.5, w);
        _dateFont = vfont(true, 18.5, w);
        _podValFont = vfont(true, 26.0, w);
        _podValCompactFont = vfont(true, 22.0, w);
        _podLblFont = vfont(true, 16.0, w);
        _microFont = vfont(true, 15.0, w);
        _aodTimeFont = vfont(true, 84.0, w);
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
        if (timeKey != _lastDateKey) {
            _lastDateKey = timeKey;
            if (_showDate) {
                _dateText = ComplicationStore.dateLabel(_dateFormat);
            }
        }
    }

    private function normDeg(d as Number) as Number {
        var r = d % 360;
        return (r < 0) ? (r + 360) : r;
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
        var sheen = _editMode ? 0.35 : ((animMs % SHEEN_PERIOD_MS).toFloat() / SHEEN_PERIOD_MS.toFloat());
        var rollRad = _editMode ? 0.0 : (0.075 * Math.sin(((animMs % ROLL_PERIOD_MS).toFloat() / ROLL_PERIOD_MS.toFloat()) * TWO_PI)).toFloat();

        // Always clear to pure OLED black (#000000)
        dc.setColor(WHITE, BLACK);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        var baseStyle = Cfg.baseLayoutStyle(_style);
        if (baseStyle == Cfg.STYLE_PITWALL) {
            drawStylePitwall(dc, cx, cy, s, smoothSec, breath, secPulse, sheen);
        } else if (baseStyle == Cfg.STYLE_AVIONICS) {
            drawStyleAvionics(dc, cx, cy, s, smoothSec, breath, secPulse, rollRad, sheen);
        } else if (baseStyle == Cfg.STYLE_CHRONO_GT) {
            drawStyleChronoGT(dc, cx, cy, s, ct, smoothSec, breath, sheen);
        } else {
            drawStyleApex(dc, cx, cy, s, ct, smoothSec, breath, secPulse, sheen);
        }
    }

    // ==================== WOVEN CARBON-FIBER BACKDROP (skipped completely in Pure Black) ====================
    private function buildWeaveCache(cx as Number, cy as Number, s as Float, maxWeaveR as Float) as Void {
        var key = cx * 1000 + maxWeaveR.toNumber();
        if (key == _weaveKey) { return; }
        _weaveKey = key;
        _weaveA = [] as Array<Number>;
        _weaveB = [] as Array<Number>;
        _weaveGlints = [] as Array<Number>;
        var rMax = maxWeaveR * s;
        var r2 = rMax * rMax;
        var step = 14.0 * s;
        if (step < 10.0) { step = 10.0; }
        var u = -rMax + step;
        while (u < rMax) {
            var rem = r2 - u * u;
            if (rem > 16.0) {
                var hl = Math.sqrt(rem).toFloat();
                _weaveA.add((cx.toFloat() + (u - hl) * INV_SQRT2).toNumber());
                _weaveA.add((cy.toFloat() + (-u - hl) * INV_SQRT2).toNumber());
                _weaveA.add((cx.toFloat() + (u + hl) * INV_SQRT2).toNumber());
                _weaveA.add((cy.toFloat() + (-u + hl) * INV_SQRT2).toNumber());
            }
            u += step;
        }
        u = -rMax + step;
        while (u < rMax) {
            var rem2 = r2 - u * u;
            if (rem2 > 16.0) {
                var hl2 = Math.sqrt(rem2).toFloat();
                _weaveB.add((cx.toFloat() + (u - hl2) * INV_SQRT2).toNumber());
                _weaveB.add((cy.toFloat() + (u + hl2) * INV_SQRT2).toNumber());
                _weaveB.add((cx.toFloat() + (u + hl2) * INV_SQRT2).toNumber());
                _weaveB.add((cy.toFloat() + (u - hl2) * INV_SQRT2).toNumber());
            }
            u += step;
        }
        var pitch = (28 * s).toNumber();
        if (pitch < 20) { pitch = 20; }
        var lim = (rMax - 12.0 * s).toNumber();
        var lim2 = lim * lim;
        var rowIdx = 0;
        for (var dy = -lim; dy <= lim; dy += pitch) {
            var xOff = ((rowIdx % 2) == 0) ? 0 : (pitch / 2);
            for (var dx = -lim + xOff; dx <= lim; dx += pitch) {
                if (dx * dx + dy * dy <= lim2) {
                    _weaveGlints.add(cx + dx);
                    _weaveGlints.add(cy + dy);
                }
            }
            rowIdx++;
        }
    }

    private function drawCarbonBackdrop(dc as Dc, cx as Number, cy as Number, s as Float, maxWeaveR as Float) as Void {
        if (_pureBlack) {
            return;
        }
        dc.setColor(_bgRing1, CLEAR);
        dc.fillCircle(cx, cy, (224 * s).toNumber());
        dc.setColor(_bgRing2, CLEAR);
        dc.fillCircle(cx, cy, (198 * s).toNumber());
        dc.setColor(_bgRing3, CLEAR);
        dc.fillCircle(cx, cy, (166 * s).toNumber());
        dc.setColor(_bgRing4, CLEAR);
        dc.fillCircle(cx, cy, (130 * s).toNumber());

        if (_carbonDetail == 0) {
            buildWeaveCache(cx, cy, s, maxWeaveR);
            dc.setPenWidth(1);
            dc.setColor(_carbonTwillA, CLEAR);
            for (var a = 0; a + 3 < _weaveA.size(); a += 4) {
                dc.drawLine(_weaveA[a], _weaveA[a + 1], _weaveA[a + 2], _weaveA[a + 3]);
            }
            dc.setColor(_carbonTwillB, CLEAR);
            for (var b = 0; b + 3 < _weaveB.size(); b += 4) {
                dc.drawLine(_weaveB[b], _weaveB[b + 1], _weaveB[b + 2], _weaveB[b + 3]);
            }
            dc.setColor(_carbonSpec, CLEAR);
            var gw = (3 * s).toNumber();
            if (gw < 2) { gw = 2; }
            for (var g = 0; g + 1 < _weaveGlints.size(); g += 2) {
                dc.fillRectangle(_weaveGlints[g], _weaveGlints[g + 1], gw, 1);
            }
        }
    }

    // ==================== STYLE 1: APEX TACHOMETER (Default Flagship) ====================
    private function drawStyleApex(dc as Dc, cx as Number, cy as Number, s as Float,
                                   ct as System.ClockTime, smoothSec as Float,
                                   breath as Float, secPulse as Float, sheen as Float) as Void {
        drawCarbonBackdrop(dc, cx, cy, s, 204.0);

        // 270 deg outer RPM Tachometer rim: 7:30 (225 deg) clockwise through 12:00 (90 deg) to 4:30 (315 deg)
        var rOut = 223.0 * s;
        var rTrack = 214.0 * s;
        var rIn = 206.0 * s;

        // Track background arc
        dc.setPenWidth((6 * s).toNumber() < 3 ? 3 : (6 * s).toNumber());
        dc.setColor(_pureBlack ? 0x161B24 : 0x131924, CLEAR);
        dc.drawArc(cx, cy, rTrack.toNumber(), Graphics.ARC_CLOCKWISE, 225, 315);

        // Glowing Redline sector (7k..9k RPM -> 25 deg clockwise to 315 deg)
        dc.setPenWidth((7 * s).toNumber() < 4 ? 4 : (7 * s).toNumber());
        dc.setColor(Cfg.dim(_effAcc, 0.34), CLEAR);
        dc.drawArc(cx, cy, rTrack.toNumber(), Graphics.ARC_CLOCKWISE, 25, 315);
        dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        dc.drawArc(cx, cy, (rTrack + 2.0 * s).toNumber(), Graphics.ARC_CLOCKWISE, 25, 315);

        // Live animated RPM / seconds sweep along the 270 deg tachometer track
        var secFrac = Cfg.clamp01(smoothSec / 60.0);
        if (_showSeconds && secFrac > 0.012) {
            var curDeg = normDeg((225.0 - secFrac * 270.0).toNumber());
            dc.setPenWidth((4 * s).toNumber() < 2 ? 2 : (4 * s).toNumber());
            dc.setColor((secFrac >= 0.74) ? _effAcc : _effSec, CLEAR);
            dc.drawArc(cx, cy, rTrack.toNumber(), Graphics.ARC_CLOCKWISE, 225, curDeg);

            // Luminous sweeping tach needle pip
            var headRad = -(225.0 - secFrac * 270.0) * DEG_TO_RAD;
            var hx = (cx + Math.cos(headRad).toFloat() * rTrack).toNumber();
            var hy = (cy + Math.sin(headRad).toFloat() * rTrack).toNumber();
            dc.setColor(_effAcc, CLEAR);
            dc.fillCircle(hx, hy, (4 * s).toNumber() < 3 ? 3 : (4 * s).toNumber());
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(hx, hy, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        }

        // 45 graduated tachometer scale ticks (0..9 major RPM stations)
        for (var i = 0; i <= 45; i++) {
            var u = i.toFloat() / 45.0;
            var gDeg = 225.0 - u * 270.0;
            var rad = -gDeg * DEG_TO_RAD;
            var ca = Math.cos(rad).toFloat();
            var sa = Math.sin(rad).toFloat();
            var isMajor = (i % 5 == 0);
            var isRedline = (u >= 0.74);
            if (isMajor) {
                var col = isRedline ? _effAcc : ((i == 0 || i == 25) ? _effData : _mutedDim68);
                drawRadialBaton(dc, cx, cy, rad, rIn, rOut, isRedline ? 2.2 * s : 1.8 * s, col);
            } else {
                dc.setPenWidth(1);
                dc.setColor(isRedline ? _accDim55 : _mutedDim44, CLEAR);
                dc.drawLine((cx + ca * (rOut - 7.0 * s)).toNumber(), (cy + sa * (rOut - 7.0 * s)).toNumber(),
                            (cx + ca * rOut).toNumber(), (cy + sa * rOut).toNumber());
            }
        }

        // Bottom rim micro badge between 7:30 and 4:30 tach endpoints
        dc.setColor(_mutedDim68, CLEAR);
        dc.drawText(cx, (398 * s).toNumber(), pick(_microFont, Graphics.FONT_XTINY), "RPM x1000", JUST);

        // Animated 10-LED F1 shift-light arc across the upper brow (r = 197, 128 deg -> 52 deg)
        if (_shiftLights) {
            var rpmLevel = Cfg.clamp01(0.18 + 0.70 * secFrac + 0.16 * _liveHrFrac);
            drawShiftLightArc(dc, cx, cy, s, 10, 197.0 * s, 128.0, 52.0, rpmLevel, secPulse, breath);
        }

        // Crisp date readout tucked cleanly between Slot 1 capsule and central dial
        if (_showDate) {
            drawDateEyebrow(dc, cx, (103 * s).toNumber(), s);
        }

        // All 6 chamfered cockpit telemetry pods
        drawAllPods(dc, s);

        // Central Apex Tachometer analog-hybrid chamber (cx, 202*s, r=86*s)
        var dcy = (202 * s).toNumber();
        var rDial = 86.0 * s;

        if (_pureBlack) {
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_blackPodBorder, CLEAR);
            dc.drawCircle(cx, dcy, rDial.toNumber());
            dc.setPenWidth(1);
            dc.setColor(_accDim30, CLEAR);
            dc.drawCircle(cx, dcy, (rDial - 5.0 * s).toNumber());
        } else {
            dc.setColor(0x030508, CLEAR);
            dc.fillCircle(cx, dcy, (rDial + 4.0 * s).toNumber());
            dc.setColor(_dialPlate, CLEAR);
            dc.fillCircle(cx, dcy, rDial.toNumber());
            dc.setColor(_dialPlateInner, CLEAR);
            dc.fillCircle(cx, dcy, (rDial * 0.70).toNumber());

            // Precision recessed inner cockpit rings
            dc.setPenWidth(1);
            dc.setColor(Cfg.lerp(_dialPlate, _effSec, 0.14), CLEAR);
            dc.drawCircle(cx, dcy, (rDial * 0.76).toNumber());
            dc.drawCircle(cx, dcy, (rDial * 0.44).toNumber());

            // Machined metallic bezel rim + live gliding specular glint
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_podBorderOuter, CLEAR);
            dc.drawCircle(cx, dcy, rDial.toNumber());
            dc.setPenWidth(1);
            dc.setColor(_podBorderInner, CLEAR);
            dc.drawCircle(cx, dcy, (rDial - 2.0 * s).toNumber());

            if (!_editMode) {
                var sheenDeg = (132.0 - sheen * 84.0).toNumber();
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_podSpec, CLEAR);
                dc.drawArc(cx, dcy, rDial.toNumber(), Graphics.ARC_CLOCKWISE, sheenDeg + 16, sheenDeg - 16);
            }
        }

        // Inner dial redline sector arc (2 o'clock to 4 o'clock: 30 deg -> 330 deg)
        dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        dc.drawArc(cx, dcy, (rDial - 5.0 * s).toNumber(), Graphics.ARC_CLOCKWISE, 30, 330);

        // 60 inner tachometer/minute ticks + 12 applied luminous motorsport markers
        for (var k = 0; k < 60; k++) {
            var a = (k.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            if (k % 5 == 0) {
                var isCard = (k % 15 == 0);
                var inRed = (k >= 10 && k <= 20);
                if (k == 0) {
                    var c12 = Cfg.lerp(_effAcc, WHITE, 0.28 * breath);
                    drawRadialBaton(dc, cx, dcy, a - 0.036, rDial - 14.0 * s, rDial - 3.0 * s, 1.6 * s, c12);
                    drawRadialBaton(dc, cx, dcy, a + 0.036, rDial - 14.0 * s, rDial - 3.0 * s, 1.6 * s, c12);
                } else {
                    var inner = isCard ? (rDial - 13.0 * s) : (rDial - 8.5 * s);
                    var colK = inRed ? _effAcc : (isCard ? _effData : _secDim65);
                    drawRadialBaton(dc, cx, dcy, a, inner, rDial - 3.0 * s, isCard ? 2.1 * s : 1.3 * s, colK);
                }
            } else if (!_pureBlack || (k % 2 == 0)) {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim24, CLEAR);
                dc.drawLine((cx + ca * (rDial - 5.0 * s)).toNumber(), (dcy + sa * (rDial - 5.0 * s)).toNumber(),
                            (cx + ca * (rDial - 2.0 * s)).toNumber(), (dcy + sa * (rDial - 2.0 * s)).toNumber());
            }
        }

        // Recessed chamfered digital time/seconds inset at 6 o'clock inside the dial
        var insetY = dcy + (33 * s).toNumber();
        var pillW = (98 * s).toNumber();
        var pillH = (30 * s).toNumber();
        var ix = cx - pillW / 2;
        var iy = insetY - pillH / 2;
        var ic = (7 * s).toNumber();
        if (!_pureBlack) {
            setChamferPts(ix, iy, pillW, pillH, ic);
            dc.setColor(0x06090F, CLEAR);
            dc.fillPolygon(_chamferPts as Array<Point2D>);
            dc.setPenWidth(1);
            dc.setColor(Cfg.lerp(_podBorderOuter, _effSec, 0.28), CLEAR);
            drawChamferOutline(dc);
        } else {
            dc.setPenWidth(1);
            dc.setColor(_accDim55, CLEAR);
            dc.drawLine(cx - (32 * s).toNumber(), iy - 2, cx + (32 * s).toNumber(), iy - 2);
        }
        dc.setColor(_effData, CLEAR);
        dc.drawText(cx, insetY, pick(_insetTimeFont, Graphics.FONT_SMALL), _timeStr, JUST);

        if (_showSeconds) {
            dc.setColor(Cfg.lerp(_effAcc, _accBright, 0.35 * secPulse), CLEAR);
            dc.drawText(cx, dcy + (60 * s).toNumber(), pick(_podLblFont, Graphics.FONT_XTINY), _secStr, JUST);
        }

        // Sharp redline-tipped cockpit instrument hands + sweeping chrono seconds needle
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
        drawMotorsportHand(dc, cx, dcy, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 13.0 * s, 5.4 * s,
                           _effData, Cfg.dim(_effData, 0.50), _effSec, _effAcc, s, false);
        drawMotorsportHand(dc, cx, dcy, minFrac * TWO_PI - HALF_PI, rDial * 0.82, 15.0 * s, 4.1 * s,
                           WHITE, Cfg.lerp(_effSec, WHITE, 0.30), _effAcc, _effAcc, s, false);

        if (_showSeconds) {
            drawChronoSweepHand(dc, cx, dcy, secFrac * TWO_PI - HALF_PI, rDial * 0.88, 20.0 * s, s);
        }
        drawCenterPinion(dc, cx, dcy, (6 * s).toNumber(), s);
    }

    // ==================== STYLE 2 & 5: PITWALL TELEMETRY (+ AMOLED BLACK PITWALL) ====================
    private function drawStylePitwall(dc as Dc, cx as Number, cy as Number, s as Float,
                                      smoothSec as Float, breath as Float, secPulse as Float,
                                      sheen as Float) as Void {
        drawCarbonBackdrop(dc, cx, cy, s, 212.0);
        drawPerimeterRaceTrack(dc, cx, cy, s, smoothSec, breath);

        // Curved upper 12-segment animated RPM/HR shift-light LED bar (r = 200, 140 deg -> 40 deg)
        var secFrac = Cfg.clamp01(smoothSec / 60.0);
        if (_shiftLights) {
            var rpmLevel = Cfg.clamp01(0.16 + 0.68 * secFrac + 0.18 * _liveHrFrac);
            drawShiftLightArc(dc, cx, cy, s, 12, 200.0 * s, 140.0, 40.0, rpmLevel, secPulse, breath);
        }

        // Date eyebrow cleanly below the 12-LED arc
        if (_showDate) {
            drawDateEyebrow(dc, cx, (50 * s).toNumber(), s);
        }

        // Bold racing-dash digital clock (HH:MM) + glowing chamfered seconds chrono box
        var ty = (156 * s).toNumber();
        var hf = pick(_heroTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var timeWs = timeTextWidths(dc, hf, 1);
        var hhW = timeWs[0];
        var mmW = timeWs[1];
        var colonGap = (22 * s).toNumber();
        var totalW = hhW + colonGap + mmW;
        var startX = cx - totalW / 2 - (_showSeconds ? (16 * s).toNumber() : 0);
        var mmCx = startX + hhW + colonGap + mmW / 2;

        dc.setColor(_effData, CLEAR);
        dc.drawText(startX + hhW / 2, ty, hf, _hhStr, JUST);
        dc.setColor(_effAcc, CLEAR);
        dc.drawText(mmCx, ty, hf, _mmStr, JUST);

        // Motorsport slanted chevron colon blocks pulsing in harmonic accent
        var colX = startX + hhW + colonGap / 2;
        var pipCol = Cfg.lerp(_effSec, _accBright, 0.35 + 0.65 * breath);
        var pw = (6 * s).toNumber();
        var ph = (9 * s).toNumber();
        if (pw < 4) { pw = 4; }
        if (ph < 6) { ph = 6; }
        dc.setColor(pipCol, CLEAR);
        dc.fillRectangle(colX - pw / 2 + 1, ty - (17 * s).toNumber() - ph / 2, pw, ph);
        dc.fillRectangle(colX - pw / 2 - 1, ty + (14 * s).toNumber() - ph / 2, pw, ph);

        // Glowing chamfered seconds chrono box
        if (_showSeconds) {
            var sx = startX + totalW + (34 * s).toNumber();
            var maxSx = (392 * s).toNumber();
            if (sx > maxSx) { sx = maxSx; }
            var bw = (50 * s).toNumber();
            var bh = (44 * s).toNumber();
            var bx = sx - bw / 2;
            var by = ty + (6 * s).toNumber() - bh / 2;
            var bc = (7 * s).toNumber();

            setChamferPts(bx, by, bw, bh, bc);
            if (_pureBlack) {
                dc.setColor(BLACK, CLEAR);
                dc.fillPolygon(_chamferPts as Array<Point2D>);
                dc.setPenWidth(1);
                dc.setColor(_blackPodBorder, CLEAR);
                drawChamferOutline(dc);
                dc.setColor(_blackPodSpec, CLEAR);
                dc.drawLine(bx + bc, by, bx + bw - bc, by);
            } else {
                dc.setColor(_podFillBot, CLEAR);
                dc.fillPolygon(_chamferPts as Array<Point2D>);
                dc.setPenWidth(1);
                dc.setColor(_podBorderOuter, CLEAR);
                drawChamferOutline(dc);
                dc.setColor(_podSpec, CLEAR);
                dc.drawLine(bx + bc, by + 1, bx + bw - bc, by + 1);
            }

            dc.setColor(Cfg.lerp(_effAcc, _accBright, 0.38 * secPulse), CLEAR);
            dc.drawText(sx, by + (bh * 43) / 100, pick(_secFont, Graphics.FONT_XTINY), _secStr, JUST);

            // Live 60s micro chrono bar inside seconds box
            var sBarW = bw - (12 * s).toNumber();
            var sBarX = bx + (6 * s).toNumber();
            var sBarY = by + bh - (6 * s).toNumber();
            dc.setColor(_accDim30, CLEAR);
            dc.fillRectangle(sBarX, sBarY, sBarW, 2);
            var sFill = (sBarW.toFloat() * secFrac).toNumber();
            if (sFill > 1) {
                dc.setColor(_effSec, CLEAR);
                dc.fillRectangle(sBarX, sBarY, sFill, 2);
            }
        }

        // Live 5-Zone HR telemetry strip directly beneath the clock (y = 212*s)
        drawHrZoneStrip(dc, cx, (212 * s).toNumber(), (268 * s).toNumber(), s, _liveHrFrac, breath, secPulse, sheen);

        // 1 + 3 + 2 chamfered cockpit telemetry pods
        drawAllPods(dc, s);
    }

    // ==================== STYLE 3: AVIONICS HUD (Fighter Primary Flight Display) ====================
    private function drawStyleAvionics(dc as Dc, cx as Number, cy as Number, s as Float,
                                       smoothSec as Float, breath as Float, secPulse as Float,
                                       rollRad as Float, sheen as Float) as Void {
        drawCarbonBackdrop(dc, cx, cy, s, 206.0);

        // Outer heading azimuth compass ring (r = 212..223)
        var rOut = 223.0 * s;
        var rRing = 213.0 * s;
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _accDim30 : _mutedDim24, CLEAR);
        dc.drawCircle(cx, cy, rOut.toNumber());
        dc.setColor(_mutedDim24, CLEAR);
        dc.drawCircle(cx, cy, rRing.toNumber());

        // 72 crisp 5-degree azimuth heading ticks
        for (var i = 0; i < 72; i++) {
            var a = (i.toFloat() / 72.0) * TWO_PI - HALF_PI;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            var isCard = (i % 18 == 0);
            var isMajor = (i % 6 == 0);
            if (isCard) {
                drawRadialBaton(dc, cx, cy, a, rRing - 2.0 * s, rOut, 1.8 * s, _effAcc);
            } else if (isMajor) {
                dc.setPenWidth(1);
                dc.setColor(_secDim65, CLEAR);
                dc.drawLine((cx + ca * (rRing + 1.0 * s)).toNumber(), (cy + sa * (rRing + 1.0 * s)).toNumber(),
                            (cx + ca * rOut).toNumber(), (cy + sa * rOut).toNumber());
            } else {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim44, CLEAR);
                dc.drawLine((cx + ca * (rOut - 4.5 * s)).toNumber(), (cy + sa * (rOut - 4.5 * s)).toNumber(),
                            (cx + ca * rOut).toNumber(), (cy + sa * rOut).toNumber());
            }
        }

        // Top & bottom digital compass heading indices ("HDG 360" / "180")
        dc.setColor(_effSec, CLEAR);
        dc.drawText(cx, (36 * s).toNumber(), pick(_microFont, Graphics.FONT_XTINY), "360", JUST);
        dc.setColor(_mutedDim68, CLEAR);
        dc.drawText(cx, (416 * s).toNumber(), pick(_microFont, Graphics.FONT_XTINY), "180", JUST);

        // Live sweeping triangular fighter heading bug driven by smoothSec
        if (_showSeconds) {
            var hAng = (smoothSec / 60.0) * TWO_PI - HALF_PI;
            var ca = Math.cos(hAng).toFloat();
            var sa = Math.sin(hAng).toFloat();
            var px = -sa;
            var py = ca;
            var tipR = rRing - 3.0 * s;
            var baseR = rOut + 1.0 * s;
            var hw = 5.5 * s;
            var t0 = _triPts[0]; t0[0] = cx.toFloat() + ca * tipR; t0[1] = cy.toFloat() + sa * tipR;
            var t1 = _triPts[1]; t1[0] = cx.toFloat() + ca * baseR + px * hw; t1[1] = cy.toFloat() + sa * baseR + py * hw;
            var t2 = _triPts[2]; t2[0] = cx.toFloat() + ca * baseR - px * hw; t2[1] = cy.toFloat() + sa * baseR - py * hw;
            dc.setColor(_effAcc, CLEAR);
            dc.fillPolygon(_triPts as Array<Point2D>);
        }

        // Dynamic Artificial Horizon & Pitch Ladder reticle centered at (cx, 200*s)
        var hcy = (200 * s).toNumber();
        var cr = Math.cos(rollRad).toFloat();
        var sr = Math.sin(rollRad).toFloat();
        var pitchStep = 34.0 * s;

        // Main artificial horizon wings (split cleanly around center)
        dc.setPenWidth(1);
        dc.setColor(_secDim40, CLEAR);
        drawRotatedSeg(dc, cx, hcy, cr, sr, -96.0 * s, 0.0, -56.0 * s, 0.0);
        drawRotatedSeg(dc, cx, hcy, cr, sr, 56.0 * s, 0.0, 96.0 * s, 0.0);

        // Upper +10 pitch ladder rungs with downward wing ticks
        dc.setColor(_accDim30, CLEAR);
        drawRotatedSeg(dc, cx, hcy, cr, sr, -68.0 * s, -pitchStep, -30.0 * s, -pitchStep);
        drawRotatedSeg(dc, cx, hcy, cr, sr, -68.0 * s, -pitchStep, -68.0 * s, -pitchStep + 7.0 * s);
        drawRotatedSeg(dc, cx, hcy, cr, sr, 30.0 * s, -pitchStep, 68.0 * s, -pitchStep);
        drawRotatedSeg(dc, cx, hcy, cr, sr, 68.0 * s, -pitchStep, 68.0 * s, -pitchStep + 7.0 * s);

        // Lower -10 pitch ladder broken rungs with upward wing ticks
        drawRotatedSeg(dc, cx, hcy, cr, sr, -68.0 * s, pitchStep, -44.0 * s, pitchStep);
        drawRotatedSeg(dc, cx, hcy, cr, sr, -68.0 * s, pitchStep, -68.0 * s, pitchStep - 7.0 * s);
        drawRotatedSeg(dc, cx, hcy, cr, sr, 44.0 * s, pitchStep, 68.0 * s, pitchStep);
        drawRotatedSeg(dc, cx, hcy, cr, sr, 68.0 * s, pitchStep, 68.0 * s, pitchStep - 7.0 * s);

        // Vertical left & right HUD telemetry tape rails with subtle live scan shimmer
        var railL = (118 * s).toNumber();
        var railR = (336 * s).toNumber();
        var railTop = (146 * s).toNumber();
        var railBot = (288 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_secDim40, CLEAR);
        dc.drawLine(railL, railTop, railL, railBot);
        dc.drawLine(railR, railTop, railR, railBot);
        for (var rt = 0; rt <= 6; rt++) {
            var ry = railTop + ((railBot - railTop) * rt) / 6;
            var tickL = (rt % 2 == 0) ? (7 * s).toNumber() : (4 * s).toNumber();
            dc.drawLine(railL, ry, railL + tickL, ry);
            dc.drawLine(railR - tickL, ry, railR, ry);
        }
        // Gentle vertical HUD scan shimmer bead on both tape rails (skipped in edit mode, RC-5)
        if (!_editMode) {
            var scanY = railTop + ((railBot - railTop).toFloat() * sheen).toNumber();
            dc.setColor(_effAcc, CLEAR);
            dc.fillRectangle(railL - 1, scanY - 3, 3, 6);
            dc.fillRectangle(railR - 1, scanY - 3, 3, 6);
        }

        // Date / Zulu flight stamp header above clock
        if (_showDate) {
            drawDateEyebrow(dc, cx, (134 * s).toNumber(), s);
        }

        // High-contrast HUD digital clock with dark contrast window + fighter boresight brackets
        var hf = pick(_hudTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var timeWs = timeTextWidths(dc, hf, 2);
        var hhW = timeWs[0];
        var mmW = timeWs[1];
        var colonGap = (18 * s).toNumber();
        var totalW = hhW + colonGap + mmW;
        var startX = cx - totalW / 2;

        // Subtle dark HUD contrast strip behind digits so pitch lines never reduce legibility
        var boxW = totalW + (22 * s).toNumber();
        var boxH = (76 * s).toNumber();
        var bx = cx - boxW / 2;
        var by = hcy - boxH / 2;
        dc.setColor(_pureBlack ? BLACK : 0x070B12, CLEAR);
        dc.fillRectangle(bx, by, boxW, boxH);

        // Crisp fighter-HUD bracket corners around digital clock
        var bk = (12 * s).toNumber();
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(bx, by, bx + bk, by);
        dc.drawLine(bx, by, bx, by + bk);
        dc.drawLine(bx + boxW - bk, by, bx + boxW, by);
        dc.drawLine(bx + boxW, by, bx + boxW, by + bk);
        dc.drawLine(bx, by + boxH, bx + bk, by + boxH);
        dc.drawLine(bx, by + boxH - bk, bx, by + boxH);
        dc.drawLine(bx + boxW - bk, by + boxH, bx + boxW, by + boxH);
        dc.drawLine(bx + boxW, by + boxH - bk, bx + boxW, by + boxH);

        dc.setColor(_effData, CLEAR);
        dc.drawText(startX + hhW / 2, hcy, hf, _hhStr, JUST);
        dc.setColor(_effAcc, CLEAR);
        dc.drawText(startX + hhW + colonGap + mmW / 2, hcy, hf, _mmStr, JUST);

        // HUD boresight center colon diamonds
        var colX = startX + hhW + colonGap / 2;
        var pipCol = Cfg.lerp(_effSec, _accBright, 0.35 + 0.65 * breath);
        drawDiamond(dc, colX, hcy - (14 * s).toNumber(), 3.6 * s, pipCol);
        drawDiamond(dc, colX, hcy + (14 * s).toNumber(), 3.6 * s, pipCol);

        // Stationary aircraft boresight datum (— v —) + chamfered seconds tape readout at y = 266*s
        var datumY = (247 * s).toNumber();
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_effSec, CLEAR);
        dc.drawLine(cx - (34 * s).toNumber(), datumY, cx - (10 * s).toNumber(), datumY);
        dc.drawLine(cx + (10 * s).toNumber(), datumY, cx + (34 * s).toNumber(), datumY);
        dc.drawLine(cx - (10 * s).toNumber(), datumY, cx, datumY + (6 * s).toNumber());
        dc.drawLine(cx, datumY + (6 * s).toNumber(), cx + (10 * s).toNumber(), datumY);

        if (_showSeconds) {
            var secY = (277 * s).toNumber();
            var sw = (92 * s).toNumber();
            var sh = (30 * s).toNumber();
            var sx0 = cx - sw / 2;
            var sy0 = secY - sh / 2;
            setChamferPts(sx0, sy0, sw, sh, (6 * s).toNumber());
            dc.setColor(_pureBlack ? BLACK : _podFillBot, CLEAR);
            dc.fillPolygon(_chamferPts as Array<Point2D>);
            dc.setPenWidth(1);
            dc.setColor(_pureBlack ? _blackPodBorder : _podBorderOuter, CLEAR);
            drawChamferOutline(dc);
            dc.setColor(Cfg.lerp(_effAcc, _accBright, 0.35 * secPulse), CLEAR);
            dc.drawText(cx, secY, pick(_secFont, Graphics.FONT_XTINY), "SEC " + _secStr, JUST);
        }

        // 6 angular avionics instrument boxes
        drawAllPods(dc, s);
    }

    // ==================== STYLE 4: CHRONO GT (Italian Grand Touring Chronograph) ====================
    private function drawStyleChronoGT(dc as Dc, cx as Number, cy as Number, s as Float,
                                       ct as System.ClockTime, smoothSec as Float,
                                       breath as Float, sheen as Float) as Void {
        var rOut = (223 * s).toNumber();
        var rIn = (191 * s).toNumber();

        if (!_pureBlack) {
            // Machined outer tachymeter bezel ring + woven carbon inner GT dial plate
            dc.setColor(_bezelRingFill, CLEAR);
            dc.fillCircle(cx, cy, rOut);
            drawCarbonBackdrop(dc, cx, cy, s, 189.0);

            // Stepped metallic tachymeter bezel rims + live specular sheen
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_bezelRimBright, CLEAR);
            dc.drawCircle(cx, cy, rOut);
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_podBorderOuter, CLEAR);
            dc.drawCircle(cx, cy, rIn);

            if (!_editMode) {
                var sheenDeg = (135.0 - sheen * 90.0).toNumber();
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_podSpec, CLEAR);
                dc.drawArc(cx, cy, rOut, Graphics.ARC_CLOCKWISE, sheenDeg + 14, sheenDeg - 14);
            }
        } else {
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_blackPodBorder, CLEAR);
            dc.drawCircle(cx, cy, rOut);
            dc.setPenWidth(1);
            dc.setColor(_accDim30, CLEAR);
            dc.drawCircle(cx, cy, rIn);
        }

        // Glowing GT tachymeter redline bezel sector (400..200 = 9s..18s -> 36 deg clockwise to 342 deg)
        dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        dc.drawArc(cx, cy, (220 * s).toNumber(), Graphics.ARC_CLOCKWISE, 36, 342);

        // Authentic tachymeter speed numerals (60..400) along outer bezel (r = 205.5*s)
        var mf = pick(_microFont, Graphics.FONT_XTINY);
        var rTachyTxt = 205.5 * s;
        for (var t = 0; t < TACHY_LABELS.size(); t++) {
            var secPos = TACHY_SECS[t] as Float;
            var ta = (secPos / 60.0) * TWO_PI - HALF_PI;
            var tx = (cx + Math.cos(ta).toFloat() * rTachyTxt).toNumber();
            var ty = (cy + Math.sin(ta).toFloat() * rTachyTxt).toNumber();
            var isHot = (secPos >= 9.0 && secPos <= 18.0);
            dc.setColor(isHot ? _effAcc : _mutedDim68, CLEAR);
            dc.drawText(tx, ty, mf, TACHY_LABELS[t] as String, JUST);
        }

        // 60 inner railway chrono ticks + 12 applied motorsport batons inside r = 191*s
        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            if (i % 5 == 0) {
                var isCard = (i % 15 == 0);
                if (i == 0) {
                    var c12 = Cfg.lerp(_effAcc, WHITE, 0.28 * breath);
                    drawRadialBaton(dc, cx, cy, a - 0.024, 172.0 * s, 188.0 * s, 2.0 * s, c12);
                    drawRadialBaton(dc, cx, cy, a + 0.024, 172.0 * s, 188.0 * s, 2.0 * s, c12);
                } else {
                    var len = isCard ? 16.0 * s : 11.0 * s;
                    var hw = isCard ? 2.6 * s : 1.9 * s;
                    var col = isCard ? _effAcc : _effData;
                    drawRadialBaton(dc, cx, cy, a, 189.0 * s - len, 189.0 * s, hw, col);
                    drawRadialBaton(dc, cx, cy, a, 189.0 * s - len, 189.0 * s - len + 3.0 * s, 1.2 * s, isCard ? WHITE : _effSec);
                }
            } else {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim44, CLEAR);
                dc.drawLine((cx + ca * 183.0 * s).toNumber(), (cy + sa * 183.0 * s).toNumber(),
                            (cx + ca * 189.0 * s).toNumber(), (cy + sa * 189.0 * s).toNumber());
            }
        }

        // Framed GT calendar aperture tucked cleanly below 12 o'clock subdial
        if (_showDate) {
            var dw = (116 * s).toNumber();
            var dh = (26 * s).toNumber();
            var dy = (130 * s).toNumber();
            var dcCham = (6 * s).toNumber();
            setChamferPts(cx - dw / 2, dy - dh / 2, dw, dh, dcCham);
            if (_pureBlack) {
                dc.setColor(BLACK, CLEAR);
                dc.fillPolygon(_chamferPts as Array<Point2D>);
                dc.setPenWidth(1);
                dc.setColor(_blackPodBorder, CLEAR);
                drawChamferOutline(dc);
            } else {
                dc.setColor(_podFillBot, CLEAR);
                dc.fillPolygon(_chamferPts as Array<Point2D>);
                dc.setPenWidth(1);
                dc.setColor(_podBorderOuter, CLEAR);
                drawChamferOutline(dc);
                dc.setColor(_podSpec, CLEAR);
                dc.drawLine(cx - dw / 2 + dcCham, dy - dh / 2 + 1, cx + dw / 2 - dcCham, dy - dh / 2 + 1);
            }
            dc.setColor(_effData, CLEAR);
            dc.drawText(cx, dy, pick(_podLblFont, Graphics.FONT_XTINY), _dateText, JUST);
        }

        // 6 orbital GT gauge subdials (drawn beneath hands)
        drawAllPods(dc, s);

        // Full-diameter motorsport sword hands with luminous tips + redline racing sweep needle
        var secFrac = smoothSec / 60.0;
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawMotorsportHand(dc, cx, cy, hrFrac * TWO_PI - HALF_PI, 108.0 * s, 20.0 * s, 6.8 * s,
                           _effData, Cfg.dim(_effData, 0.50), _effSec, _effAcc, s, true);
        drawMotorsportHand(dc, cx, cy, minFrac * TWO_PI - HALF_PI, 162.0 * s, 24.0 * s, 5.0 * s,
                           WHITE, Cfg.lerp(_effSec, WHITE, 0.28), _effAcc, _effAcc, s, true);

        if (_showSeconds) {
            drawChronoSweepHand(dc, cx, cy, secFrac * TWO_PI - HALF_PI, 185.0 * s, 32.0 * s, s);
        }
        drawCenterPinion(dc, cx, cy, (8 * s).toNumber(), s);
    }

    // ==================== SHARED MOTORSPORT & AVIONICS PRIMITIVES ====================
    private function drawShiftLightArc(dc as Dc, cx as Number, cy as Number, s as Float,
                                       count as Number, r as Float, startDeg as Float, endDeg as Float,
                                       rpmLevel as Float, secPulse as Float, breath as Float) as Void {
        var litCount = (rpmLevel * count.toFloat() + 0.5).toNumber();
        if (litCount < 1) { litCount = 1; }
        if (litCount > count) { litCount = count; }
        var inRedline = (rpmLevel >= 0.84);
        var hl = (count <= 10) ? (5.4 * s) : (4.8 * s);
        var ht = 2.9 * s;

        for (var i = 0; i < count; i++) {
            var t = (count > 1) ? (i.toFloat() / (count - 1).toFloat()) : 0.5;
            var gDeg = startDeg + (endDeg - startDeg) * t;
            var rad = -gDeg * DEG_TO_RAD;
            var ca = Math.cos(rad).toFloat();
            var sa = Math.sin(rad).toFloat();
            var tx = -sa;
            var ty = ca;
            var px = cx.toFloat() + ca * r;
            var py = cy.toFloat() + sa * r;

            var tierCol = (t < 0.38) ? Cfg.LED_GREEN : ((t < 0.72) ? Cfg.LED_AMBER : _effAcc);
            var isLit = (i < litCount);
            var isLead = (i == litCount - 1);

            if (isLit) {
                var col = tierCol;
                if (isLead || (inRedline && t >= 0.72)) {
                    col = Cfg.lerp(tierCol, WHITE, 0.25 + 0.35 * (isLead ? secPulse : breath));
                }
                if (!_pureBlack) {
                    fillTangentialPill(dc, px, py, ca, sa, tx, ty, hl + 1.6 * s, ht + 1.4 * s, Cfg.dim(tierCol, 0.32));
                }
                fillTangentialPill(dc, px, py, ca, sa, tx, ty, hl, ht, col);
                if (isLead) {
                    dc.setColor(WHITE, CLEAR);
                    dc.fillCircle(px.toNumber(), py.toNumber(), (1.6 * s).toNumber() < 1 ? 1 : (1.6 * s).toNumber());
                }
            } else if (_pureBlack) {
                // Pure AMOLED Black: exact #000000 interior with razor-thin dim socket outline
                fillTangentialPill(dc, px, py, ca, sa, tx, ty, hl, ht, BLACK);
                dc.setPenWidth(1);
                dc.setColor(0x232A36, CLEAR);
                drawQuadOutline(dc);
            } else {
                fillTangentialPill(dc, px, py, ca, sa, tx, ty, hl, ht, _ledOffFill);
            }
        }
    }

    private function fillTangentialPill(dc as Dc, px as Float, py as Float,
                                        ca as Float, sa as Float, tx as Float, ty as Float,
                                        hl as Float, ht as Float, col as Number) as Void {
        var p0 = _quadPts[0]; p0[0] = px - tx * hl - ca * ht; p0[1] = py - ty * hl - sa * ht;
        var p1 = _quadPts[1]; p1[0] = px + tx * hl - ca * ht; p1[1] = py + ty * hl - sa * ht;
        var p2 = _quadPts[2]; p2[0] = px + tx * hl + ca * ht; p2[1] = py + ty * hl + sa * ht;
        var p3 = _quadPts[3]; p3[0] = px - tx * hl + ca * ht; p3[1] = py - ty * hl + sa * ht;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_quadPts as Array<Point2D>);
    }

    private function drawQuadOutline(dc as Dc) as Void {
        for (var i = 0; i < 4; i++) {
            var a = _quadPts[i];
            var b = _quadPts[(i + 1) % 4];
            dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                        (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
        }
    }

    private function drawHrZoneStrip(dc as Dc, cx as Number, y as Number, totalW as Number, s as Float,
                                     hrFrac as Float, breath as Float, secPulse as Float, sheen as Float) as Void {
        var x0 = cx - totalW / 2;
        var segs = 5;
        var gap = (4 * s).toNumber();
        if (gap < 2) { gap = 2; }
        var segW = (totalW - gap * (segs - 1)) / segs;
        var segH = (6 * s).toNumber();
        if (segH < 4) { segH = 4; }

        var clampedHr = Cfg.clamp01(hrFrac);
        var activeZone = (clampedHr * 5.0).toNumber();
        if (activeZone > 4) { activeZone = 4; }
        if (activeZone < 0) { activeZone = 0; }

        var sx = x0;
        for (var z = 0; z < segs; z++) {
            var zCol = Cfg.HR_ZONE_COLORS[z] as Number;
            if (z < activeZone) {
                dc.setColor(Cfg.dim(zCol, 0.78), CLEAR);
            } else if (z == activeZone) {
                dc.setColor(Cfg.lerp(zCol, WHITE, 0.25 * breath), CLEAR);
            } else {
                dc.setColor(_pureBlack ? Cfg.dim(zCol, 0.16) : Cfg.dim(zCol, 0.22), CLEAR);
            }
            dc.fillRectangle(sx, y - segH / 2, segW, segH);
            sx += segW + gap;
        }

        // Crisp live marker caret at exact HR position along the 5-zone telemetry bar
        var markerX = x0 + (totalW.toFloat() * clampedHr).toNumber();
        dc.setColor(WHITE, CLEAR);
        dc.fillRectangle(markerX - 1, y - segH / 2 - 2, 3, segH + 4);

        // Subtle animated HR-zone pulse dot at right endcap (skipped in edit mode, RC-5)
        if (!_editMode) {
            var dotX = x0 + totalW + (10 * s).toNumber();
            var activeCol = Cfg.HR_ZONE_COLORS[activeZone] as Number;
            var dotR = (3 * s).toNumber();
            if (dotR < 2) { dotR = 2; }
            dc.setColor(Cfg.lerp(activeCol, WHITE, 0.45 * secPulse), CLEAR);
            dc.fillCircle(dotX, y, dotR);
        }

        // Subtle moving telemetry scan pixel on active zone
        var activeX = x0 + activeZone * (segW + gap) + (segW.toFloat() * sheen).toNumber();
        dc.setColor(WHITE, CLEAR);
        dc.fillRectangle(activeX, y - segH / 2, 2, segH);
    }

    private function drawPerimeterRaceTrack(dc as Dc, cx as Number, cy as Number, s as Float,
                                            smoothSec as Float, breath as Float) as Void {
        var rOut = 223.0 * s;
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _accDim30 : _bezelRimBright, CLEAR);
        dc.drawCircle(cx, cy, rOut.toNumber());

        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            var isCard = (i % 15 == 0);
            var isHr = (i % 5 == 0);
            if (isCard) {
                var col = (i == 0) ? Cfg.lerp(_effAcc, WHITE, 0.30 * breath) : _effAcc;
                drawRadialBaton(dc, cx, cy, a, rOut - 9.5 * s, rOut - 1.0 * s, 2.0 * s, col);
            } else if (isHr) {
                drawRadialBaton(dc, cx, cy, a, rOut - 7.0 * s, rOut - 1.0 * s, 1.5 * s, _mutedDim68);
            } else {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim44, CLEAR);
                dc.drawLine((cx + ca * (rOut - 4.5 * s)).toNumber(), (cy + sa * (rOut - 4.5 * s)).toNumber(),
                            (cx + ca * (rOut - 1.0 * s)).toNumber(), (cy + sa * (rOut - 1.0 * s)).toNumber());
            }
        }

        if (_showSeconds) {
            var rDot = 219.0 * s;
            var degHead = normDeg((90.0 - (smoothSec / 60.0) * 360.0).toNumber());
            var degTail = normDeg(degHead + 18);
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_secDim65, CLEAR);
            dc.drawArc(cx, cy, rDot.toNumber(), Graphics.ARC_CLOCKWISE, degTail, degHead);

            var secAng = (smoothSec / 60.0) * TWO_PI - HALF_PI;
            var dx = (cx + Math.cos(secAng).toFloat() * rDot).toNumber();
            var dy = (cy + Math.sin(secAng).toFloat() * rDot).toNumber();
            dc.setColor(_effAcc, CLEAR);
            dc.fillCircle(dx, dy, (4 * s).toNumber() < 3 ? 3 : (4 * s).toNumber());
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(dx, dy, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        }
    }

    private function drawDateEyebrow(dc as Dc, cx as Number, y as Number, s as Float) as Void {
        var df = pick(_dateFont, Graphics.FONT_XTINY);
        dc.setColor(_pureBlack ? _effData : _lblCol, CLEAR);
        dc.drawText(cx, y, df, _dateText, JUST);
        var tw = dateTextWidth(dc, df);
        var gap = (8 * s).toNumber();
        var dash = (14 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(cx - tw / 2 - gap - dash, y, cx - tw / 2 - gap, y);
        dc.drawLine(cx + tw / 2 + gap, y, cx + tw / 2 + gap + dash, y);
    }

    private function drawRotatedSeg(dc as Dc, cx as Number, cy as Number, cr as Float, sr as Float,
                                    x0 as Float, y0 as Float, x1 as Float, y1 as Float) as Void {
        var rx0 = (cx.toFloat() + x0 * cr - y0 * sr).toNumber();
        var ry0 = (cy.toFloat() + x0 * sr + y0 * cr).toNumber();
        var rx1 = (cx.toFloat() + x1 * cr - y1 * sr).toNumber();
        var ry1 = (cy.toFloat() + x1 * sr + y1 * cr).toNumber();
        dc.drawLine(rx0, ry0, rx1, ry1);
    }

    // ==================== CHAMFERED COCKPIT TELEMETRY PODS ====================
    private function setChamferPts(x as Number, y as Number, w as Number, h as Number, c as Number) as Void {
        var p0 = _chamferPts[0]; p0[0] = (x + c).toFloat(); p0[1] = y.toFloat();
        var p1 = _chamferPts[1]; p1[0] = (x + w - c).toFloat(); p1[1] = y.toFloat();
        var p2 = _chamferPts[2]; p2[0] = (x + w).toFloat(); p2[1] = (y + c).toFloat();
        var p3 = _chamferPts[3]; p3[0] = (x + w).toFloat(); p3[1] = (y + h - c).toFloat();
        var p4 = _chamferPts[4]; p4[0] = (x + w - c).toFloat(); p4[1] = (y + h).toFloat();
        var p5 = _chamferPts[5]; p5[0] = (x + c).toFloat(); p5[1] = (y + h).toFloat();
        var p6 = _chamferPts[6]; p6[0] = x.toFloat(); p6[1] = (y + h - c).toFloat();
        var p7 = _chamferPts[7]; p7[0] = x.toFloat(); p7[1] = (y + c).toFloat();
    }

    private function drawChamferOutline(dc as Dc) as Void {
        for (var i = 0; i < 8; i++) {
            var a = _chamferPts[i];
            var b = _chamferPts[(i + 1) % 8];
            dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                        (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
        }
    }

    private function drawAllPods(dc as Dc, s as Float) as Void {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            if (_editingComplication && _selectedSlotId == (i + 1)) {
                continue;
            }
            drawPod(dc, i, s);
        }
    }

    private function drawPod(dc as Dc, idx as Number, s as Float) as Void {
        var r = _slotRects[idx];
        var x = r[0];
        var y = r[1];
        var w = r[2];
        var h = r[3];
        var rad = r[4];
        var variant = r[5];

        var val = _slotVals[idx];
        var lbl = _slotLbls[idx];
        var icon = _slotIcons[idx];
        var hasBar = (_slotFracs[idx] >= 0.0);
        var dispFrac = _dispFracs[idx];
        var isLow = _slotLowBatt[idx];
        var barCol = isLow ? Cfg.LOW_BATT_RED : _effAcc;
        var barMidCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.72) : _effSec;
        var trackCol = isLow ? _lowDim25 : _accDim30;
        var valCol = isLow ? Cfg.LOW_BATT_RED : _effData;
        var iconCol = isLow ? Cfg.LOW_BATT_RED : ((idx % 2 == 0) ? _effAcc : _effSec);

        if (_podFrames) {
            if (variant == 3) {
                // Chrono GT circular-beveled motorsport gauge subdial
                if (_pureBlack) {
                    dc.setColor(BLACK, CLEAR);
                    dc.fillRoundedRectangle(x, y, w, h, rad);
                    dc.setPenWidth(1);
                    dc.setColor(isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.75) : _blackPodBorder, CLEAR);
                    dc.drawRoundedRectangle(x, y, w, h, rad);
                } else {
                    dc.setColor(0x04060A, CLEAR);
                    dc.fillRoundedRectangle(x - 1, y - 1, w + 2, h + 2, rad + 1);
                    dc.setColor(_podFillBot, CLEAR);
                    dc.fillRoundedRectangle(x, y, w, h, rad);
                    dc.setPenWidth(1);
                    dc.setColor(isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.75) : _podBorderOuter, CLEAR);
                    dc.drawRoundedRectangle(x, y, w, h, rad);
                    if (w > 20 && h > 20) {
                        dc.setColor(Cfg.dim(_effSec, 0.20), CLEAR);
                        dc.drawRoundedRectangle(x + 3, y + 3, w - 6, h - 6, (rad > 3) ? (rad - 3) : rad);
                    }
                    var sp3 = (rad > 6) ? rad : 6;
                    if (w > sp3 * 2 + 8) {
                        dc.setColor(isLow ? Cfg.LOW_BATT_RED : Cfg.dim(_podSpec, 0.78), CLEAR);
                        dc.drawLine(x + sp3, y + 1, x + w - sp3, y + 1);
                    }
                }
            } else {
                // Chamfered cockpit pod (Variants 0, 1, 2, 4)
                var c = rad;
                if (c > h / 3) { c = h / 3; }
                setChamferPts(x, y, w, h, c);
                if (_pureBlack) {
                    // Full AMOLED Black: guaranteed exact #000000 interior fill + sharp racing border
                    dc.setColor(BLACK, CLEAR);
                    dc.fillPolygon(_chamferPts as Array<Point2D>);
                    dc.setPenWidth(1);
                    dc.setColor(isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.78) : _blackPodBorder, CLEAR);
                    drawChamferOutline(dc);
                    if (w > c * 2 + 8) {
                        dc.setColor(isLow ? Cfg.LOW_BATT_RED : _blackPodSpec, CLEAR);
                        dc.drawLine(x + c, y, x + w - c, y);
                    }
                } else {
                    dc.setColor(_podFillBot, CLEAR);
                    dc.fillPolygon(_chamferPts as Array<Point2D>);

                    // CNC-machined chamfered upper bevel hugging the exact 45 deg corners
                    if (c >= 4 && w > c * 2 + 6) {
                        var b0 = _quadPts[0]; b0[0] = (x + c).toFloat(); b0[1] = (y + 1).toFloat();
                        var b1 = _quadPts[1]; b1[0] = (x + w - c).toFloat(); b1[1] = (y + 1).toFloat();
                        var b2 = _quadPts[2]; b2[0] = (x + w - 1).toFloat(); b2[1] = (y + c).toFloat();
                        var b3 = _quadPts[3]; b3[0] = (x + 1).toFloat(); b3[1] = (y + c).toFloat();
                        dc.setColor(_podFillTop, CLEAR);
                        dc.fillPolygon(_quadPts as Array<Point2D>);
                    }

                    dc.setPenWidth(1);
                    dc.setColor(isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.78) : _podBorderOuter, CLEAR);
                    drawChamferOutline(dc);

                    if (w > c * 2 + 8) {
                        dc.setColor(isLow ? Cfg.LOW_BATT_RED : Cfg.dim(_podSpec, 0.82), CLEAR);
                        dc.drawLine(x + c, y + 1, x + w - c, y + 1);
                    }
                }

                // Avionics HUD corner bracket highlights for Variant 4
                if (variant == 4) {
                    var br = (7 * s).toNumber();
                    if (br < 4) { br = 4; }
                    dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                    dc.setColor(isLow ? Cfg.LOW_BATT_RED : _effAcc, CLEAR);
                    dc.drawLine(x + c, y, x + c + br, y);
                    dc.drawLine(x + w - c - br, y, x + w - c, y);
                    dc.drawLine(x + c, y + h, x + c + br, y + h);
                    dc.drawLine(x + w - c - br, y + h, x + w - c, y + h);
                }
            }
        }

        var tileFonts = chooseTileFonts(val, w, variant);
        var vf = tileFonts[0];
        var lf = tileFonts[1];
        var mcx = x + w / 2;

        if (variant == 1) {
            var midY = hasBar ? (y + (h * 40) / 100) : (y + h / 2);
            var useVf1 = (val.length() >= 5 && w <= (152 * s).toNumber())
                ? pick(_podValCompactFont, Graphics.FONT_XTINY)
                : vf;
            var lw1 = textWidthCached(dc, idx, 1, lbl, lf);
            var vw1 = textWidthCached(dc, idx, 2, val, useVf1);
            var iconW1 = (icon != Cfg.ICON_NONE) ? (14 * s).toNumber() : 0;
            var icGap1 = (iconW1 > 0) ? (5 * s).toNumber() : 0;
            var midGap1 = (8 * s).toNumber();
            var leftSpan = iconW1 + icGap1 + lw1;
            var totalSpan = leftSpan + midGap1 + vw1;
            var maxSpan1 = w - (12 * s).toNumber();
            if (totalSpan > maxSpan1 && iconW1 > 0) {
                iconW1 = 0;
                icGap1 = 0;
                leftSpan = lw1;
                totalSpan = leftSpan + midGap1 + vw1;
            }
            if (totalSpan > maxSpan1) {
                // Keep the number clear and centered when icon + label + value cannot fit.
                dc.setColor(valCol, CLEAR);
                dc.drawText(mcx, midY, useVf1, val, JUST);
            } else {
                var startX = mcx - totalSpan / 2;
                if (iconW1 > 0) {
                    drawMicroIcon(dc, icon, startX + iconW1 / 2, midY, s, iconCol);
                }
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(startX + iconW1 + icGap1 + lw1 / 2, midY, lf, lbl, JUST);
                dc.setColor(valCol, CLEAR);
                dc.drawText(startX + leftSpan + midGap1 + vw1 / 2, midY, useVf1, val, JUST);
            }
        } else if (variant == 2) {
            var icY = y + (h * 19) / 100;
            var valY = y + (h * 47) / 100;
            var lblY = y + (h * 74) / 100;
            if (icon != Cfg.ICON_NONE) {
                drawMicroIcon(dc, icon, mcx, icY, s, iconCol);
            }
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, vf, val, JUST);
            dc.setColor(_lblCol, CLEAR);
            dc.drawText(mcx, lblY, lf, lbl, JUST);
        } else {
            var isCompact = (variant == 4);
            var valY = hasBar ? (y + (h * (isCompact ? 30 : (variant == 3 ? 31 : 32))) / 100)
                              : (y + (h * (isCompact ? 36 : 38)) / 100);
            var lblY = hasBar ? (y + (h * (isCompact ? 64 : (variant == 3 ? 66 : 68))) / 100)
                              : (y + (h * 72) / 100);
            var useVf = isCompact ? pick(_podValCompactFont, Graphics.FONT_XTINY) : vf;
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, useVf, val, JUST);

            var lw = textWidthCached(dc, idx, 1, lbl, lf);
            var iconW = (icon != Cfg.ICON_NONE && w >= (88 * s).toNumber()) ? (11 * s).toNumber() : 0;
            if (iconW > 0) {
                var icGap = (4 * s).toNumber();
                var totalLbl = iconW + icGap + lw;
                var startLbl = mcx - totalLbl / 2;
                drawMicroIcon(dc, icon, startLbl + iconW / 2, lblY, s * 0.88, iconCol);
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(startLbl + iconW + icGap + lw / 2, lblY, lf, lbl, JUST);
            } else {
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(mcx, lblY, lf, lbl, JUST);
            }
        }

        // Segmented motorsport LED telemetry progress bar (cubic-eased)
        if (hasBar && _podFrames) {
            var pad = (variant == 1) ? (w * 14) / 100 : (w * 15) / 100;
            var barW = w - pad * 2;
            var barH = (3 * s).toNumber();
            if (barH < 2) { barH = 2; }
            var barY = y + h - (7 * s).toNumber();
            if (barW > 12) {
                var segs = (barW >= (84 * s).toNumber()) ? 8 : 6;
                var gap = 2;
                var segW = (barW - gap * (segs - 1)) / segs;
                if (segW < 3) { segW = 3; }
                var lit = (Cfg.clamp01(dispFrac) * segs.toFloat() + 0.45).toNumber();
                var sx = x + pad;
                for (var sIdx = 0; sIdx < segs; sIdx++) {
                    var sc = trackCol;
                    if (sIdx < lit) {
                        sc = (sIdx >= segs - 2) ? barCol : barMidCol;
                    }
                    dc.setColor(sc, CLEAR);
                    dc.fillRectangle(sx, barY, segW, barH);
                    sx += segW + gap;
                }
            }
        }
    }

    // Crisp vector cockpit micro-icons (zero bitmaps, zero heap allocations)
    private function drawMicroIcon(dc as Dc, kind as Number, cx as Number, cy as Number, s as Float, col as Number) as Void {
        var ms = s * 1.25;
        var r = 4.0 * ms;
        dc.setColor(col, CLEAR);
        dc.setPenWidth(1);

        if (kind == Cfg.ICON_BATT) {
            var bw = (9 * ms).toNumber();
            var bh = (5 * ms).toNumber();
            if (bw < 8) { bw = 8; }
            if (bh < 5) { bh = 5; }
            dc.drawRectangle(cx - bw / 2, cy - bh / 2, bw, bh);
            dc.fillRectangle(cx + bw / 2, cy - 1, 2, 3);
            dc.fillRectangle(cx - bw / 2 + 2, cy - bh / 2 + 1, (bw * 55) / 100, bh - 2);
        } else if (kind == Cfg.ICON_STEPS) {
            var dr = (2 * ms).toNumber();
            if (dr < 2) { dr = 2; }
            dc.fillCircle(cx - (2 * ms).toNumber(), cy - (1 * ms).toNumber(), dr);
            dc.fillCircle(cx + (2 * ms).toNumber(), cy + (2 * ms).toNumber(), dr);
            dc.drawLine(cx - (3 * ms).toNumber(), cy - (4 * ms).toNumber(), cx - (1 * ms).toNumber(), cy - (4 * ms).toNumber());
            dc.drawLine(cx + (1 * ms).toNumber(), cy - (1 * ms).toNumber(), cx + (3 * ms).toNumber(), cy - (1 * ms).toNumber());
        } else if (kind == Cfg.ICON_HR) {
            var hr = (2.2 * ms).toNumber();
            if (hr < 2) { hr = 2; }
            dc.fillCircle(cx - hr + 1, cy - 1, hr);
            dc.fillCircle(cx + hr - 1, cy - 1, hr);
            var t0 = _triPts[0]; t0[0] = (cx - 2 * hr + 1).toFloat(); t0[1] = cy.toFloat();
            var t1 = _triPts[1]; t1[0] = (cx + 2 * hr - 1).toFloat(); t1[1] = cy.toFloat();
            var t2 = _triPts[2]; t2[0] = cx.toFloat(); t2[1] = (cy + (4.5 * ms)).toFloat();
            dc.fillPolygon(_triPts as Array<Point2D>);
        } else if (kind == Cfg.ICON_TEMP) {
            var br = (2.3 * ms).toNumber();
            if (br < 2) { br = 2; }
            dc.fillCircle(cx, cy + (2 * ms).toNumber(), br);
            dc.setPenWidth((2 * ms).toNumber() < 1 ? 1 : (2 * ms).toNumber());
            dc.drawLine(cx, cy - (4 * ms).toNumber(), cx, cy + (2 * ms).toNumber());
        } else if (kind == Cfg.ICON_BODY) {
            dc.setPenWidth((2 * ms).toNumber() < 1 ? 1 : (2 * ms).toNumber());
            dc.drawLine(cx + (1 * ms).toNumber(), cy - (4 * ms).toNumber(), cx - (2 * ms).toNumber(), cy);
            dc.drawLine(cx - (2 * ms).toNumber(), cy, cx + (2 * ms).toNumber(), cy);
            dc.drawLine(cx + (2 * ms).toNumber(), cy, cx - (1 * ms).toNumber(), cy + (4 * ms).toNumber());
        } else if (kind == Cfg.ICON_CAL) {
            drawDiamond(dc, cx, cy, r, col);
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(cx, cy + 1, 1);
        } else if (kind == Cfg.ICON_WEATHER) {
            var sr = (2 * ms).toNumber();
            if (sr < 2) { sr = 2; }
            dc.fillCircle(cx, cy, sr);
            var d = (4.5 * ms).toNumber();
            dc.drawLine(cx - d, cy, cx - sr - 1, cy);
            dc.drawLine(cx + sr + 1, cy, cx + d, cy);
            dc.drawLine(cx, cy - d, cx, cy - sr - 1);
            dc.drawLine(cx, cy + sr + 1, cx, cy + d);
        } else if (kind == Cfg.ICON_TIME) {
            dc.drawLine(cx - (4 * ms).toNumber(), cy + (2 * ms).toNumber(), cx + (4 * ms).toNumber(), cy + (2 * ms).toNumber());
            dc.drawArc(cx, cy + (2 * ms).toNumber(), (3 * ms).toNumber(), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        } else if (kind == Cfg.ICON_MSG) {
            dc.drawRectangle(cx - (4 * ms).toNumber(), cy - (3 * ms).toNumber(), (8 * ms).toNumber(), (6 * ms).toNumber());
            dc.fillCircle(cx, cy, 1);
        } else if (kind == Cfg.ICON_TREND) {
            dc.setPenWidth((2 * ms).toNumber() < 1 ? 1 : (2 * ms).toNumber());
            dc.drawLine(cx - (3 * ms).toNumber(), cy + (3 * ms).toNumber(), cx - (3 * ms).toNumber(), cy + (1 * ms).toNumber());
            dc.drawLine(cx, cy + (3 * ms).toNumber(), cx, cy - (1 * ms).toNumber());
            dc.drawLine(cx + (3 * ms).toNumber(), cy + (3 * ms).toNumber(), cx + (3 * ms).toNumber(), cy - (3 * ms).toNumber());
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
        var p0 = _quadPts[0]; p0[0] = x0 + px; p0[1] = y0 + py;
        var p1 = _quadPts[1]; p1[0] = x1 + px; p1[1] = y1 + py;
        var p2 = _quadPts[2]; p2[0] = x1 - px; p2[1] = y1 - py;
        var p3 = _quadPts[3]; p3[0] = x0 - px; p3[1] = y0 - py;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_quadPts as Array<Point2D>);
    }

    private function drawFacetedBlade(dc as Dc, cx as Number, cy as Number, ang as Float,
                                      len as Float, tail as Float, hw as Float,
                                      colLight as Number, colDark as Number) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;
        var bx = cx.toFloat() - ca * tail;
        var by = cy.toFloat() - sa * tail;
        var midX = cx.toFloat() + ca * (len * 0.25);
        var midY = cy.toFloat() + sa * (len * 0.25);
        var tx = cx.toFloat() + ca * len;
        var ty = cy.toFloat() + sa * len;
        var tailHw = hw * 0.42;

        var a0 = _facetA[0]; a0[0] = bx; a0[1] = by;
        var a1 = _facetA[1]; a1[0] = bx + px * tailHw; a1[1] = by + py * tailHw;
        var a2 = _facetA[2]; a2[0] = midX + px * hw; a2[1] = midY + py * hw;
        var a3 = _facetA[3]; a3[0] = tx; a3[1] = ty;
        dc.setColor(colLight, CLEAR);
        dc.fillPolygon(_facetA as Array<Point2D>);

        var b0 = _facetB[0]; b0[0] = bx; b0[1] = by;
        var b1 = _facetB[1]; b1[0] = tx; b1[1] = ty;
        var b2 = _facetB[2]; b2[0] = midX - px * hw; b2[1] = midY - py * hw;
        var b3 = _facetB[3]; b3[0] = bx - px * tailHw; b3[1] = by - py * tailHw;
        dc.setColor(colDark, CLEAR);
        dc.fillPolygon(_facetB as Array<Point2D>);
    }

    // Razor-sharp redline-tipped motorsport sword hand with dark contrast backing & lume spine
    private function drawMotorsportHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                        len as Float, tail as Float, hw as Float,
                                        colLight as Number, colDark as Number,
                                        lumeCol as Number, tipCol as Number,
                                        s as Float, heavyHalo as Boolean) as Void {
        if (heavyHalo) {
            drawFacetedBlade(dc, cx, cy, ang, len + 2.0 * s, tail + 2.0 * s, hw + 2.0 * s, BLACK, BLACK);
        } else if (!_pureBlack) {
            drawFacetedBlade(dc, cx + (1 * s).toNumber(), cy + (2 * s).toNumber(), ang, len, tail, hw + 0.5 * s, 0x04060A, 0x04060A);
        }
        drawFacetedBlade(dc, cx, cy, ang, len, tail, hw, colLight, colDark);

        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;

        // Glowing central lume inlay
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(lumeCol, CLEAR);
        dc.drawLine((cx + ca * (len * 0.16)).toNumber(), (cy + sa * (len * 0.16)).toNumber(),
                    (cx + ca * (len * 0.72)).toNumber(), (cy + sa * (len * 0.72)).toNumber());

        // Redline razor pointer tip
        var tipBase = len * 0.80;
        var tipHw = hw * 0.34;
        var t0 = _triPts[0]; t0[0] = cx.toFloat() + ca * len; t0[1] = cy.toFloat() + sa * len;
        var t1 = _triPts[1]; t1[0] = cx.toFloat() + ca * tipBase + px * tipHw; t1[1] = cy.toFloat() + sa * tipBase + py * tipHw;
        var t2 = _triPts[2]; t2[0] = cx.toFloat() + ca * tipBase - px * tipHw; t2[1] = cy.toFloat() + sa * tipBase - py * tipHw;
        dc.setColor(tipCol, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);
    }

    // Sweeping racing chrono seconds needle with sharp motorsport triangle counterweight
    private function drawChronoSweepHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                         len as Float, tail as Float, s as Float) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;
        var tx = (cx + ca * len).toNumber();
        var ty = (cy + sa * len).toNumber();
        var bx = (cx - ca * tail).toNumber();
        var by = (cy - sa * tail).toNumber();

        if (!_pureBlack) {
            dc.setPenWidth((4 * s).toNumber() < 2 ? 2 : (4 * s).toNumber());
            dc.setColor(_accDim30, CLEAR);
            dc.drawLine(bx, by, tx, ty);
        }
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(bx, by, tx, ty);

        // Racing arrow counterweight on tail
        var cwTip = tail * 0.45;
        var cwHw = 3.6 * s;
        var t0 = _triPts[0]; t0[0] = cx.toFloat() - ca * cwTip; t0[1] = cy.toFloat() - sa * cwTip;
        var t1 = _triPts[1]; t1[0] = cx.toFloat() - ca * tail + px * cwHw; t1[1] = cy.toFloat() - sa * tail + py * cwHw;
        var t2 = _triPts[2]; t2[0] = cx.toFloat() - ca * tail - px * cwHw; t2[1] = cy.toFloat() - sa * tail - py * cwHw;
        dc.setColor(_effAcc, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);

        // Bright luminous needle tip dot
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(tx, ty, (2.2 * s).toNumber() < 2 ? 2 : (2.2 * s).toNumber());
    }

    private function drawCenterPinion(dc as Dc, cx as Number, cy as Number, capR as Number, s as Float) as Void {
        if (capR < 5) { capR = 5; }
        dc.setColor(_pureBlack ? _effSec : _bezelRimBright, CLEAR);
        dc.fillCircle(cx, cy, capR + 1);
        dc.setColor(_effAcc, CLEAR);
        dc.fillCircle(cx, cy, capR - 1);
        dc.setColor(BLACK, CLEAR);
        dc.fillCircle(cx, cy, (capR / 2) < 2 ? 2 : (capR / 2));
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(cx - (1 * s).toNumber(), cy - (1 * s).toNumber(), 1);
    }

    // ==================== ALWAYS-ON DISPLAY (Pure #000000, Burn-In Safe) ====================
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

        if (Cfg.isAnalogStyle(_style)) {
            var rDial = 136.0 * s;
            for (var i = 0; i < 12; i++) {
                var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
                var ca = Math.cos(a).toFloat();
                var sa = Math.sin(a).toFloat();
                var len = (i % 3 == 0) ? 12.0 * s : 6.0 * s;
                var isRed = (i == 0 || i == 2 || i == 3 || i == 4);
                dc.setPenWidth((i % 3 == 0) ? 2 : 1);
                dc.setColor(isRed ? _accDim55 : _mutedDim44, CLEAR);
                dc.drawLine((ax + ca * (rDial - len)).toNumber(), (ay + sa * (rDial - len)).toNumber(),
                            (ax + ca * rDial).toNumber(), (ay + sa * rDial).toNumber());
            }
            var minFrac = ct.min.toFloat() / 60.0;
            var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
            drawFacetedBlade(dc, ax, ay, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 12.0 * s, 5.0 * s, _dataDim55, _dataDim34);
            drawFacetedBlade(dc, ax, ay, minFrac * TWO_PI - HALF_PI, rDial * 0.84, 14.0 * s, 3.8 * s, _accDim55, _secDim22);
            dc.setColor(_accDim55, CLEAR);
            dc.fillCircle(ax, ay, (5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
            dc.setColor(BLACK, CLEAR);
            dc.fillCircle(ax, ay, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());

            if (_aodContent == 0) {
                var batt = System.getSystemStats().battery.toNumber();
                var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
                dc.setColor(_mutedDim44, CLEAR);
                dc.drawText(ax, ay + (164 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
            }
        } else {
            var tf = pick(_aodTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
            dc.setColor(_dataDim55, CLEAR);
            dc.drawText(ax, ay - (14 * s).toNumber(), tf, _timeStr, JUST);

            // Hairline segmented cockpit telemetry rule
            var barW = (110 * s).toNumber();
            var segW = (barW - 12) / 5;
            var bx = ax - barW / 2;
            var by = ay + (44 * s).toNumber();
            for (var z = 0; z < 5; z++) {
                dc.setColor((z == 4) ? _accDim55 : _mutedDim44, CLEAR);
                dc.fillRectangle(bx + z * (segW + 3), by, segW, 2);
            }

            if (_aodContent == 0) {
                var batt = System.getSystemStats().battery.toNumber();
                var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
                dc.setColor(_mutedDim44, CLEAR);
                dc.drawText(ax, ay + (74 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
            }
        }
    }
}
