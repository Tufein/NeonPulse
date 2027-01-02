import Toybox.Application;
import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Onyx: haute-horlogerie obsidian & black ceramic flagship watch face for Garmin fenix 8 AMOLED (454x454).
// Features 5 native on-watch styles (Tourbillon Open-Heart, Obsidian Ceramic Hybrid, Grand Complication Digital,
// Skeleton Noir, and Full AMOLED Black Tourbillon #000000), 5 native configurable complication registers
// (WatchFaceConfig API 5.1.0), 16 precious-metal/enamel accent palettes + 10 luxury data colors,
// official Hold-to-Launch via WatchFaceDelegate.onPress + Complications.exitTo,
// silky ~15 fps zero-allocation open-heart tourbillon motion, and pure #000000 burn-in-safe AOD.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67;       // ~15 fps (above Garmin's 50 ms minimum)
    private const TOURB_PERIOD_MS = 12000;     // 5 RPM tourbillon carriage rotation
    private const BALANCE_PERIOD_MS = 660;     // ~1.5 Hz sinusoidal balance wheel beat (333 ms aliased against the 67 ms frame tick)
    private const GEAR_PERIOD_MS = 28000;      // Slow stately skeleton barrel gear rotation
    private const BREATH_PERIOD_MS = 3600;
    private const SHEEN_PERIOD_MS = 6400;
    private const BAR_ANIM_MS = 650;
    private const SEC_PULSE_MS = 550;
    private const TWO_PI = 6.283185307179586;
    private const HALF_PI = 1.5707963267948966;

    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const JUST_L = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const JUST_R = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;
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

    // Native WatchFaceConfig state (style, accent, data color, 5 complication IDs)
    private var _style as Number = Cfg.DEFAULT_STYLE;
    private var _acc as Number = Cfg.DEFAULT_ACCENT;
    private var _dataCol as Number = Cfg.DEFAULT_DATA;
    private var _slotCompIds as Array<Complications.Id?>;

    // Effective resolved palette (honors companion ColorTheme override when 1..6; pure black when 7 or Style 5)
    private var _effAcc as Number = Cfg.DEFAULT_ACCENT;
    private var _effSec as Number = 0xC7D4E6;
    private var _effData as Number = Cfg.DEFAULT_DATA;
    private var _pureBlack as Boolean = false;

    // Pre-computed palette cache (zero per-frame recomputation)
    private var _accBright as Number = 0;
    private var _accDim65 as Number = 0;
    private var _accDim48 as Number = 0;
    private var _accDim28 as Number = 0;
    private var _secDim65 as Number = 0;
    private var _secDim40 as Number = 0;
    private var _secDim22 as Number = 0;
    private var _dataDim55 as Number = 0;
    private var _dataDim34 as Number = 0;
    private var _lblCol as Number = 0;
    private var _mutedDim65 as Number = 0;
    private var _mutedDim42 as Number = 0;
    private var _mutedDim24 as Number = 0;
    private var _lowDim25 as Number = 0;

    // Obsidian ceramic surface cache (never painted over canvas when _pureBlack is true)
    private var _bgRing1 as Number = 0;
    private var _bgRing2 as Number = 0;
    private var _bgRing3 as Number = 0;
    private var _bgRing4 as Number = 0;
    private var _bgRing5 as Number = 0;
    private var _rehautFill as Number = 0;
    private var _rehautRim as Number = 0;
    private var _guillocheRay as Number = 0;
    private var _guillocheRing as Number = 0;
    private var _dialPlate as Number = 0;
    private var _dialPlateInner as Number = 0;
    private var _tileFillBottom as Number = 0;
    private var _tileFillTop as Number = 0;
    private var _tileBorderOuter as Number = 0;
    private var _tileBorderInner as Number = 0;
    private var _tileSpec as Number = 0;
    private var _saphFill as Number = 0;
    private var _saphBorder as Number = 0;
    private var _bridgeMetal as Number = 0;
    private var _bridgeEdge as Number = 0;
    private var _gearMetal as Number = 0;
    private var _blackTileBorder as Number = 0;
    private var _blackTileSpec as Number = 0;

    // Phone-side Connect IQ settings cache (keys match tools/face_specs/onyx.json & properties.xml)
    private var _colorTheme as Number = Cfg.THEME_ON_WATCH;
    private var _guillocheDetail as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _tourbillonMotion as Boolean = true;
    private var _ceramicFrames as Boolean = true;
    private var _calGoal as Number = 2400;
    private var _hrMax as Number = 190;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Screen geometry & pre-allocated register buffers (SLOT_COUNT = 5)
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
    private var _secStr as String = "00";
    private var _dateText as String = "";

    // Fonts
    private var _fontW as Number = -1;
    private var _heroTimeFont as VectorFont? = null;
    private var _insetTimeFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _numeralFont as VectorFont? = null;
    private var _tileValFont as VectorFont? = null;
    private var _tileValCompactFont as VectorFont? = null;
    private var _tileLblFont as VectorFont? = null;
    private var _aodTimeFont as VectorFont? = null;

    // Reusable polygon & highlight buffers (strictly zero per-frame allocations)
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

    private var _facetA as Array<Array<Numeric>>;
    private var _facetB as Array<Array<Numeric>>;
    private var _batonPts as Array<Array<Numeric>>;
    private var _triPts as Array<Array<Numeric>>;
    private var _diamondPts as Array<Array<Numeric>>;
    private var _skelCutPts as Array<Array<Numeric>>;
    private var _highlightDrawable as TileHighlightDrawable;

    function initialize(editMode as Boolean, configId as WatchFaceConfig.Id?) {
        WatchFace.initialize();
        _editMode = editMode;
        _configId = configId;
        _animAnchorMs = System.getTimer();
        _secAnchorMs = _animAnchorMs;

        _slotCompIds = [null, null, null, null, null];
        _slotRects = [
            [0, 0, 140, 38, 19, 1],
            [0, 0,  92, 62, 16, 0],
            [0, 0,  92, 62, 16, 0],
            [0, 0,  92, 60, 18, 3],
            [0, 0,  92, 60, 18, 3]
        ];
        _slotVals = ["--", "--", "--", "--", "--"];
        _slotLbls = ["PWR", "STEPS", "HR", "TEMP", "BODY"];
        _slotFracs = [-1.0, -1.0, -1.0, -1.0, -1.0];
        _slotLowBatt = [false, false, false, false, false];
        _slotIcons = [Cfg.ICON_BATT, Cfg.ICON_STEPS, Cfg.ICON_HR, Cfg.ICON_TEMP, Cfg.ICON_BODY];
        _dispFracs = [0.0, 0.0, 0.0, 0.0, 0.0];
        _startFracs = [0.0, 0.0, 0.0, 0.0, 0.0];

        _hlRefs = [null, null, null, null, null];
        _hlRectKeys = ["", "", "", "", ""];
        _txtWCache = ["", "", "", "", "", "", "", "", "", "", "", "", "", "", ""];
        _txtWCacheFontW = [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1];
        _txtWCacheVals = [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1];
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

        _facetA = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _facetB = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _batonPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _triPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _diamondPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _skelCutPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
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

        _accBright = Cfg.lerp(_effAcc, WHITE, 0.44);
        _accDim65 = Cfg.dim(_effAcc, 0.65);
        _accDim48 = Cfg.dim(_effAcc, 0.54);
        _accDim28 = Cfg.dim(_effAcc, 0.28);

        _secDim65 = Cfg.dim(_effSec, 0.65);
        _secDim40 = Cfg.dim(_effSec, 0.40);
        _secDim22 = Cfg.dim(_effSec, 0.26);

        _dataDim55 = Cfg.dim(_effData, 0.58);
        _dataDim34 = Cfg.dim(_effData, 0.34);

        _lblCol = Cfg.lerp(Cfg.MUTED_LABEL, _effSec, 0.22);
        _mutedDim65 = Cfg.dim(_lblCol, 0.80);
        _mutedDim42 = Cfg.dim(_lblCol, 0.58);
        _mutedDim24 = Cfg.dim(_lblCol, 0.38);
        _lowDim25 = Cfg.dim(Cfg.LOW_BATT_RED, 0.25);

        // Obsidian & black ceramic haute-horlogerie surfaces (never drawn in _pureBlack mode)
        _bgRing1 = Cfg.lerp(0x040507, _effAcc, 0.02);
        _bgRing2 = Cfg.lerp(0x080A0E, _effAcc, 0.03);
        _bgRing3 = Cfg.lerp(0x0C0E14, _effAcc, 0.04);
        _bgRing4 = Cfg.lerp(0x10131A, _effAcc, 0.05);
        _bgRing5 = Cfg.lerp(0x141821, _effAcc, 0.06);

        _rehautFill = Cfg.lerp(0x111319, _effAcc, 0.05);
        _rehautRim = Cfg.lerp(0x3B3E47, _effAcc, 0.32);

        _guillocheRay = Cfg.lerp(0x1A1E27, _effAcc, 0.11);
        _guillocheRing = Cfg.lerp(0x161A22, _effSec, 0.10);

        _dialPlate = Cfg.lerp(0x0E1016, _effAcc, 0.05);
        _dialPlateInner = Cfg.lerp(0x141821, _effSec, 0.06);

        _tileFillBottom = Cfg.lerp(Cfg.CERAMIC_BG, _effAcc, 0.04);
        _tileFillTop = Cfg.lerp(Cfg.CERAMIC_TOP, _effAcc, 0.07);
        _tileBorderOuter = Cfg.lerp(0x464B58, _effAcc, 0.46);
        _tileBorderInner = Cfg.lerp(0x050609, _effAcc, 0.03);
        _tileSpec = Cfg.lerp(_effAcc, WHITE, 0.46);

        _saphFill = Cfg.lerp(0x090C12, _effSec, 0.05);
        _saphBorder = Cfg.lerp(0x3C495E, _effAcc, 0.45);

        _bridgeMetal = Cfg.lerp(0x1E222B, _effAcc, 0.12);
        _bridgeEdge = Cfg.lerp(0x4D5361, _effAcc, 0.35);
        _gearMetal = Cfg.lerp(0x282A31, _effAcc, 0.24);

        // Razor-sharp precious-metal hairlines for Full AMOLED Black (#000000 interior)
        _blackTileBorder = Cfg.lerp(Cfg.dim(_effAcc, 0.78), _effSec, 0.24);
        _blackTileSpec = Cfg.lerp(_effAcc, WHITE, 0.50);
    }

    public function refreshAppSettings() as Void {
        // RC-9: in edit mode never re-read Properties once loaded.
        if (_editMode && _appSettingsLoaded) { return; }
        var nColorTheme = Cfg.num("ColorTheme", Cfg.THEME_ON_WATCH);
        var nGuillocheDetail = Cfg.num("GuillocheDetail", 0);
        var nTimeFormat = Cfg.num("TimeFormat", 0);
        var nShowSeconds = Cfg.flag("ShowSeconds", true);
        var nShowDate = Cfg.flag("ShowDate", true);
        var nDateFormat = Cfg.num("DateFormat", 0);
        var nTourbillonMotion = Cfg.flag("TourbillonMotion", true);
        var nCeramicFrames = Cfg.flag("CeramicFrames", true);
        var nCalGoal = Cfg.num("CalGoal", 2400);
        var nHrMax = Cfg.num("HrMax", 190);
        var nAodContent = Cfg.num("AodContent", 0);
        var nBurnInShift = Cfg.flag("BurnInShift", true);
        var changed = !_appSettingsLoaded || nColorTheme != _colorTheme || nGuillocheDetail != _guillocheDetail || nTimeFormat != _timeFormat || nShowSeconds != _showSeconds || nShowDate != _showDate || nDateFormat != _dateFormat || nTourbillonMotion != _tourbillonMotion || nCeramicFrames != _ceramicFrames || nCalGoal != _calGoal || nHrMax != _hrMax || nAodContent != _aodContent || nBurnInShift != _burnInShift;
        _colorTheme = nColorTheme;
        _guillocheDetail = nGuillocheDetail;
        _timeFormat = nTimeFormat;
        _showSeconds = nShowSeconds;
        _showDate = nShowDate;
        _dateFormat = nDateFormat;
        _tourbillonMotion = nTourbillonMotion;
        _ceramicFrames = nCeramicFrames;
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
        return ((val.length() >= 5 && (isNarrow || variant == 1)) || val.length() >= 6);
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

    public function getLabelColor() as Number {
        return _lblCol;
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
        _heroTimeFont = vfont(true, 88.0, w);
        _insetTimeFont = vfont(true, 32.0, w);
        _secFont = vfont(true, 22.0, w);
        _dateFont = vfont(true, 18.0, w);
        _numeralFont = vfont(true, 23.0, w);
        _tileValFont = vfont(true, 26.0, w);
        _tileValCompactFont = vfont(true, 22.0, w);
        _tileLblFont = vfont(true, 16.0, w);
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

        var motionActive = (!_editMode && _tourbillonMotion);
        var tourbAng = motionActive
            ? (((animMs % TOURB_PERIOD_MS).toFloat() / TOURB_PERIOD_MS.toFloat()) * TWO_PI)
            : 0.52;
        var balAng = motionActive
            ? (Math.sin(((animMs % BALANCE_PERIOD_MS).toFloat() / BALANCE_PERIOD_MS.toFloat()) * TWO_PI).toFloat() * 0.65)
            : 0.30;
        var gearAng = motionActive
            ? (((animMs % GEAR_PERIOD_MS).toFloat() / GEAR_PERIOD_MS.toFloat()) * TWO_PI)
            : 0.24;

        // Always start from pure OLED black (#000000)
        dc.setColor(WHITE, BLACK);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        var baseStyle = Cfg.baseLayoutStyle(_style);
        if (baseStyle == Cfg.STYLE_CERAMIC) {
            drawStyleCeramic(dc, cx, cy, s, ct, smoothSec, breath, secPulse, sheen, tourbAng, balAng);
        } else if (baseStyle == Cfg.STYLE_GRAND_DIGITAL) {
            drawStyleGrandDigital(dc, cx, cy, s, smoothSec, breath, secPulse, sheen, tourbAng, balAng);
        } else if (baseStyle == Cfg.STYLE_SKELETON) {
            drawStyleSkeleton(dc, cx, cy, s, ct, smoothSec, breath, sheen, tourbAng, balAng, gearAng);
        } else {
            drawStyleTourbillon(dc, cx, cy, s, ct, smoothSec, breath, sheen, tourbAng, balAng);
        }
    }

    // ==================== OBSIDIAN CERAMIC BACKDROP (completely skipped in Pure AMOLED Black) ====================
    private function drawObsidianBackdrop(dc as Dc, cx as Number, cy as Number, s as Float,
                                          rOuter as Float, rInner as Float, withGuilloche as Boolean) as Void {
        if (_pureBlack) {
            return;
        }
        // Subtle 5-step satin obsidian ceramic radial tone
        dc.setColor(_bgRing1, CLEAR);
        dc.fillCircle(cx, cy, rOuter.toNumber());
        dc.setColor(_bgRing2, CLEAR);
        dc.fillCircle(cx, cy, rInner.toNumber());
        dc.setColor(_bgRing3, CLEAR);
        dc.fillCircle(cx, cy, (rInner * 0.84).toNumber());
        dc.setColor(_bgRing4, CLEAR);
        dc.fillCircle(cx, cy, (rInner * 0.64).toNumber());
        dc.setColor(_bgRing5, CLEAR);
        dc.fillCircle(cx, cy, (rInner * 0.42).toNumber());

        if (withGuilloche && _guillocheDetail == 0) {
            // Engine-turned 36-ray flinque radial guilloche
            dc.setPenWidth(1);
            dc.setColor(_guillocheRay, CLEAR);
            var gStart = 18.0 * s;
            var gEnd = rInner - 4.0 * s;
            for (var g = 0; g < 36; g++) {
                var ga = (g.toFloat() / 36.0) * TWO_PI;
                var ca = Math.cos(ga).toFloat();
                var sa = Math.sin(ga).toFloat();
                dc.drawLine((cx + ca * gStart).toNumber(), (cy + sa * gStart).toNumber(),
                            (cx + ca * gEnd).toNumber(), (cy + sa * gEnd).toNumber());
            }
            // Concentric lathe-turned guilloche circles
            dc.setColor(_guillocheRing, CLEAR);
            dc.drawCircle(cx, cy, (rInner * 0.88).toNumber());
            dc.drawCircle(cx, cy, (rInner * 0.72).toNumber());
            dc.drawCircle(cx, cy, (rInner * 0.54).toNumber());
            dc.drawCircle(cx, cy, (rInner * 0.36).toNumber());
        }
    }

    // ==================== STYLE 1 & 5: TOURBILLON OPEN-HEART (+ AMOLED BLACK TOURBILLON) ====================
    private function drawStyleTourbillon(dc as Dc, cx as Number, cy as Number, s as Float,
                                         ct as System.ClockTime, smoothSec as Float,
                                         breath as Float, sheen as Float,
                                         tourbAng as Float, balAng as Float) as Void {
        var rOut = 223.0 * s;
        var rIn = 196.0 * s;

        if (!_pureBlack) {
            // Bevelled obsidian ceramic rehaut ring + engine-turned inner dial
            dc.setColor(_rehautFill, CLEAR);
            dc.fillCircle(cx, cy, rOut.toNumber());
            drawObsidianBackdrop(dc, cx, cy, s, rIn, rIn - 2.0 * s, true);

            // Outer chamfered ceramic bezel + inner rehaut step + gliding specular sheen
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_rehautRim, CLEAR);
            dc.drawCircle(cx, cy, rOut.toNumber());
            dc.setPenWidth(1);
            dc.setColor(_tileBorderOuter, CLEAR);
            dc.drawCircle(cx, cy, rIn.toNumber());
            dc.setColor(_tileBorderInner, CLEAR);
            dc.drawCircle(cx, cy, (rIn - 2.0 * s).toNumber());

            if (!_editMode) {
                var sheenDeg = (132.0 - sheen * 84.0).toNumber();
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_tileSpec, CLEAR);
                dc.drawArc(cx, cy, rOut.toNumber(), Graphics.ARC_CLOCKWISE, sheenDeg + 16, sheenDeg - 16);
            }
        } else {
            // Full AMOLED Black Tourbillon: ZERO background fill, razor-sharp precious-metal hairlines on #000000
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_blackTileBorder, CLEAR);
            dc.drawCircle(cx, cy, rOut.toNumber());
            dc.setPenWidth(1);
            dc.setColor(_accDim28, CLEAR);
            dc.drawCircle(cx, cy, rIn.toNumber());
        }

        // 60 engraved railway ticks + 12 applied lumed baton indices (double gold baton at 12)
        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            if (i % 5 == 0) {
                var isCard = (i % 15 == 0);
                if (i == 0) {
                    var c12 = Cfg.lerp(_effAcc, WHITE, 0.25 * breath);
                    drawRadialBaton(dc, cx, cy, a - 0.022, rOut - 22.0 * s, rOut - 4.0 * s, 2.2 * s, c12);
                    drawRadialBaton(dc, cx, cy, a + 0.022, rOut - 22.0 * s, rOut - 4.0 * s, 2.2 * s, c12);
                    drawRadialBaton(dc, cx, cy, a - 0.022, rOut - 19.0 * s, rOut - 7.0 * s, 0.9 * s, WHITE);
                    drawRadialBaton(dc, cx, cy, a + 0.022, rOut - 19.0 * s, rOut - 7.0 * s, 0.9 * s, WHITE);
                } else {
                    var len = isCard ? 21.0 * s : 15.0 * s;
                    var hw = isCard ? 2.8 * s : 2.0 * s;
                    var col = isCard ? _effAcc : _effData;
                    drawRadialBaton(dc, cx, cy, a, rOut - len, rOut - 4.0 * s, hw, col);
                    // Central luminous inlay inside each applied baton
                    drawRadialBaton(dc, cx, cy, a, rOut - len + 2.5 * s, rOut - 7.0 * s, isCard ? 1.2 * s : 0.9 * s, isCard ? WHITE : _effSec);
                }
            } else {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim42, CLEAR);
                dc.drawLine((cx + ca * (rOut - 8.0 * s)).toNumber(), (cy + sa * (rOut - 8.0 * s)).toNumber(),
                            (cx + ca * (rOut - 2.0 * s)).toNumber(), (cy + sa * (rOut - 2.0 * s)).toNumber());
            }
        }

        // Framed luxury date cartouche cleanly tucked below Top Crown (Slot 1)
        if (_showDate) {
            drawDateCartouche(dc, cx, (124 * s).toNumber(), (126 * s).toNumber(), (26 * s).toNumber(), s);
        }

        // 5 bevelled ceramic complication registers (drawn beneath hands)
        drawAllTiles(dc, s);

        // Living open-heart tourbillon aperture at 6 o'clock (cx, 328*s, r=46*s)
        drawTourbillon(dc, cx, (328 * s).toNumber(), 46.0 * s, s, tourbAng, balAng, true);

        // Sculpted lumed cathedral/dauphine hands + Breguet crescent seconds needle
        var secFrac = smoothSec / 60.0;
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawCathedralHand(dc, cx, cy, hrFrac * TWO_PI - HALF_PI, 114.0 * s, 22.0 * s, 7.2 * s,
                          _effData, Cfg.dim(_effData, 0.50), _effAcc, s, true, true);
        drawCathedralHand(dc, cx, cy, minFrac * TWO_PI - HALF_PI, 172.0 * s, 26.0 * s, 5.4 * s,
                          WHITE, Cfg.lerp(_effSec, WHITE, 0.28), _effAcc, s, true, false);

        if (_showSeconds) {
            drawBreguetSecondHand(dc, cx, cy, secFrac * TWO_PI - HALF_PI, 192.0 * s, 34.0 * s, s);
        }

        drawCenterPinion(dc, cx, cy, (8 * s).toNumber(), s, true);
    }

    // ==================== STYLE 2: OBSIDIAN CERAMIC HYBRID ====================
    private function drawStyleCeramic(dc as Dc, cx as Number, cy as Number, s as Float,
                                      ct as System.ClockTime, smoothSec as Float,
                                      breath as Float, secPulse as Float, sheen as Float,
                                      tourbAng as Float, balAng as Float) as Void {
        drawObsidianBackdrop(dc, cx, cy, s, 223.0 * s, 213.0 * s, false);
        drawOrbitalChapterRing(dc, cx, cy, s, smoothSec, breath, true);

        // Refined date eyebrow between Slot 1 (34..70) and analog sub-dial (96..252)
        if (_showDate) {
            drawDateEyebrow(dc, cx, (83 * s).toNumber(), s);
        }

        // 5 bevelled obsidian-ceramic complication cards
        drawAllTiles(dc, s);

        // Sculpted recessed circular guilloche analog sub-dial at upper-center (cx, 174*s, r=78*s)
        var dcy = (174 * s).toNumber();
        var rDial = 78.0 * s;

        if (_pureBlack) {
            dc.setColor(BLACK, CLEAR);
            dc.fillCircle(cx, dcy, rDial.toNumber());
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_blackTileBorder, CLEAR);
            dc.drawCircle(cx, dcy, rDial.toNumber());
            dc.setPenWidth(1);
            dc.setColor(_accDim28, CLEAR);
            dc.drawCircle(cx, dcy, (rDial - 4.0 * s).toNumber());
        } else {
            dc.setColor(0x030406, CLEAR);
            dc.fillCircle(cx, dcy, (rDial + 4.0 * s).toNumber());
            dc.setColor(_dialPlate, CLEAR);
            dc.fillCircle(cx, dcy, rDial.toNumber());
            dc.setColor(_dialPlateInner, CLEAR);
            dc.fillCircle(cx, dcy, (rDial * 0.72).toNumber());

            if (_guillocheDetail == 0) {
                dc.setPenWidth(1);
                dc.setColor(_guillocheRay, CLEAR);
                for (var g = 0; g < 24; g++) {
                    var ga = (g.toFloat() / 24.0) * TWO_PI;
                    var gca = Math.cos(ga).toFloat();
                    var gsa = Math.sin(ga).toFloat();
                    dc.drawLine((cx + gca * 12.0 * s).toNumber(), (dcy + gsa * 12.0 * s).toNumber(),
                                (cx + gca * (rDial - 6.0 * s)).toNumber(), (dcy + gsa * (rDial - 6.0 * s)).toNumber());
                }
                dc.setColor(_guillocheRing, CLEAR);
                dc.drawCircle(cx, dcy, (rDial * 0.78).toNumber());
                dc.drawCircle(cx, dcy, (rDial * 0.48).toNumber());
            }

            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_tileBorderOuter, CLEAR);
            dc.drawCircle(cx, dcy, rDial.toNumber());
            dc.setPenWidth(1);
            dc.setColor(_tileBorderInner, CLEAR);
            dc.drawCircle(cx, dcy, (rDial - 2.0 * s).toNumber());

            if (!_editMode) {
                var sheenDeg = (128.0 - sheen * 76.0).toNumber();
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_tileSpec, CLEAR);
                dc.drawArc(cx, dcy, rDial.toNumber(), Graphics.ARC_CLOCKWISE, sheenDeg + 16, sheenDeg - 16);
            }
        }

        // Sub-dial indices (12 double baton + 11 batons + minute ticks)
        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            if (i % 5 == 0) {
                var isCard = (i % 15 == 0);
                if (i == 0) {
                    var c12 = Cfg.lerp(_effAcc, WHITE, 0.25 * breath);
                    drawRadialBaton(dc, cx, dcy, a - 0.036, rDial - 12.0 * s, rDial - 3.0 * s, 1.4 * s, c12);
                    drawRadialBaton(dc, cx, dcy, a + 0.036, rDial - 12.0 * s, rDial - 3.0 * s, 1.4 * s, c12);
                } else if (i != 30) {
                    // Leave 6 o'clock clear for compact live balance wheel aperture
                    drawRadialBaton(dc, cx, dcy, a, isCard ? (rDial - 11.5 * s) : (rDial - 8.0 * s),
                                    rDial - 3.0 * s, isCard ? 2.0 * s : 1.2 * s, isCard ? _effAcc : _effData);
                }
            } else if (!_pureBlack || (i % 2 == 0)) {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim24, CLEAR);
                dc.drawLine((cx + ca * (rDial - 5.2 * s)).toNumber(), (dcy + sa * (rDial - 5.2 * s)).toNumber(),
                            (cx + ca * (rDial - 2.0 * s)).toNumber(), (dcy + sa * (rDial - 2.0 * s)).toNumber());
            }
        }

        // Compact live open-heart balance wheel at 6 o'clock inside the sub-dial
        drawTourbillon(dc, cx, (218 * s).toNumber(), 21.0 * s, s, tourbAng, balAng, false);

        // Faceted dauphine hands + sweeping seconds inside sub-dial
        var secFrac = smoothSec / 60.0;
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawCathedralHand(dc, cx, dcy, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 12.0 * s, 5.2 * s,
                          _effData, Cfg.dim(_effData, 0.50), _effAcc, s, false, false);
        drawCathedralHand(dc, cx, dcy, minFrac * TWO_PI - HALF_PI, rDial * 0.80, 14.0 * s, 3.8 * s,
                          WHITE, Cfg.lerp(_effSec, WHITE, 0.30), _effAcc, s, false, false);
        if (_showSeconds) {
            drawBreguetSecondHand(dc, cx, dcy, secFrac * TWO_PI - HALF_PI, rDial * 0.85, 18.0 * s, s);
        }
        drawCenterPinion(dc, cx, dcy, (6 * s).toNumber(), s, false);

        // Crisp framed digital time aperture directly beneath the sub-dial (cx, 286*s)
        var apY = (286 * s).toNumber();
        var apW = (172 * s).toNumber();
        var apH = (46 * s).toNumber();
        var apX = cx - apW / 2;
        var apTop = apY - apH / 2;
        var apRad = (14 * s).toNumber();

        if (_pureBlack) {
            dc.setColor(BLACK, CLEAR);
            dc.fillRoundedRectangle(apX, apTop, apW, apH, apRad);
            dc.setPenWidth(1);
            dc.setColor(_blackTileBorder, CLEAR);
            dc.drawRoundedRectangle(apX, apTop, apW, apH, apRad);
            dc.setColor(_blackTileSpec, CLEAR);
            dc.drawLine(apX + apRad, apTop, apX + apW - apRad, apTop);
        } else {
            dc.setColor(0x030406, CLEAR);
            dc.fillRoundedRectangle(apX - 1, apTop - 1, apW + 2, apH + 2, apRad + 1);
            dc.setColor(_tileFillBottom, CLEAR);
            dc.fillRoundedRectangle(apX, apTop, apW, apH, apRad);
            dc.setColor(_tileFillTop, CLEAR);
            dc.fillRoundedRectangle(apX + 2, apTop + 2, apW - 4, (apH * 42) / 100, (apRad > 2) ? (apRad - 2) : apRad);
            dc.setPenWidth(1);
            dc.setColor(_tileBorderOuter, CLEAR);
            dc.drawRoundedRectangle(apX, apTop, apW, apH, apRad);
            dc.setColor(_tileSpec, CLEAR);
            dc.drawLine(apX + apRad, apTop + 1, apX + apW - apRad, apTop + 1);
        }

        if (_showSeconds) {
            var timeCx = cx - (22 * s).toNumber();
            var secCx = cx + (52 * s).toNumber();
            var divX = cx + (26 * s).toNumber();
            dc.setColor(_effData, CLEAR);
            dc.drawText(timeCx, apY, pick(_insetTimeFont, Graphics.FONT_MEDIUM), _timeStr, JUST);
            dc.setPenWidth(1);
            dc.setColor(_accDim48, CLEAR);
            dc.drawLine(divX, apTop + (10 * s).toNumber(), divX, apTop + apH - (10 * s).toNumber());
            dc.setColor(Cfg.lerp(_effAcc, _accBright, 0.35 * secPulse), CLEAR);
            dc.drawText(secCx, apY, pick(_secFont, Graphics.FONT_XTINY), _secStr, JUST);
        } else {
            dc.setColor(_effData, CLEAR);
            dc.drawText(cx, apY, pick(_insetTimeFont, Graphics.FONT_MEDIUM), _timeStr, JUST);
        }
    }

    // ==================== STYLE 3: GRAND COMPLICATION DIGITAL ====================
    private function drawStyleGrandDigital(dc as Dc, cx as Number, cy as Number, s as Float,
                                           smoothSec as Float, breath as Float, secPulse as Float,
                                           sheen as Float, tourbAng as Float, balAng as Float) as Void {
        drawObsidianBackdrop(dc, cx, cy, s, 223.0 * s, 213.0 * s, false);
        drawOrbitalChapterRing(dc, cx, cy, s, smoothSec, breath, false);

        // Framed luxury date cartouche below Slot 1 (40..78)
        if (_showDate) {
            drawDateCartouche(dc, cx, (99 * s).toNumber(), (132 * s).toNumber(), (26 * s).toNumber(), s);
        }

        // Symmetrical haute-horlogerie left medallion: live animated mini tourbillon escapement (82, 166, r=24)
        var midY = (166 * s).toNumber();
        drawTourbillon(dc, (82 * s).toNumber(), midY, 24.0 * s, s, tourbAng, balAng, false);

        // Symmetrical right medallion: circular ceramic seconds counter with 60s gold sweep ring (372, 166, r=24)
        if (_showSeconds) {
            var sx = (372 * s).toNumber();
            var sr = (24 * s).toNumber();
            if (_pureBlack) {
                dc.setColor(BLACK, CLEAR);
                dc.fillCircle(sx, midY, sr);
                dc.setPenWidth(1);
                dc.setColor(_blackTileBorder, CLEAR);
                dc.drawCircle(sx, midY, sr);
            } else {
                dc.setColor(0x030406, CLEAR);
                dc.fillCircle(sx, midY, sr + 2);
                dc.setColor(_tileFillBottom, CLEAR);
                dc.fillCircle(sx, midY, sr);
                dc.setPenWidth(1);
                dc.setColor(_tileBorderOuter, CLEAR);
                dc.drawCircle(sx, midY, sr);
            }
            // Live sweeping 60-second gold bezel arc around seconds medallion
            var sweepDeg = ((smoothSec / 60.0) * 360.0).toNumber();
            if (sweepDeg >= 3) {
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_effAcc, CLEAR);
                dc.drawArc(sx, midY, sr - 2, Graphics.ARC_CLOCKWISE, 90, 90 - sweepDeg);
            }
            dc.setColor(Cfg.lerp(_effAcc, _accBright, 0.35 * secPulse), CLEAR);
            dc.drawText(sx, midY, pick(_secFont, Graphics.FONT_XTINY), _secStr, JUST);
        }

        // Monumental precision-spaced digital time HH:MM centered between the medallions
        var hf = pick(_heroTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var timeWs = timeTextWidths(dc, hf, 1);
        var hhW = timeWs[0];
        var mmW = timeWs[1];
        var colonGap = (20 * s).toNumber();
        var totalW = hhW + colonGap + mmW;
        var startX = cx - totalW / 2;
        var mmCx = startX + hhW + colonGap + mmW / 2;

        if (!_pureBlack) {
            dc.setColor(_accDim28, CLEAR);
            dc.drawText(mmCx, midY + (2 * s).toNumber(), hf, _mmStr, JUST);
        }
        dc.setColor(_effData, CLEAR);
        dc.drawText(startX + hhW / 2, midY, hf, _hhStr, JUST);
        dc.setColor(_effAcc, CLEAR);
        dc.drawText(mmCx, midY, hf, _mmStr, JUST);

        // Twin luxury diamond colon pips
        var colX = startX + hhW + colonGap / 2;
        var pipCol = Cfg.lerp(_effAcc, _accBright, 0.30 + 0.70 * breath);
        drawDiamond(dc, colX, midY - (15 * s).toNumber(), 3.8 * s, pipCol);
        drawDiamond(dc, colX, midY + (14 * s).toNumber(), 3.8 * s, pipCol);

        // Brushed gold horizon divider rule with center hallmark diamond & gliding specular bead
        var ruleY = (220 * s).toNumber();
        var span = (154 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_mutedDim24, CLEAR);
        dc.drawLine(cx - span, ruleY, cx + span, ruleY);
        dc.setColor(_accDim48, CLEAR);
        dc.drawLine(cx - span, ruleY - (3 * s).toNumber(), cx - span, ruleY + (3 * s).toNumber());
        dc.drawLine(cx + span, ruleY - (3 * s).toNumber(), cx + span, ruleY + (3 * s).toNumber());

        var pHalf = ((42.0 + 18.0 * breath + 10.0 * secPulse) * s).toNumber();
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_effSec, CLEAR);
        dc.drawLine(cx - pHalf, ruleY, cx + pHalf, ruleY);
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(cx - (pHalf * 62) / 100, ruleY, cx + (pHalf * 62) / 100, ruleY);
        drawDiamond(dc, cx, ruleY, 3.6 * s, _accBright);

        if (!_editMode) {
            var shPos = (cx - pHalf) + ((2 * pHalf).toFloat() * sheen).toNumber();
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(shPos, ruleY, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        }

        // 5 symmetrical recessed ceramic registers (Top Crown + 2x2 grid)
        drawAllTiles(dc, s);
    }

    // ==================== STYLE 4: SKELETON NOIR ====================
    private function drawStyleSkeleton(dc as Dc, cx as Number, cy as Number, s as Float,
                                       ct as System.ClockTime, smoothSec as Float,
                                       breath as Float, sheen as Float,
                                       tourbAng as Float, balAng as Float, gearAng as Float) as Void {
        var rOut = 223.0 * s;
        var rTrack = 211.0 * s;

        if (!_pureBlack) {
            // Smoked openworked caseback cavity
            dc.setColor(_bgRing1, CLEAR);
            dc.fillCircle(cx, cy, rOut.toNumber());
            dc.setColor(0x05070B, CLEAR);
            dc.fillCircle(cx, cy, rTrack.toNumber());
        }

        // Exposed animated mechanical gear train in background
        drawMechanicalGear(dc, cx, cy, 122.0 * s, 24, 5, gearAng, _pureBlack ? _accDim28 : _gearMetal, s);
        drawMechanicalGear(dc, (156 * s).toNumber(), (154 * s).toNumber(), 42.0 * s, 12, 4, -gearAng * 2.2, _pureBlack ? _secDim40 : _bridgeEdge, s);
        drawMechanicalGear(dc, (298 * s).toNumber(), (292 * s).toNumber(), 38.0 * s, 12, 4, gearAng * 2.6, _pureBlack ? _accDim48 : _gearMetal, s);

        // Architectural openworked smoked-obsidian movement X-bridges + blued screws
        drawSkeletonBridges(dc, cx, cy, s, rTrack);

        // Exposed 6 o'clock skeleton escapement & ruby balance wheel
        drawTourbillon(dc, cx, (326 * s).toNumber(), 36.0 * s, s, tourbAng, balAng, true);

        // Floating lumed outer chapter ring with 12 / 3 / 6 / 9 indices + 8 applied batons
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_pureBlack ? _blackTileBorder : _rehautRim, CLEAR);
        dc.drawCircle(cx, cy, rOut.toNumber());
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _accDim28 : _saphBorder, CLEAR);
        dc.drawCircle(cx, cy, rTrack.toNumber());

        if (!_pureBlack) {
            if (!_editMode) {
                var sheenDeg = (135.0 - sheen * 90.0).toNumber();
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_tileSpec, CLEAR);
                dc.drawArc(cx, cy, rOut.toNumber(), Graphics.ARC_CLOCKWISE, sheenDeg + 14, sheenDeg - 14);
            }
        }

        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            if (i % 5 == 0) {
                if (i % 15 != 0) {
                    drawRadialBaton(dc, cx, cy, a, rTrack - 8.0 * s, rOut - 3.0 * s, 1.8 * s, _effData);
                    drawRadialBaton(dc, cx, cy, a, rTrack - 6.0 * s, rOut - 6.0 * s, 0.9 * s, _effAcc);
                } else {
                    drawRadialBaton(dc, cx, cy, a, rTrack + 1.0 * s, rOut - 2.0 * s, 2.0 * s, _effAcc);
                }
            } else {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim42, CLEAR);
                dc.drawLine((cx + ca * (rOut - 7.0 * s)).toNumber(), (cy + sa * (rOut - 7.0 * s)).toNumber(),
                            (cx + ca * (rOut - 2.0 * s)).toNumber(), (cy + sa * (rOut - 2.0 * s)).toNumber());
            }
        }

        // Floating lumed 12 / 3 / 6 / 9 chapter numerals at r = 194*s
        var nf = pick(_numeralFont, Graphics.FONT_SMALL);
        var rNum = 194.0 * s;
        dc.setColor(Cfg.lerp(_effAcc, WHITE, 0.25 * breath), CLEAR);
        dc.drawText(cx, (cy - rNum).toNumber(), nf, "12", JUST);
        dc.setColor(_effData, CLEAR);
        dc.drawText((cx + rNum).toNumber(), cy, nf, "3", JUST);
        dc.drawText(cx, (cy + rNum).toNumber(), nf, "6", JUST);
        dc.drawText((cx - rNum).toNumber(), cy, nf, "9", JUST);

        if (_showDate) {
            drawDateEyebrow(dc, cx, (118 * s).toNumber(), s);
        }

        // 5 sapphire-edged floating complication registers
        drawAllTiles(dc, s);

        // Open-worked skeletonized hands (hollow frame + lumed spear tips) + Breguet seconds
        var secFrac = smoothSec / 60.0;
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawSkeletonHand(dc, cx, cy, hrFrac * TWO_PI - HALF_PI, 114.0 * s, 22.0 * s, 7.6 * s,
                         _effData, _effAcc, s);
        drawSkeletonHand(dc, cx, cy, minFrac * TWO_PI - HALF_PI, 170.0 * s, 26.0 * s, 5.8 * s,
                         WHITE, _effAcc, s);

        if (_showSeconds) {
            drawBreguetSecondHand(dc, cx, cy, secFrac * TWO_PI - HALF_PI, 190.0 * s, 32.0 * s, s);
        }

        drawCenterPinion(dc, cx, cy, (8 * s).toNumber(), s, true);
    }

    // ==================== HAUTE-HORLOGERIE TOURBILLON & SKELETON PRIMITIVES ====================
    private function drawTourbillon(dc as Dc, tx as Number, ty as Number, r as Float, s as Float,
                                    tourbAng as Float, balAng as Float, detailed as Boolean) as Void {
        var rInt = r.toNumber();
        if (rInt < 12) { return; }

        // 1. Recessed sapphire cavity & stepped precious-metal bezel
        if (_pureBlack) {
            dc.setColor(BLACK, CLEAR);
            dc.fillCircle(tx, ty, rInt);
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_blackTileBorder, CLEAR);
            dc.drawCircle(tx, ty, rInt);
            dc.setPenWidth(1);
            dc.setColor(_accDim48, CLEAR);
            dc.drawCircle(tx, ty, (r - 3.0 * s).toNumber());
        } else {
            dc.setColor(0x020305, CLEAR);
            dc.fillCircle(tx, ty, rInt + (3 * s).toNumber());
            dc.setColor(0x05070B, CLEAR);
            dc.fillCircle(tx, ty, rInt);
            dc.setPenWidth(1);
            dc.setColor(0x0D1118, CLEAR);
            dc.drawCircle(tx, ty, (r * 0.86).toNumber());

            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_rehautRim, CLEAR);
            dc.drawCircle(tx, ty, rInt);
            dc.setPenWidth(1);
            dc.setColor(_effAcc, CLEAR);
            dc.drawCircle(tx, ty, (r - 2.0 * s).toNumber());
            dc.setColor(_tileSpec, CLEAR);
            dc.drawArc(tx, ty, rInt, Graphics.ARC_CLOCKWISE, 140, 40);
        }

        // 2. Toothed escapement gear ring inside well (for large tourbillons)
        if (detailed && r >= 30.0 * s) {
            var rGear = r * 0.78;
            var gearCol = _pureBlack ? _accDim28 : _gearMetal;
            dc.setPenWidth(1);
            dc.setColor(gearCol, CLEAR);
            dc.drawCircle(tx, ty, rGear.toNumber());
            var gBase = -tourbAng * 1.5;
            for (var t = 0; t < 12; t++) {
                var ta = gBase + (t.toFloat() / 12.0) * TWO_PI;
                var ct = Math.cos(ta).toFloat();
                var st = Math.sin(ta).toFloat();
                dc.drawLine((tx + ct * (rGear - 2.5 * s)).toNumber(), (ty + st * (rGear - 2.5 * s)).toNumber(),
                            (tx + ct * (rGear + 2.8 * s)).toNumber(), (ty + st * (rGear + 2.8 * s)).toNumber());
            }
        }

        // 3. Oscillating hairspring balance wheel (~3 Hz sinusoidal beat)
        var rBal = r * 0.62;
        var bca = Math.cos(balAng).toFloat();
        var bsa = Math.sin(balAng).toFloat();

        dc.setPenWidth((detailed && r >= 30.0 * s) ? ((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber()) : 1);
        dc.setColor(_effAcc, CLEAR);
        dc.drawCircle(tx, ty, rBal.toNumber());

        // Balance cross-spokes oscillating with balAng
        dc.setPenWidth(1);
        dc.setColor(_accBright, CLEAR);
        dc.drawLine((tx - bca * rBal).toNumber(), (ty - bsa * rBal).toNumber(),
                    (tx + bca * rBal).toNumber(), (ty + bsa * rBal).toNumber());

        // 4 gold rim poise weights oscillating visibly along balance wheel
        var poiseR = (detailed && r >= 30.0 * s) ? ((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber()) : 1;
        dc.setColor(_accBright, CLEAR);
        for (var p = 0; p < 4; p++) {
            var pa = balAng + (p.toFloat() * HALF_PI);
            dc.fillCircle((tx + Math.cos(pa).toFloat() * rBal).toNumber(),
                          (ty + Math.sin(pa).toFloat() * rBal).toNumber(), poiseR);
        }

        // Blued-steel concentric hairspring coil
        var rCoil = (r * 0.34).toNumber();
        if (rCoil >= 5) {
            dc.setPenWidth(1);
            dc.setColor(Cfg.BLUED_STEEL, CLEAR);
            var coilStart = (balAng * 57.3).toNumber();
            dc.drawArc(tx, ty, rCoil, Graphics.ARC_COUNTER_CLOCKWISE, coilStart, coilStart + 250);
            if (rCoil >= 10) {
                dc.drawArc(tx, ty, rCoil - (3 * s).toNumber(), Graphics.ARC_COUNTER_CLOCKWISE, coilStart + 60, coilStart + 290);
            }
        }

        // 4. Rotating 3-arm tourbillon carriage & outer cage ring
        var rCage = r * 0.84;
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _effSec : _bridgeEdge, CLEAR);
        dc.drawCircle(tx, ty, rCage.toNumber());
        for (var k = 0; k < 3; k++) {
            var ka = tourbAng + (k.toFloat() * TWO_PI / 3.0);
            var kca = Math.cos(ka).toFloat();
            var ksa = Math.sin(ka).toFloat();
            var ex = (tx + kca * rCage).toNumber();
            var ey = (ty + ksa * rCage).toNumber();
            dc.setPenWidth((detailed && r >= 30.0 * s) ? ((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber()) : 1);
            dc.setColor(_effSec, CLEAR);
            dc.drawLine(tx, ty, ex, ey);
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(ex, ey, (detailed && r >= 30.0 * s) ? 2 : 1);
        }

        // 5. Horizontal tourbillon bridge & blued-steel watchmaker screws
        var brSpan = (r * 0.92).toNumber();
        var brH = (detailed && r >= 30.0 * s) ? (4 * s).toNumber() : (2 * s).toNumber();
        if (brH < 2) { brH = 2; }
        dc.setColor(_pureBlack ? BLACK : 0x05070B, CLEAR);
        dc.fillRectangle(tx - brSpan, ty - brH / 2 - 1, brSpan * 2, brH + 2);
        dc.setColor(_pureBlack ? _accDim48 : _bridgeMetal, CLEAR);
        dc.fillRectangle(tx - brSpan, ty - brH / 2, brSpan * 2, brH);
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _effAcc : _tileSpec, CLEAR);
        dc.drawLine(tx - brSpan + 2, ty - brH / 2, tx + brSpan - 2, ty - brH / 2);

        if (r >= 22.0 * s) {
            var screwOff = (r * 0.78).toNumber();
            var screwR = (r >= 34.0 * s) ? ((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber()) : 2;
            drawBluedScrew(dc, tx - screwOff, ty, screwR);
            drawBluedScrew(dc, tx + screwOff, ty, screwR);
        }

        // 6. Pigeon-blood ruby center jewel in gold chaton setting
        var jR = (r >= 34.0 * s) ? ((6 * s).toNumber() < 4 ? 4 : (6 * s).toNumber()) : ((4 * s).toNumber() < 3 ? 3 : (4 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        dc.fillCircle(tx, ty, jR + 1);
        dc.setColor(Cfg.RUBY_DEEP, CLEAR);
        dc.fillCircle(tx, ty, jR - 1);
        dc.setColor(Cfg.RUBY_BRIGHT, CLEAR);
        dc.fillCircle(tx, ty, (jR > 3) ? (jR - 2) : 2);
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(tx - 1, ty - 1, 1);
    }

    private function drawBluedScrew(dc as Dc, sx as Number, sy as Number, sr as Number) as Void {
        dc.setColor(Cfg.BLUED_STEEL, CLEAR);
        dc.fillCircle(sx, sy, sr);
        dc.setPenWidth(1);
        dc.setColor(0x132B5E, CLEAR);
        dc.drawLine(sx - sr + 1, sy, sx + sr - 1, sy);
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(sx - 1, sy - 1, 1);
    }

    private function drawMechanicalGear(dc as Dc, gx as Number, gy as Number, r as Float,
                                        teeth as Number, spokes as Number, ang as Float,
                                        col as Number, s as Float) as Void {
        var rOut = r;
        var rIn = r * 0.80;
        var toothLen = (r >= 80.0 * s) ? (5.5 * s) : (3.5 * s);
        dc.setPenWidth((r >= 80.0 * s) ? ((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber()) : 1);
        dc.setColor(col, CLEAR);
        dc.drawCircle(gx, gy, rOut.toNumber());
        dc.setPenWidth(1);
        dc.drawCircle(gx, gy, rIn.toNumber());

        // Gear teeth
        for (var t = 0; t < teeth; t++) {
            var ta = ang + (t.toFloat() / teeth.toFloat()) * TWO_PI;
            var ca = Math.cos(ta).toFloat();
            var sa = Math.sin(ta).toFloat();
            dc.drawLine((gx + ca * rOut).toNumber(), (gy + sa * rOut).toNumber(),
                        (gx + ca * (rOut + toothLen)).toNumber(), (gy + sa * (rOut + toothLen)).toNumber());
        }
        // Spokes
        var rHub = r * 0.22;
        dc.drawCircle(gx, gy, rHub.toNumber());
        for (var sp = 0; sp < spokes; sp++) {
            var spa = ang + (sp.toFloat() / spokes.toFloat()) * TWO_PI;
            var ca = Math.cos(spa).toFloat();
            var sa = Math.sin(spa).toFloat();
            dc.drawLine((gx + ca * rHub).toNumber(), (gy + sa * rHub).toNumber(),
                        (gx + ca * rIn).toNumber(), (gy + sa * rIn).toNumber());
        }
    }

    private function drawSkeletonBridges(dc as Dc, cx as Number, cy as Number, s as Float, rLimit as Float) as Void {
        // Four structural openworked diagonal movement bridges + blued lug screws
        var bridgeCol = _pureBlack ? _accDim28 : _bridgeMetal;
        var edgeCol = _pureBlack ? _blackTileBorder : _bridgeEdge;
        var bW = (8 * s).toNumber();
        if (bW < 4) { bW = 4; }
        var angles = [0.68, 2.46, 3.82, 5.60];
        for (var i = 0; i < 4; i++) {
            var a = angles[i] as Float;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            var x0 = (cx + ca * 18.0 * s).toNumber();
            var y0 = (cy + sa * 18.0 * s).toNumber();
            var x1 = (cx + ca * (rLimit - 8.0 * s)).toNumber();
            var y1 = (cy + sa * (rLimit - 8.0 * s)).toNumber();

            dc.setPenWidth(bW);
            dc.setColor(bridgeCol, CLEAR);
            dc.drawLine(x0, y0, x1, y1);
            dc.setPenWidth(1);
            dc.setColor(edgeCol, CLEAR);
            dc.drawLine(x0, y0, x1, y1);

            // Blued-steel bridge anchor screw near mid-span
            var sx = (cx + ca * (rLimit * 0.62)).toNumber();
            var sy = (cy + sa * (rLimit * 0.62)).toNumber();
            drawBluedScrew(dc, sx, sy, (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        }
        // Central smoked bridge medallion around pinion
        if (!_pureBlack) {
            dc.setColor(_bridgeMetal, CLEAR);
            dc.fillCircle(cx, cy, (22 * s).toNumber());
            dc.setPenWidth(1);
            dc.setColor(_bridgeEdge, CLEAR);
            dc.drawCircle(cx, cy, (22 * s).toNumber());
        } else {
            dc.setPenWidth(1);
            dc.setColor(_blackTileBorder, CLEAR);
            dc.drawCircle(cx, cy, (20 * s).toNumber());
        }
    }

    // ==================== SHARED LUXURY CHAPTER RING & DATE PRIMITIVES ====================
    private function drawDateEyebrow(dc as Dc, cx as Number, y as Number, s as Float) as Void {
        var df = pick(_dateFont, Graphics.FONT_XTINY);
        dc.setColor(_pureBlack ? _effData : _lblCol, CLEAR);
        dc.drawText(cx, y, df, _dateText, JUST);
        var tw = dateTextWidth(dc, df);
        var gap = (10 * s).toNumber();
        var dash = (14 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_accDim48, CLEAR);
        dc.drawLine(cx - tw / 2 - gap - dash, y, cx - tw / 2 - gap, y);
        dc.drawLine(cx + tw / 2 + gap, y, cx + tw / 2 + gap + dash, y);
    }

    private function drawDateCartouche(dc as Dc, cx as Number, y as Number, w as Number, h as Number, s as Float) as Void {
        var rad = (7 * s).toNumber();
        var x = cx - w / 2;
        var top = y - h / 2;
        if (_pureBlack) {
            dc.setColor(BLACK, CLEAR);
            dc.fillRoundedRectangle(x, top, w, h, rad);
            dc.setPenWidth(1);
            dc.setColor(_blackTileBorder, CLEAR);
            dc.drawRoundedRectangle(x, top, w, h, rad);
        } else {
            dc.setColor(_tileFillBottom, CLEAR);
            dc.fillRoundedRectangle(x, top, w, h, rad);
            dc.setPenWidth(1);
            dc.setColor(_tileBorderOuter, CLEAR);
            dc.drawRoundedRectangle(x, top, w, h, rad);
            dc.setColor(_tileSpec, CLEAR);
            dc.drawLine(x + rad, top + 1, x + w - rad, top + 1);
        }
        dc.setColor(_effData, CLEAR);
        dc.drawText(cx, y, pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
    }

    private function drawOrbitalChapterRing(dc as Dc, cx as Number, cy as Number, s as Float,
                                            smoothSec as Float, breath as Float, accentHours as Boolean) as Void {
        var rOut = 223.0 * s;
        var rIn = 213.0 * s;

        if (!_pureBlack) {
            dc.setPenWidth(1);
            dc.setColor(_rehautRim, CLEAR);
            dc.drawCircle(cx, cy, rOut.toNumber());
            dc.setColor(_mutedDim24, CLEAR);
            dc.drawCircle(cx, cy, rIn.toNumber());
        } else {
            dc.setPenWidth(1);
            dc.setColor(_accDim28, CLEAR);
            dc.drawCircle(cx, cy, (222 * s).toNumber());
        }

        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            var isHr = (i % 5 == 0);
            var isCard = (i % 15 == 0);
            if (isCard) {
                if (i == 0) {
                    var c12 = Cfg.lerp(_effAcc, WHITE, 0.30 * breath);
                    drawRadialBaton(dc, cx, cy, a - 0.016, rOut - 10.5 * s, rOut - 1.5 * s, 1.5 * s, c12);
                    drawRadialBaton(dc, cx, cy, a + 0.016, rOut - 10.5 * s, rOut - 1.5 * s, 1.5 * s, c12);
                } else {
                    drawRadialBaton(dc, cx, cy, a, rOut - 10.5 * s, rOut - 1.5 * s, 1.9 * s, _effAcc);
                }
            } else if (isHr) {
                var colH = accentHours ? _accDim65 : _mutedDim65;
                drawRadialBaton(dc, cx, cy, a, rOut - 8.5 * s, rOut - 1.5 * s, 1.2 * s, colH);
            } else {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim24, CLEAR);
                dc.drawLine((cx + ca * (rOut - 5.5 * s)).toNumber(), (cy + sa * (rOut - 5.5 * s)).toNumber(),
                            (cx + ca * (rOut - 1.0 * s)).toNumber(), (cy + sa * (rOut - 1.0 * s)).toNumber());
            }
        }

        if (_showSeconds) {
            var rDot = 218.0 * s;
            var degHead = 90.0 - (smoothSec / 60.0) * 360.0;
            var degTail = degHead + 18.0;
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_secDim65, CLEAR);
            dc.drawArc(cx, cy, rDot.toNumber(), Graphics.ARC_CLOCKWISE, degTail.toNumber(), degHead.toNumber());

            var secAng = (smoothSec / 60.0) * TWO_PI - HALF_PI;
            var dx = (cx + Math.cos(secAng).toFloat() * rDot).toNumber();
            var dy = (cy + Math.sin(secAng).toFloat() * rDot).toNumber();
            if (!_pureBlack) {
                dc.setColor(_accDim28, CLEAR);
                dc.fillCircle(dx, dy, (6 * s).toNumber() < 4 ? 4 : (6 * s).toNumber());
            }
            dc.setColor(_effAcc, CLEAR);
            dc.fillCircle(dx, dy, (3.8 * s).toNumber() < 3 ? 3 : (3.8 * s).toNumber());
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(dx, dy, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        }
    }

    // ==================== 5 BEVELLED CERAMIC COMPLICATION REGISTERS ====================
    private function drawAllTiles(dc as Dc, s as Float) as Void {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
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
        var icon = _slotIcons[idx];
        var hasBar = (_slotFracs[idx] >= 0.0);
        var dispFrac = _dispFracs[idx];
        var isLow = _slotLowBatt[idx];
        var barCol = isLow ? Cfg.LOW_BATT_RED : _effAcc;
        var barTailCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.70) : _effSec;
        var trackCol = isLow ? _lowDim25 : _accDim28;
        var valCol = isLow ? Cfg.LOW_BATT_RED : _effData;
        var iconCol = isLow ? Cfg.LOW_BATT_RED : ((idx % 2 == 0) ? _effAcc : _effSec);

        if (_ceramicFrames) {
            if (_pureBlack) {
                // Full AMOLED Black: EXACT #000000 register interior + razor-sharp precious-metal hairlines
                dc.setColor(BLACK, CLEAR);
                dc.fillRoundedRectangle(x, y, w, h, rad);
                dc.setPenWidth(1);
                var bCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.75) : _blackTileBorder;
                dc.setColor(bCol, CLEAR);
                dc.drawRoundedRectangle(x, y, w, h, rad);

                var spPad = (rad > 6) ? rad : 6;
                if (w > spPad * 2 + 8) {
                    dc.setColor(isLow ? Cfg.LOW_BATT_RED : _blackTileSpec, CLEAR);
                    dc.drawLine(x + spPad, y, x + w - spPad, y);
                }
            } else if (variant == 4) {
                // Skeleton Noir floating sapphire-edged register
                dc.setColor(0x030407, CLEAR);
                dc.fillRoundedRectangle(x - 1, y - 1, w + 2, h + 2, rad + 1);
                dc.setColor(_saphFill, CLEAR);
                dc.fillRoundedRectangle(x, y, w, h, rad);
                dc.setPenWidth(1);
                dc.setColor(isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.75) : _saphBorder, CLEAR);
                dc.drawRoundedRectangle(x, y, w, h, rad);
                dc.setColor(Cfg.dim(_effSec, 0.25), CLEAR);
                dc.drawRoundedRectangle(x + 2, y + 2, w - 4, h - 4, (rad > 2) ? (rad - 2) : rad);
                var spS = (rad > 6) ? rad : 6;
                if (w > spS * 2 + 8) {
                    dc.setColor(isLow ? Cfg.LOW_BATT_RED : _tileSpec, CLEAR);
                    dc.drawLine(x + spS, y + 1, x + w - spS, y + 1);
                }
            } else {
                // Rich Bevelled Obsidian Ceramic Register Plaque
                dc.setColor(0x030406, CLEAR);
                dc.fillRoundedRectangle(x - 1, y - 1, w + 2, h + 2, rad + 1);
                dc.setColor(_tileFillBottom, CLEAR);
                dc.fillRoundedRectangle(x, y, w, h, rad);

                // Subtle chamfered ceramic upper bevel sheen (zero corner bleed)
                if (variant == 1) {
                    var capInset = (rad * 45) / 100;
                    var topH1 = (h * 38) / 100;
                    if (w > capInset * 2 + 12 && topH1 > 6) {
                        dc.setColor(_tileFillTop, CLEAR);
                        dc.fillRoundedRectangle(x + capInset, y + 2, w - capInset * 2, topH1, topH1 / 2);
                    }
                } else {
                    var topH = (h * 40) / 100;
                    var shRad = (rad > 2) ? (rad - 2) : rad;
                    if (shRad > topH / 2) { shRad = topH / 2; }
                    if (topH > 8 && w > 8) {
                        dc.setColor(_tileFillTop, CLEAR);
                        dc.fillRoundedRectangle(x + 2, y + 2, w - 4, topH, shRad);
                    }
                }

                // Recessed inner bevel shadow + brushed precious-metal outer rim
                dc.setPenWidth(1);
                dc.setColor(_tileBorderInner, CLEAR);
                dc.drawRoundedRectangle(x + 1, y + 1, w - 2, h - 2, (rad > 1) ? (rad - 1) : rad);

                var outerCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.72) : _tileBorderOuter;
                dc.setColor(outerCol, CLEAR);
                dc.drawRoundedRectangle(x, y, w, h, rad);

                var spPad2 = (rad > 6) ? rad : 6;
                if (w > spPad2 * 2 + 8) {
                    dc.setColor(isLow ? Cfg.LOW_BATT_RED : Cfg.dim(_tileSpec, 0.74), CLEAR);
                    dc.drawLine(x + spPad2, y + 1, x + w - spPad2, y + 1);
                }

                // Reserve plaque inner filigree hairline (Slots 4 & 5 flanking 6 o'clock tourbillon)
                if (variant == 3 && w > 20 && h > 20) {
                    dc.setColor(Cfg.dim(_effAcc, 0.22), CLEAR);
                    dc.drawRoundedRectangle(x + 3, y + 3, w - 6, h - 6, (rad > 3) ? (rad - 3) : rad);
                }
            }
        }

        var tileFonts = chooseTileFonts(val, w, variant);
        var compactVf = pick(_tileValCompactFont, Graphics.FONT_XTINY);
        var vf = tileFonts[0];
        var lf = tileFonts[1];
        var mcx = x + w / 2;

        if (variant == 1) {
            // Horizontal top crown capsule: [icon] [LABEL] ... [VALUE] + thin reserve track
            var midY = hasBar ? (y + (h * 42) / 100) : (y + h / 2);
            var icX = x + (w * 14) / 100;
            var lblX = (icon != Cfg.ICON_NONE) ? (icX + (11 * s).toNumber()) : (x + (13 * s).toNumber());
            var valX = x + w - (13 * s).toNumber();
            var gap1 = (6 * s).toNumber();
            var lw1 = textWidthCached(dc, idx, 1, lbl, lf);
            var vw1 = textWidthCached(dc, idx, 0, val, vf);
            if (vf != compactVf && (lw1 + vw1 + gap1) > (valX - lblX)) {
                vf = compactVf;
                vw1 = textWidthCached(dc, idx, 2, val, vf);
            }
            var showLbl1 = (lw1 + vw1 + gap1) <= (valX - lblX);
            var showIc1 = (icon != Cfg.ICON_NONE && (valX - vw1) >= (icX + (8 * s).toNumber()));
            if (showIc1) {
                drawMicroIcon(dc, icon, icX, midY, s, iconCol);
            }
            if (showLbl1) {
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(lblX, midY, lf, lbl, JUST_L);
            }
            dc.setColor(valCol, CLEAR);
            dc.drawText(valX, midY, vf, val, JUST_R);
        } else if (variant == 2) {
            // Tall side wing ceramic card
            var icY = y + (h * 18) / 100;
            var valY = hasBar ? (y + (h * 46) / 100) : (y + (h * 48) / 100);
            var lblY = hasBar ? (y + (h * 73) / 100) : (y + (h * 76) / 100);
            if (vf != compactVf && textWidthCached(dc, idx, 0, val, vf) > (w - (14 * s).toNumber())) {
                vf = compactVf;
            }
            if (icon != Cfg.ICON_NONE) {
                drawMicroIcon(dc, icon, mcx, icY, s, iconCol);
            }
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, vf, val, JUST);
            dc.setColor(_lblCol, CLEAR);
            dc.drawText(mcx, lblY, lf, lbl, JUST);
        } else {
            // Standard ceramic register (0), reserve plaque (3), or sapphire register (4)
            var valY = hasBar ? (y + (h * 32) / 100) : (y + (h * 38) / 100);
            var lblY = hasBar ? (y + (h * 68) / 100) : (y + (h * 72) / 100);
            if (vf != compactVf && textWidthCached(dc, idx, 0, val, vf) > (w - (12 * s).toNumber())) {
                vf = compactVf;
            }
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, vf, val, JUST);

            var lw = textWidthCached(dc, idx, 1, lbl, lf);
            if (icon != Cfg.ICON_NONE && w >= (84 * s).toNumber()) {
                var icW = 12.0 * s;
                var gap = 4.0 * s;
                var totalW = icW + gap + lw.toFloat();
                var leftX = mcx.toFloat() - totalW / 2.0;
                var icX = (leftX + icW / 2.0).toNumber();
                var tx = (leftX + icW + gap + lw.toFloat() / 2.0).toNumber();
                drawMicroIcon(dc, icon, icX, lblY, s * 0.88, iconCol);
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(tx, lblY, lf, lbl, JUST);
            } else {
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(mcx, lblY, lf, lbl, JUST);
            }
        }

        // Sleek dual-tone metallic progress hairline
        if (hasBar && _ceramicFrames) {
            var pad = (variant == 1) ? (w * 15) / 100 : (w * 17) / 100;
            var barW = w - pad * 2;
            var barH = (3 * s).toNumber();
            if (barH < 2) { barH = 2; }
            var barY = y + h - (7 * s).toNumber();
            if (barW > 8) {
                dc.setColor(trackCol, CLEAR);
                dc.fillRoundedRectangle(x + pad, barY, barW, barH, 1);
                var fillW = (barW.toFloat() * Cfg.clamp01(dispFrac)).toNumber();
                if (fillW > 2) {
                    dc.setColor(barTailCol, CLEAR);
                    dc.fillRoundedRectangle(x + pad, barY, fillW, barH, 1);
                    var headW = (fillW > 6) ? (fillW * 58) / 100 : fillW;
                    dc.setColor(barCol, CLEAR);
                    dc.fillRoundedRectangle(x + pad + (fillW - headW), barY, headW, barH, 1);
                    if (fillW >= 4) {
                        dc.setColor(WHITE, CLEAR);
                        dc.fillRectangle(x + pad + fillW - 2, barY, 2, barH);
                    }
                }
            }
        }
    }

    // ==================== VECTOR MICRO-ICONS & LUXURY HAND PRIMITIVES ====================
    private function drawMicroIcon(dc as Dc, kind as Number, cx as Number, cy as Number, s as Float, col as Number) as Void {
        var u = s * 1.25;
        var r = 4.0 * u;
        var pen2 = (2 * s).toNumber() < 2 ? 2 : (2 * s).toNumber();
        dc.setColor(col, CLEAR);
        dc.setPenWidth(1);

        if (kind == Cfg.ICON_BATT) {
            var bw = (9 * u).toNumber();
            var bh = (5 * u).toNumber();
            if (bw < 8) { bw = 8; }
            if (bh < 5) { bh = 5; }
            dc.drawRoundedRectangle(cx - bw / 2, cy - bh / 2, bw, bh, 1);
            dc.fillRectangle(cx + bw / 2, cy - 1, 2, 3);
            dc.fillRectangle(cx - bw / 2 + 2, cy - bh / 2 + 1, (bw * 55) / 100, bh - 2);
        } else if (kind == Cfg.ICON_STEPS) {
            var dr = (2 * u).toNumber();
            if (dr < 2) { dr = 2; }
            dc.fillCircle(cx - (2 * u).toNumber(), cy - (1 * u).toNumber(), dr);
            dc.fillCircle(cx + (2 * u).toNumber(), cy + (2 * u).toNumber(), dr);
            dc.drawLine(cx - (3 * u).toNumber(), cy - (4 * u).toNumber(), cx - (1 * u).toNumber(), cy - (4 * u).toNumber());
            dc.drawLine(cx + (1 * u).toNumber(), cy - (1 * u).toNumber(), cx + (3 * u).toNumber(), cy - (1 * u).toNumber());
        } else if (kind == Cfg.ICON_HR) {
            var hr = (2.2 * u).toNumber();
            if (hr < 2) { hr = 2; }
            dc.fillCircle(cx - hr + 1, cy - 1, hr);
            dc.fillCircle(cx + hr - 1, cy - 1, hr);
            var t0 = _triPts[0]; t0[0] = (cx - 2 * hr + 1).toFloat(); t0[1] = cy.toFloat();
            var t1 = _triPts[1]; t1[0] = (cx + 2 * hr - 1).toFloat(); t1[1] = cy.toFloat();
            var t2 = _triPts[2]; t2[0] = cx.toFloat(); t2[1] = (cy + (4.5 * u)).toFloat();
            dc.fillPolygon(_triPts as Array<Point2D>);
        } else if (kind == Cfg.ICON_TEMP) {
            var br = (2.3 * u).toNumber();
            if (br < 2) { br = 2; }
            dc.fillCircle(cx, cy + (2 * u).toNumber(), br);
            dc.setPenWidth(pen2);
            dc.drawLine(cx, cy - (4 * u).toNumber(), cx, cy + (2 * u).toNumber());
        } else if (kind == Cfg.ICON_BODY) {
            dc.setPenWidth(pen2);
            dc.drawLine(cx + (1 * u).toNumber(), cy - (4 * u).toNumber(), cx - (2 * u).toNumber(), cy);
            dc.drawLine(cx - (2 * u).toNumber(), cy, cx + (2 * u).toNumber(), cy);
            dc.drawLine(cx + (2 * u).toNumber(), cy, cx - (1 * u).toNumber(), cy + (4 * u).toNumber());
        } else if (kind == Cfg.ICON_CAL) {
            drawDiamond(dc, cx, cy, r, col);
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(cx, cy + 1, 1);
        } else if (kind == Cfg.ICON_WEATHER) {
            var sr = (2 * u).toNumber();
            if (sr < 2) { sr = 2; }
            dc.fillCircle(cx, cy, sr);
            var d = (4.5 * u).toNumber();
            dc.drawLine(cx - d, cy, cx - sr - 1, cy);
            dc.drawLine(cx + sr + 1, cy, cx + d, cy);
            dc.drawLine(cx, cy - d, cx, cy - sr - 1);
            dc.drawLine(cx, cy + sr + 1, cx, cy + d);
        } else if (kind == Cfg.ICON_TIME) {
            dc.drawLine(cx - (4 * u).toNumber(), cy + (2 * u).toNumber(), cx + (4 * u).toNumber(), cy + (2 * u).toNumber());
            dc.drawArc(cx, cy + (2 * u).toNumber(), (3 * u).toNumber(), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        } else if (kind == Cfg.ICON_MSG) {
            dc.drawRoundedRectangle(cx - (4 * u).toNumber(), cy - (3 * u).toNumber(), (8 * u).toNumber(), (6 * u).toNumber(), 1);
            dc.fillCircle(cx, cy, 1);
        } else if (kind == Cfg.ICON_TREND) {
            dc.setPenWidth(pen2);
            dc.drawLine(cx - (3 * u).toNumber(), cy + (3 * u).toNumber(), cx - (3 * u).toNumber(), cy + (1 * u).toNumber());
            dc.drawLine(cx, cy + (3 * u).toNumber(), cx, cy - (1 * u).toNumber());
            dc.drawLine(cx + (3 * u).toNumber(), cy + (3 * u).toNumber(), cx + (3 * u).toNumber(), cy - (3 * u).toNumber());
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
        var tailHw = hw * 0.44;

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

    // Sculpted lumed cathedral/dauphine hand with dark contrast backing & central lume spine
    private function drawCathedralHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                       len as Float, tail as Float, hw as Float,
                                       colLight as Number, colDark as Number, lumeCol as Number,
                                       s as Float, heavyHalo as Boolean, cathedralLozenge as Boolean) as Void {
        if (heavyHalo) {
            drawFacetedHand(dc, cx, cy, ang, len + 2.5 * s, tail + 2.0 * s, hw + 2.2 * s, BLACK, BLACK);
        } else if (!_pureBlack) {
            drawFacetedHand(dc, cx + (1 * s).toNumber(), cy + (2 * s).toNumber(), ang, len, tail, hw + 0.5 * s, 0x030407, 0x030407);
        }
        drawFacetedHand(dc, cx, cy, ang, len, tail, hw, colLight, colDark);

        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();

        // Subtle cathedral diamond swell along the hour hand shaft
        if (cathedralLozenge) {
            var px = -sa;
            var py = ca;
            var cDist = len * 0.56;
            var halfL = len * 0.14;
            var halfW = hw * 1.15;
            var mCx = cx.toFloat() + ca * cDist;
            var mCy = cy.toFloat() + sa * cDist;
            var d0 = _diamondPts[0]; d0[0] = mCx + ca * halfL; d0[1] = mCy + sa * halfL;
            var d1 = _diamondPts[1]; d1[0] = mCx + px * halfW; d1[1] = mCy + py * halfW;
            var d2 = _diamondPts[2]; d2[0] = mCx - ca * halfL; d2[1] = mCy - sa * halfL;
            var d3 = _diamondPts[3]; d3[0] = mCx - px * halfW; d3[1] = mCy - py * halfW;
            dc.setColor(colLight, CLEAR);
            dc.fillPolygon(_diamondPts as Array<Point2D>);

            var inL = halfL * 0.62;
            var inW = halfW * 0.55;
            d0[0] = mCx + ca * inL; d0[1] = mCy + sa * inL;
            d1[0] = mCx + px * inW; d1[1] = mCy + py * inW;
            d2[0] = mCx - ca * inL; d2[1] = mCy - sa * inL;
            d3[0] = mCx - px * inW; d3[1] = mCy - py * inW;
            dc.setColor(lumeCol, CLEAR);
            dc.fillPolygon(_diamondPts as Array<Point2D>);
        }

        // Luminous central spine inlay
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(lumeCol, CLEAR);
        dc.drawLine((cx + ca * (len * 0.16)).toNumber(), (cy + sa * (len * 0.16)).toNumber(),
                    (cx + ca * (len * 0.74)).toNumber(), (cy + sa * (len * 0.74)).toNumber());
    }

    // Open-worked skeletonized hand (hollow metallic frame + luminous spear tip)
    private function drawSkeletonHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                      len as Float, tail as Float, hw as Float,
                                      frameCol as Number, tipCol as Number, s as Float) as Void {
        drawFacetedHand(dc, cx, cy, ang, len + 2.0 * s, tail + 2.0 * s, hw + 2.0 * s, BLACK, BLACK);
        drawFacetedHand(dc, cx, cy, ang, len, tail, hw, frameCol, Cfg.dim(frameCol, 0.58));

        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;

        // Hollowed-out center cutout along shaft exposing skeleton movement
        var r0 = len * 0.16;
        var r1 = len * 0.62;
        var cutW0 = hw * 0.48;
        var cutW1 = hw * 0.24;
        var s0 = _skelCutPts[0]; s0[0] = cx.toFloat() + ca * r0 + px * cutW0; s0[1] = cy.toFloat() + sa * r0 + py * cutW0;
        var s1 = _skelCutPts[1]; s1[0] = cx.toFloat() + ca * r1 + px * cutW1; s1[1] = cy.toFloat() + sa * r1 + py * cutW1;
        var s2 = _skelCutPts[2]; s2[0] = cx.toFloat() + ca * r1 - px * cutW1; s2[1] = cy.toFloat() + sa * r1 - py * cutW1;
        var s3 = _skelCutPts[3]; s3[0] = cx.toFloat() + ca * r0 - px * cutW0; s3[1] = cy.toFloat() + sa * r0 - py * cutW0;
        dc.setColor(_pureBlack ? BLACK : 0x05070B, CLEAR);
        dc.fillPolygon(_skelCutPts as Array<Point2D>);

        // Luminous spear tip
        dc.setPenWidth((2.4 * s).toNumber() < 2 ? 2 : (2.4 * s).toNumber());
        dc.setColor(tipCol, CLEAR);
        dc.drawLine((cx + ca * (len * 0.66)).toNumber(), (cy + sa * (len * 0.66)).toNumber(),
                    (cx + ca * (len * 0.90)).toNumber(), (cy + sa * (len * 0.90)).toNumber());
    }

    // Sweeping accent seconds needle with Breguet crescent counterweight & open-moon pomme
    private function drawBreguetSecondHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                           len as Float, tail as Float, s as Float) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var tx = (cx + ca * len).toNumber();
        var ty = (cy + sa * len).toNumber();
        var bx = (cx - ca * tail).toNumber();
        var by = (cy - sa * tail).toNumber();

        if (!_pureBlack) {
            dc.setPenWidth((4 * s).toNumber() < 2 ? 2 : (4 * s).toNumber());
            dc.setColor(_accDim28, CLEAR);
            dc.drawLine(bx, by, tx, ty);
        }
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(bx, by, tx, ty);

        // Breguet crescent counterweight at tail
        var cwX = cx.toFloat() - ca * (tail * 0.72);
        var cwY = cy.toFloat() - sa * (tail * 0.72);
        var cwR = (len >= 120.0 * s) ? (5.0 * s).toNumber() : (3.2 * s).toNumber();
        if (cwR < 3) { cwR = 3; }
        dc.setColor(_effAcc, CLEAR);
        dc.fillCircle(cwX.toNumber(), cwY.toNumber(), cwR);
        // Offset cutout forming genuine crescent moon silhouette
        dc.setColor(_pureBlack ? BLACK : 0x05070B, CLEAR);
        var cutShift = (len >= 120.0 * s) ? (1.8 * s) : (1.2 * s);
        dc.fillCircle((cwX + ca * cutShift).toNumber(), (cwY + sa * cutShift).toNumber(), (cwR > 2) ? (cwR - 1) : 2);

        // Delicate Breguet open-moon eye near needle tip (on full-size hands)
        if (len >= 120.0 * s) {
            var eyeX = (cx + ca * (len * 0.78)).toNumber();
            var eyeY = (cy + sa * (len * 0.78)).toNumber();
            var eyeR = (3.4 * s).toNumber();
            if (eyeR < 3) { eyeR = 3; }
            dc.setColor(_effAcc, CLEAR);
            dc.fillCircle(eyeX, eyeY, eyeR);
            dc.setColor(_pureBlack ? BLACK : 0x05070B, CLEAR);
            dc.fillCircle(eyeX, eyeY, (eyeR > 2) ? (eyeR - 2) : 1);
        }

        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(tx, ty, (2.2 * s).toNumber() < 2 ? 2 : (2.2 * s).toNumber());
    }

    private function drawCenterPinion(dc as Dc, cx as Number, cy as Number, capR as Number, s as Float, rubyCap as Boolean) as Void {
        if (capR < 5) { capR = 5; }
        dc.setColor(_pureBlack ? _effSec : _rehautRim, CLEAR);
        dc.fillCircle(cx, cy, capR + 1);
        dc.setColor(_effAcc, CLEAR);
        dc.fillCircle(cx, cy, capR - 1);
        dc.setColor(rubyCap ? Cfg.RUBY_DEEP : BLACK, CLEAR);
        dc.fillCircle(cx, cy, (capR / 2) < 2 ? 2 : (capR / 2));
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(cx - (1 * s).toNumber(), cy - (1 * s).toNumber(), 1);
    }

    // ==================== ALWAYS-ON DISPLAY (Pure Black #000000, 0 px diff) ====================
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
            var rDial = 142.0 * s;
            for (var i = 0; i < 12; i++) {
                var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
                var ca = Math.cos(a).toFloat();
                var sa = Math.sin(a).toFloat();
                if (i == 0) {
                    dc.setPenWidth(1);
                    dc.setColor(_accDim48, CLEAR);
                    var aL = a - 0.025;
                    var aR = a + 0.025;
                    dc.drawLine((ax + Math.cos(aL).toFloat() * (rDial - 14.0 * s)).toNumber(), (ay + Math.sin(aL).toFloat() * (rDial - 14.0 * s)).toNumber(),
                                (ax + Math.cos(aL).toFloat() * rDial).toNumber(), (ay + Math.sin(aL).toFloat() * rDial).toNumber());
                    dc.drawLine((ax + Math.cos(aR).toFloat() * (rDial - 14.0 * s)).toNumber(), (ay + Math.sin(aR).toFloat() * (rDial - 14.0 * s)).toNumber(),
                                (ax + Math.cos(aR).toFloat() * rDial).toNumber(), (ay + Math.sin(aR).toFloat() * rDial).toNumber());
                } else {
                    var len = (i % 3 == 0) ? 12.0 * s : 6.0 * s;
                    dc.setPenWidth((i % 3 == 0) ? 2 : 1);
                    dc.setColor((i % 3 == 0) ? _accDim48 : _mutedDim42, CLEAR);
                    dc.drawLine((ax + ca * (rDial - len)).toNumber(), (ay + sa * (rDial - len)).toNumber(),
                                (ax + ca * rDial).toNumber(), (ay + sa * rDial).toNumber());
                }
            }

            // Subtle dimmed tourbillon ring echo at 6 o'clock for tourbillon styles
            if (Cfg.baseLayoutStyle(_style) == Cfg.STYLE_TOURBILLON) {
                dc.setPenWidth(1);
                dc.setColor(_accDim28, CLEAR);
                dc.drawCircle(ax, ay + (76 * s).toNumber(), (24 * s).toNumber());
            }

            var minFrac = ct.min.toFloat() / 60.0;
            var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
            drawFacetedHand(dc, ax, ay, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 12.0 * s, 5.4 * s, _dataDim55, _dataDim34);
            drawFacetedHand(dc, ax, ay, minFrac * TWO_PI - HALF_PI, rDial * 0.84, 14.0 * s, 4.0 * s, _accDim48, _secDim22);
            dc.setColor(_accDim48, CLEAR);
            dc.fillCircle(ax, ay, (5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
            dc.setColor(BLACK, CLEAR);
            dc.fillCircle(ax, ay, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());

            if (_aodContent == 0) {
                var batt = System.getSystemStats().battery.toNumber();
                var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
                dc.setColor(_mutedDim42, CLEAR);
                dc.drawText(ax, ay + (168 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
            }
        } else {
            var tf = pick(_aodTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
            dc.setColor(_dataDim55, CLEAR);
            dc.drawText(ax, ay - (12 * s).toNumber(), tf, _timeStr, JUST);

            dc.setPenWidth(1);
            dc.setColor(_accDim48, CLEAR);
            dc.drawLine(ax - (52 * s).toNumber(), ay + (46 * s).toNumber(), ax + (52 * s).toNumber(), ay + (46 * s).toNumber());

            if (_aodContent == 0) {
                var batt = System.getSystemStats().battery.toNumber();
                var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
                dc.setColor(_mutedDim42, CLEAR);
                dc.drawText(ax, ay + (74 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
            }
        }
    }
}
