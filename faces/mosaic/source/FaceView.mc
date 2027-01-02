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
// Features 7 native on-watch styles (4 rich architectural styles + 3 Full AMOLED Black #000000 styles),
// 6 native on-watch configurable complication tiles (WatchFaceConfig API 5.1.0),
// 18 harmonic on-watch accent palettes + 12 high-contrast data colors,
// official Hold-to-Launch navigation via WatchFaceDelegate.onPress + Complications.exitTo,
// smooth ~15 fps High-Power motion, and burn-in-safe 0-px-diff Always-On Display.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67;      // ~15 fps (above Garmin's 50 ms minimum)
    private const BREATH_PERIOD_MS = 3200;
    private const SHEEN_PERIOD_MS = 5400;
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
    private var _accBright as Number = 0;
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

    // Rich architectural surface cache (only used when !_pureBlack)
    private var _bgRing1 as Number = 0;
    private var _bgRing2 as Number = 0;
    private var _bgRing3 as Number = 0;
    private var _bgRing4 as Number = 0;
    private var _bgRing5 as Number = 0;
    private var _dialPlate as Number = 0;
    private var _dialPlateInner as Number = 0;
    private var _dialSunburst as Number = 0;
    private var _tileFillBottom as Number = 0;
    private var _tileFillTop as Number = 0;
    private var _tileBorderOuter as Number = 0;
    private var _tileBorderInner as Number = 0;
    private var _tileSpec as Number = 0;
    private var _bezelRingFill as Number = 0;
    private var _bezelRimBright as Number = 0;
    private var _blackTileBorder as Number = 0;
    private var _blackTileSpec as Number = 0;

    // Phone-side Connect IQ settings cache
    private var _colorTheme as Number = Cfg.THEME_ON_WATCH;
    private var _dialDetail as Number = 0;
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
    private var _minTimeFont as VectorFont? = null;
    private var _insetTimeFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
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

    // Precomputed trig tables (60 ticks + 24 guilloche rays)
    private var _tickCos as Array<Float>;
    private var _tickSin as Array<Float>;
    private var _rayCos as Array<Float>;
    private var _raySin as Array<Float>;

    // Reusable geometry & highlight drawable (zero per-frame allocations)
    private var _facetA as Array<Array<Numeric>>;
    private var _facetB as Array<Array<Numeric>>;
    private var _batonPts as Array<Array<Numeric>>;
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
        _tickCos = [] as Array<Float>;
        _tickSin = [] as Array<Float>;
        for (var ti = 0; ti < 60; ti++) {
            var ta = (ti.toFloat() / 60.0) * TWO_PI - HALF_PI;
            _tickCos.add(Math.cos(ta).toFloat());
            _tickSin.add(Math.sin(ta).toFloat());
        }
        _rayCos = [] as Array<Float>;
        _raySin = [] as Array<Float>;
        for (var ri = 0; ri < 24; ri++) {
            var ra = (ri.toFloat() / 24.0) * TWO_PI;
            _rayCos.add(Math.cos(ra).toFloat());
            _raySin.add(Math.sin(ra).toFloat());
        }

        _facetA = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _facetB = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _batonPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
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
        _accDim48 = Cfg.dim(_effAcc, 0.54);
        _accDim28 = Cfg.dim(_effAcc, 0.34);

        _secDim65 = Cfg.dim(_effSec, 0.72);
        _secDim40 = Cfg.dim(_effSec, 0.48);
        _secDim22 = Cfg.dim(_effSec, 0.28);

        _dataDim55 = Cfg.dim(_effData, 0.58);
        _dataDim34 = Cfg.dim(_effData, 0.36);

        _lblCol = Cfg.lerp(Cfg.MUTED_LABEL, _effSec, 0.18);
        _mutedDim65 = Cfg.dim(_lblCol, 0.80);
        _mutedDim42 = Cfg.dim(_lblCol, 0.70);
        _mutedDim24 = Cfg.dim(_lblCol, 0.34);
        _lowDim25 = Cfg.dim(Cfg.LOW_BATT_RED, 0.30);

        // Rich architectural tonal surfaces (5-step silky radial depth, never used when _pureBlack is true)
        _bgRing1 = Cfg.lerp(0x04070B, _effSec, 0.04);
        _bgRing2 = Cfg.lerp(0x070B12, _effSec, 0.05);
        _bgRing3 = Cfg.lerp(0x0A1019, _effSec, 0.06);
        _bgRing4 = Cfg.lerp(0x0D1420, _effAcc, 0.06);
        _bgRing5 = Cfg.lerp(0x0F1827, _effAcc, 0.07);
        _dialPlate = Cfg.lerp(0x0E1624, _effAcc, 0.07);
        _dialPlateInner = Cfg.lerp(0x131F31, _effSec, 0.08);
        _dialSunburst = Cfg.lerp(0x1D2D44, _effAcc, 0.12);

        _tileFillBottom = Cfg.lerp(Cfg.TILE_BG, _effSec, 0.07);
        _tileFillTop = Cfg.lerp(0x172131, _effAcc, 0.08);
        _tileBorderOuter = Cfg.lerp(0x2D3F57, _effAcc, 0.36);
        _tileBorderInner = Cfg.lerp(0x070B12, _effSec, 0.04);
        _tileSpec = Cfg.lerp(_effSec, WHITE, 0.42);

        _bezelRingFill = Cfg.lerp(0x0F1725, _effAcc, 0.07);
        _bezelRimBright = Cfg.lerp(0x31455E, _effSec, 0.34);

        // Crisp high-contrast hairlines for Full AMOLED Black styles (exact #000000 interior)
        _blackTileBorder = Cfg.lerp(Cfg.dim(_effAcc, 0.72), _effSec, 0.28);
        _blackTileSpec = Cfg.lerp(_effAcc, WHITE, 0.52);
    }

    public function refreshAppSettings() as Void {
        // RC-9: in edit mode never re-read Properties once loaded.
        if (_editMode && _appSettingsLoaded) { return; }
        var nColorTheme = Cfg.num("ColorTheme", Cfg.THEME_ON_WATCH);
        var nDialDetail = Cfg.num("DialDetail", 0);
        var nTimeFormat = Cfg.num("TimeFormat", 0);
        var nShowSeconds = Cfg.flag("ShowSeconds", true);
        var nShowDate = Cfg.flag("ShowDate", true);
        var nDateFormat = Cfg.num("DateFormat", 0);
        var nTileFrames = Cfg.flag("TileFrames", true);
        var nAmbientGlow = Cfg.flag("AmbientGlow", true);
        var nCalGoal = Cfg.num("CalGoal", 2400);
        var nHrMax = Cfg.num("HrMax", 190);
        var nAodContent = Cfg.num("AodContent", 0);
        var nBurnInShift = Cfg.flag("BurnInShift", true);
        var changed = !_appSettingsLoaded
            || nColorTheme != _colorTheme || nDialDetail != _dialDetail
            || nTimeFormat != _timeFormat || nShowSeconds != _showSeconds
            || nShowDate != _showDate || nDateFormat != _dateFormat
            || nTileFrames != _tileFrames || nAmbientGlow != _ambientGlow
            || nCalGoal != _calGoal || nHrMax != _hrMax
            || nAodContent != _aodContent || nBurnInShift != _burnInShift;
        _colorTheme = nColorTheme;
        _dialDetail = nDialDetail;
        _timeFormat = nTimeFormat;
        _showSeconds = nShowSeconds;
        _showDate = nShowDate;
        _dateFormat = nDateFormat;
        _tileFrames = nTileFrames;
        _ambientGlow = nAmbientGlow;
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
        _minTimeFont = vfont(true, Cfg.FONT_MIN_TIME, w);
        _insetTimeFont = vfont(true, Cfg.FONT_INSET_TIME, w);
        _secFont = vfont(true, Cfg.FONT_SEC, w);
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

        // Always start from pure OLED black (#000000)
        dc.setColor(WHITE, BLACK);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        var baseStyle = Cfg.baseLayoutStyle(_style);
        if (baseStyle == Cfg.STYLE_GRID) {
            drawStyleGrid(dc, cx, cy, s, smoothSec, breath, secPulse, sheen);
        } else if (baseStyle == Cfg.STYLE_CHRONO) {
            drawStyleChrono(dc, cx, cy, s, ct, smoothSec, breath, sheen);
        } else if (baseStyle == Cfg.STYLE_MINIMAL) {
            drawStyleMinimal(dc, cx, cy, s, smoothSec, breath, secPulse);
        } else {
            drawStyleStudio(dc, cx, cy, s, ct, smoothSec, breath, secPulse, sheen);
        }
    }

    // ==================== ARCHITECTURAL BACKDROP (skipped completely in Full AMOLED Black) ====================
    private function drawArchitecturalBackdrop(dc as Dc, cx as Number, cy as Number, s as Float,
                                               drawGrooves as Boolean) as Void {
        if (_pureBlack) {
            return;
        }
        // Smooth 5-step radial tonal vignette stepping seamlessly into the physical fenix 8 bezel
        dc.setColor(_bgRing1, CLEAR);
        dc.fillCircle(cx, cy, (223 * s).toNumber());
        dc.setColor(_bgRing2, CLEAR);
        dc.fillCircle(cx, cy, (200 * s).toNumber());
        dc.setColor(_bgRing3, CLEAR);
        dc.fillCircle(cx, cy, (174 * s).toNumber());
        dc.setColor(_bgRing4, CLEAR);
        dc.fillCircle(cx, cy, (144 * s).toNumber());
        dc.setColor(_bgRing5, CLEAR);
        dc.fillCircle(cx, cy, (108 * s).toNumber());

        if (drawGrooves && _dialDetail == 0) {
            dc.setPenWidth(1);
            dc.setColor(Cfg.lerp(_bgRing3, _effSec, 0.10), CLEAR);
            dc.drawCircle(cx, cy, (198 * s).toNumber());
            dc.drawCircle(cx, cy, (164 * s).toNumber());
            dc.drawCircle(cx, cy, (124 * s).toNumber());
        }
    }

    // ==================== STYLE 1 & 5: STUDIO HYBRID (+ AMOLED BLACK STUDIO) ====================
    private function drawStyleStudio(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float,
                                     breath as Float, secPulse as Float, sheen as Float) as Void {
        drawArchitecturalBackdrop(dc, cx, cy, s, true);
        drawOrbitalBezel(dc, cx, cy, s, smoothSec, breath, true);

        // Date header tucked under Top Crown capsule (Slot 1) with delicate accent flanks
        if (_showDate) {
            drawDateEyebrow(dc, cx, (94 * s).toNumber(), s);
        }

        // All 6 sculpted mosaic complication tiles
        drawAllTiles(dc, s);

        // Central architectural hybrid dial (cx, 198*s, r=86*s)
        var dcy = (198 * s).toNumber();
        var rDial = 86.0 * s;

        if (_pureBlack) {
            // Full AMOLED Black: exact #000000 dial chamber with floating double luminous hairlines
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_blackTileBorder, CLEAR);
            dc.drawCircle(cx, dcy, rDial.toNumber());
            dc.setPenWidth(1);
            dc.setColor(_accDim28, CLEAR);
            dc.drawCircle(cx, dcy, (rDial - 5.0 * s).toNumber());
        } else {
            // Rich Architectural: stepped metallic bezel + recessed ceramic chamber + radial guilloche
            dc.setColor(0x04070C, CLEAR);
            dc.fillCircle(cx, dcy, (rDial + 5.0 * s).toNumber());
            if (_ambientGlow) {
                dc.setPenWidth((4 * s).toNumber() < 2 ? 2 : (4 * s).toNumber());
                dc.setColor(_accDim28, CLEAR);
                dc.drawCircle(cx, dcy, (rDial + 3.0 * s).toNumber());
            }
            dc.setColor(_dialPlate, CLEAR);
            dc.fillCircle(cx, dcy, rDial.toNumber());
            dc.setColor(_dialPlateInner, CLEAR);
            dc.fillCircle(cx, dcy, (rDial * 0.72).toNumber());

            // Subtle 24-ray horological radial sunburst guilloche
            if (_dialDetail == 0) {
                dc.setPenWidth(1);
                dc.setColor(_dialSunburst, CLEAR);
                for (var g = 0; g < 24; g++) {
                    var gca = _rayCos[g];
                    var gsa = _raySin[g];
                    dc.drawLine((cx + gca * 14.0 * s).toNumber(), (dcy + gsa * 14.0 * s).toNumber(),
                                (cx + gca * (rDial - 8.0 * s)).toNumber(), (dcy + gsa * (rDial - 8.0 * s)).toNumber());
                }
                // Fine inner concentric guilloche track
                dc.setColor(Cfg.lerp(_dialPlate, _effSec, 0.16), CLEAR);
                dc.drawCircle(cx, dcy, (rDial * 0.78).toNumber());
                dc.drawCircle(cx, dcy, (rDial * 0.50).toNumber());
            }

            // Double metallic bezel rim + subtle living rim sheen arc
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_tileBorderOuter, CLEAR);
            dc.drawCircle(cx, dcy, rDial.toNumber());
            dc.setPenWidth(1);
            dc.setColor(_tileBorderInner, CLEAR);
            dc.drawCircle(cx, dcy, (rDial - 2.0 * s).toNumber());

            // Subtle gliding specular sheen along upper dial bezel (skipped in edit mode, RC-5)
            if (!_editMode) {
                var sheenDeg = (128.0 - sheen * 76.0).toNumber();
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_tileSpec, CLEAR);
                dc.drawArc(cx, dcy, rDial.toNumber(), Graphics.ARC_CLOCKWISE, sheenDeg + 18, sheenDeg - 18);
            }
        }

        // 60 micro-minute ticks + 12 applied luminous hour markers
        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            if (i % 5 == 0) {
                var isCard = (i % 15 == 0);
                if (i == 0) {
                    // Sculpted luminous chevron/double-marker at 12 o'clock
                    var c12 = Cfg.lerp(_effAcc, WHITE, 0.30 * breath);
                    drawRadialBaton(dc, cx, dcy, a - 0.032, rDial - 14.0 * s, rDial - 3.0 * s, 1.5 * s, c12);
                    drawRadialBaton(dc, cx, dcy, a + 0.032, rDial - 14.0 * s, rDial - 3.0 * s, 1.5 * s, c12);
                } else {
                    var inner = isCard ? (rDial - 13.0 * s) : (rDial - 8.5 * s);
                    var outer = rDial - 3.0 * s;
                    var hw = isCard ? 2.1 * s : 1.3 * s;
                    var col = isCard ? _effData : _secDim65;
                    drawRadialBaton(dc, cx, dcy, a, inner, outer, hw, col);
                }
            } else if (!_pureBlack || (i % 2 == 0)) {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim24, CLEAR);
                dc.drawLine((cx + ca * (rDial - 5.0 * s)).toNumber(), (dcy + sa * (rDial - 5.0 * s)).toNumber(),
                            (cx + ca * (rDial - 2.0 * s)).toNumber(), (dcy + sa * (rDial - 2.0 * s)).toNumber());
            }
        }

        // Crisp digital time inset in lower half of hybrid dial
        var insetY = dcy + (32 * s).toNumber();
        var pillW = (98 * s).toNumber();
        var pillH = (32 * s).toNumber();
        if (!_pureBlack) {
            dc.setColor(0x070C14, CLEAR);
            dc.fillRoundedRectangle(cx - pillW / 2, insetY - pillH / 2, pillW, pillH, (9 * s).toNumber());
            dc.setPenWidth(1);
            dc.setColor(Cfg.lerp(_tileBorderOuter, _effSec, 0.25), CLEAR);
            dc.drawRoundedRectangle(cx - pillW / 2, insetY - pillH / 2, pillW, pillH, (9 * s).toNumber());
        } else {
            // Pure AMOLED black: razor-thin accent rule framing digital inset on exact #000000
            dc.setPenWidth(1);
            dc.setColor(_accDim48, CLEAR);
            dc.drawLine(cx - (32 * s).toNumber(), insetY - (18 * s).toNumber(), cx + (32 * s).toNumber(), insetY - (18 * s).toNumber());
        }
        dc.setColor(_effData, CLEAR);
        dc.drawText(cx, insetY, pick(_insetTimeFont, Graphics.FONT_SMALL), _timeStr, JUST);

        if (_showSeconds) {
            var secY = dcy + (59 * s).toNumber();
            dc.setColor(Cfg.lerp(_effAcc, _accBright, 0.35 * secPulse), CLEAR);
            dc.drawText(cx, secY, pick(_tileLblFont, Graphics.FONT_XTINY), _secStr, JUST);
        }

        // Sculpted twin-facet Dauphine hands with luminous spine inlay + sweeping counterweight seconds
        var secFrac = smoothSec / 60.0;
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
        var hrAng = hrFrac * TWO_PI - HALF_PI;
        var minAng = minFrac * TWO_PI - HALF_PI;

        drawLumedFacetedHand(dc, cx, dcy, hrAng, rDial * 0.56, 13.0 * s, 5.6 * s, _effData, Cfg.dim(_effData, 0.52), _effSec, s, false);
        drawLumedFacetedHand(dc, cx, dcy, minAng, rDial * 0.82, 15.0 * s, 4.2 * s, WHITE, Cfg.lerp(_effSec, WHITE, 0.30), _effAcc, s, false);

        if (_showSeconds) {
            drawSweepSecondHand(dc, cx, dcy, secFrac * TWO_PI - HALF_PI, rDial * 0.88, 20.0 * s, s);
        }

        drawCenterPinion(dc, cx, dcy, (6 * s).toNumber(), s);
    }

    // ==================== STYLE 2 & 6: GRID DIGITAL (+ AMOLED BLACK GRID) ====================
    private function drawStyleGrid(dc as Dc, cx as Number, cy as Number, s as Float,
                                   smoothSec as Float, breath as Float, secPulse as Float,
                                   sheen as Float) as Void {
        drawArchitecturalBackdrop(dc, cx, cy, s, false);
        drawOrbitalBezel(dc, cx, cy, s, smoothSec, breath, false);

        // Date eyebrow with flanking accent ticks
        if (_showDate) {
            drawDateEyebrow(dc, cx, (43 * s).toNumber(), s);
        }

        // Oversized dual-tone hero digital clock (y=160*s)
        var ty = (160 * s).toNumber();
        var hf = pick(_heroTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var timeWs = timeTextWidths(dc, hf, 0);
        var hhW = timeWs[0];
        var mmW = timeWs[1];
        var colonGap = (22 * s).toNumber();
        var totalW = hhW + colonGap + mmW;
        var startX = cx - totalW / 2;
        var mmCx = startX + hhW + colonGap + mmW / 2;

        // Subtle luminous halo strictly behind digits in rich mode (never lighting up open canvas in pure black)
        if (_ambientGlow && !_pureBlack) {
            dc.setColor(_accDim28, CLEAR);
            dc.drawText(mmCx, ty + (2 * s).toNumber(), hf, _mmStr, JUST);
            dc.setColor(_secDim22, CLEAR);
            dc.drawText(startX + hhW / 2, ty + (2 * s).toNumber(), hf, _hhStr, JUST);
        }
        dc.setColor(_effData, CLEAR);
        dc.drawText(startX + hhW / 2, ty, hf, _hhStr, JUST);
        dc.setColor(_effAcc, CLEAR);
        dc.drawText(mmCx, ty, hf, _mmStr, JUST);

        // Sculpted twin-diamond colon pips pulsing in harmonic accent
        var colX = startX + hhW + colonGap / 2;
        var pipCol = Cfg.lerp(_effSec, _accBright, 0.35 + 0.65 * breath);
        var pipR = 4.2 * s;
        drawDiamond(dc, colX, ty - (16 * s).toNumber(), pipR, pipCol);
        drawDiamond(dc, colX, ty + (14 * s).toNumber(), pipR, pipCol);

        // Compact beveled seconds capsule with live 60s micro-progress bar
        if (_showSeconds) {
            var sx = startX + totalW + (31 * s).toNumber();
            var maxSx = (392 * s).toNumber();
            if (sx > maxSx) { sx = maxSx; }
            var bw = (46 * s).toNumber();
            var bh = (36 * s).toNumber();
            var bx = sx - bw / 2;
            var by = ty + (12 * s).toNumber() - bh / 2;
            var brad = (9 * s).toNumber();

            if (_pureBlack) {
                dc.setColor(BLACK, CLEAR);
                dc.fillRoundedRectangle(bx, by, bw, bh, brad);
                dc.setPenWidth(1);
                dc.setColor(_blackTileBorder, CLEAR);
                dc.drawRoundedRectangle(bx, by, bw, bh, brad);
            } else {
                dc.setColor(_tileFillBottom, CLEAR);
                dc.fillRoundedRectangle(bx, by, bw, bh, brad);
                dc.setColor(_tileFillTop, CLEAR);
                dc.fillRoundedRectangle(bx + 1, by + 1, bw - 2, bh / 2, brad - 1);
                dc.setPenWidth(1);
                dc.setColor(_tileBorderOuter, CLEAR);
                dc.drawRoundedRectangle(bx, by, bw, bh, brad);
            }
            dc.setColor(Cfg.lerp(_effAcc, _accBright, 0.35 * secPulse), CLEAR);
            dc.drawText(sx, by + (bh * 43) / 100, pick(_secFont, Graphics.FONT_XTINY), _secStr, JUST);

            // Live 60-second micro-bar inside bottom of seconds pill
            var sBarW = bw - (12 * s).toNumber();
            var sBarX = bx + (6 * s).toNumber();
            var sBarY = by + bh - (5 * s).toNumber();
            dc.setColor(_accDim28, CLEAR);
            dc.fillRoundedRectangle(sBarX, sBarY, sBarW, 2, 1);
            var sFill = (sBarW.toFloat() * Cfg.clamp01(smoothSec / 60.0)).toNumber();
            if (sFill > 2) {
                dc.setColor(_effSec, CLEAR);
                dc.fillRoundedRectangle(sBarX, sBarY, sFill, 2, 1);
            }
        }

        // Architectural horizon bridge with dual-tone pulse and gliding shimmer bead
        var ruleY = (216 * s).toNumber();
        var span = (158 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_mutedDim24, CLEAR);
        dc.drawLine(cx - span, ruleY, cx + span, ruleY);
        // End-cap vertical hairlines
        dc.setColor(_secDim40, CLEAR);
        dc.drawLine(cx - span, ruleY - (3 * s).toNumber(), cx - span, ruleY + (3 * s).toNumber());
        dc.drawLine(cx + span, ruleY - (3 * s).toNumber(), cx + span, ruleY + (3 * s).toNumber());

        var pHalf = ((34.0 + 24.0 * breath + 16.0 * secPulse) * s).toNumber();
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_effSec, CLEAR);
        dc.drawLine(cx - pHalf, ruleY, cx + pHalf, ruleY);
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(cx - (pHalf * 60) / 100, ruleY, cx + (pHalf * 60) / 100, ruleY);

        // Subtle living shimmer jewel gliding across active horizon bridge (skipped in edit mode, RC-5)
        if (!_editMode) {
            var shPos = (cx - pHalf) + ((2 * pHalf).toFloat() * sheen).toNumber();
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(shPos, ruleY, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        }

        // 1 (header capsule) + 3 + 2 sculpted mosaic tiles
        drawAllTiles(dc, s);
    }

    // ==================== STYLE 3 & 7: CHRONO ANALOG (+ AMOLED BLACK CHRONO) ====================
    private function drawStyleChrono(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float,
                                     breath as Float, sheen as Float) as Void {
        var rOut = (218 * s).toNumber();
        var rIn = (190 * s).toNumber();

        if (!_pureBlack) {
            // Layered horological dial backdrop + stepped brushed chapter ring
            dc.setColor(_bezelRingFill, CLEAR);
            dc.fillCircle(cx, cy, rOut);
            dc.setColor(_bgRing2, CLEAR);
            dc.fillCircle(cx, cy, rIn);
            dc.setColor(_bgRing3, CLEAR);
            dc.fillCircle(cx, cy, (160 * s).toNumber());
            dc.setColor(_bgRing4, CLEAR);
            dc.fillCircle(cx, cy, (124 * s).toNumber());
            dc.setColor(_bgRing5, CLEAR);
            dc.fillCircle(cx, cy, (84 * s).toNumber());

            if (_dialDetail == 0) {
                // Fine engraved concentric guilloche tracks + subtle 12-spoke dial crosshair
                dc.setPenWidth(1);
                dc.setColor(_dialSunburst, CLEAR);
                for (var sp = 0; sp < 12; sp++) {
                    var spa = (sp.toFloat() / 12.0) * TWO_PI;
                    dc.drawLine((cx + Math.cos(spa).toFloat() * 20.0 * s).toNumber(),
                                (cy + Math.sin(spa).toFloat() * 20.0 * s).toNumber(),
                                (cx + Math.cos(spa).toFloat() * (rIn - 6.0 * s)).toNumber(),
                                (cy + Math.sin(spa).toFloat() * (rIn - 6.0 * s)).toNumber());
                }
                dc.setColor(Cfg.lerp(_bgRing3, _effSec, 0.14), CLEAR);
                dc.drawCircle(cx, cy, (148 * s).toNumber());
                dc.drawCircle(cx, cy, (104 * s).toNumber());
                dc.drawCircle(cx, cy, (48 * s).toNumber());
            }

            // Stepped metallic outer and inner chapter ring bevels + subtle gliding sheen
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_bezelRimBright, CLEAR);
            dc.drawCircle(cx, cy, rOut);
            dc.setPenWidth(1);
            dc.setColor(_tileBorderOuter, CLEAR);
            dc.drawCircle(cx, cy, rIn);

            if (!_editMode) {
                var sheenDeg = (135.0 - sheen * 90.0).toNumber();
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_tileSpec, CLEAR);
                dc.drawArc(cx, cy, rOut, Graphics.ARC_CLOCKWISE, sheenDeg + 14, sheenDeg - 14);
            }
        } else {
            // Full AMOLED Black Chrono: exact #000000 canvas + crisp floating double hairline chapter rings
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_blackTileBorder, CLEAR);
            dc.drawCircle(cx, cy, rOut);
            dc.setPenWidth(1);
            dc.setColor(_accDim28, CLEAR);
            dc.drawCircle(cx, cy, rIn);
        }

        // 60 engraved railway ticks + 12 faceted luminous hour batons
        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            if (i % 5 == 0) {
                var isCard = (i % 15 == 0);
                if (i == 0) {
                    // Sculpted twin-baton 12 o'clock crown index with glowing core
                    var c12 = Cfg.lerp(_effAcc, WHITE, 0.28 * breath);
                    drawRadialBaton(dc, cx, cy, a - 0.022, rOut - 21.0 * s, rOut - 3.0 * s, 2.0 * s, c12);
                    drawRadialBaton(dc, cx, cy, a + 0.022, rOut - 21.0 * s, rOut - 3.0 * s, 2.0 * s, c12);
                } else {
                    var len = isCard ? 20.0 * s : 14.0 * s;
                    var hw = isCard ? 2.8 * s : 2.0 * s;
                    var col = isCard ? _effAcc : _effData;
                    drawRadialBaton(dc, cx, cy, a, rOut - len, rOut - 3.0 * s, hw, col);
                    // Luminous harmonic tip accent on cardinal batons
                    if (isCard) {
                        drawRadialBaton(dc, cx, cy, a, rOut - len - 2.0 * s, rOut - len + 3.0 * s, 1.3 * s, WHITE);
                    } else {
                        drawRadialBaton(dc, cx, cy, a, rOut - len, rOut - len + 3.0 * s, 1.2 * s, _effSec);
                    }
                }
            } else {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim42, CLEAR);
                dc.drawLine((cx + ca * (rOut - 7.0 * s)).toNumber(), (cy + sa * (rOut - 7.0 * s)).toNumber(),
                            (cx + ca * (rOut - 2.0 * s)).toNumber(), (cy + sa * (rOut - 2.0 * s)).toNumber());
            }
        }

        // Framed calendar aperture between 12 o'clock subdial and center pinion
        if (_showDate) {
            var dw = (116 * s).toNumber();
            var dh = (26 * s).toNumber();
            var dy = (128 * s).toNumber();
            var drad = (7 * s).toNumber();
            if (_pureBlack) {
                dc.setColor(BLACK, CLEAR);
                dc.fillRoundedRectangle(cx - dw / 2, dy - dh / 2, dw, dh, drad);
                dc.setPenWidth(1);
                dc.setColor(_blackTileBorder, CLEAR);
                dc.drawRoundedRectangle(cx - dw / 2, dy - dh / 2, dw, dh, drad);
            } else {
                dc.setColor(_tileFillBottom, CLEAR);
                dc.fillRoundedRectangle(cx - dw / 2, dy - dh / 2, dw, dh, drad);
                dc.setPenWidth(1);
                dc.setColor(_tileBorderOuter, CLEAR);
                dc.drawRoundedRectangle(cx - dw / 2, dy - dh / 2, dw, dh, drad);
                dc.setColor(_tileSpec, CLEAR);
                dc.drawLine(cx - dw / 2 + drad, dy - dh / 2 + 1, cx + dw / 2 - drad, dy - dh / 2 + 1);
            }
            dc.setColor(_effData, CLEAR);
            dc.drawText(cx, dy, pick(_tileLblFont, Graphics.FONT_XTINY), _dateText, JUST);
        }

        // 6 symmetrical orbital subdial complication modules (drawn beneath hands)
        drawAllTiles(dc, s);

        // Full-diameter architectural lumed hands with dark backing silhouette for instant readability
        var secFrac = smoothSec / 60.0;
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
        var hrAng = hrFrac * TWO_PI - HALF_PI;
        var minAng = minFrac * TWO_PI - HALF_PI;

        drawLumedFacetedHand(dc, cx, cy, hrAng, 110.0 * s, 20.0 * s, 6.8 * s, _effData, Cfg.dim(_effData, 0.54), _effSec, s, true);
        drawLumedFacetedHand(dc, cx, cy, minAng, 164.0 * s, 24.0 * s, 5.0 * s, WHITE, Cfg.lerp(_effSec, WHITE, 0.28), _effAcc, s, true);

        if (_showSeconds) {
            drawSweepSecondHand(dc, cx, cy, secFrac * TWO_PI - HALF_PI, 188.0 * s, 32.0 * s, s);
        }

        drawCenterPinion(dc, cx, cy, (8 * s).toNumber(), s);
    }

    // ==================== STYLE 4: MINIMAL EDITORIAL ====================
    private function drawStyleMinimal(dc as Dc, cx as Number, cy as Number, s as Float,
                                      smoothSec as Float, breath as Float, secPulse as Float) as Void {
        drawArchitecturalBackdrop(dc, cx, cy, s, false);

        // Precision double perimeter track + 12 jewel hour pips + gliding tapered comet arc
        var rOut = (219 * s).toNumber();
        var rIn = (211 * s).toNumber();
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_pureBlack ? _accDim28 : _mutedDim24, CLEAR);
        dc.drawCircle(cx, cy, rOut);
        dc.setPenWidth(1);
        dc.setColor(_mutedDim24, CLEAR);
        dc.drawCircle(cx, cy, rIn);

        for (var i = 0; i < 12; i++) {
            var px = (cx + _tickCos[i * 5] * rIn).toNumber();
            var py = (cy + _tickSin[i * 5] * rIn).toNumber();
            var isCard = (i % 3 == 0);
            dc.setColor(isCard ? _effAcc : _mutedDim65, CLEAR);
            dc.fillCircle(px, py, isCard ? ((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber()) : 1);
        }

        if (_showSeconds && !_editMode) {
            var degHead = 90.0 - (smoothSec / 60.0) * 360.0;
            var degTail = degHead + 36.0;
            var degMid = degHead + 18.0;
            if (_ambientGlow && !_pureBlack) {
                dc.setPenWidth((7 * s).toNumber() < 3 ? 3 : (7 * s).toNumber());
                dc.setColor(_accDim28, CLEAR);
                dc.drawArc(cx, cy, rOut, Graphics.ARC_CLOCKWISE, degTail.toNumber(), degHead.toNumber());
            }
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_secDim65, CLEAR);
            dc.drawArc(cx, cy, rOut, Graphics.ARC_CLOCKWISE, degTail.toNumber(), degMid.toNumber());
            dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
            dc.setColor(_effAcc, CLEAR);
            dc.drawArc(cx, cy, rOut, Graphics.ARC_CLOCKWISE, degMid.toNumber(), degHead.toNumber());

            // Leading luminous pearl
            var headRad = (smoothSec / 60.0) * TWO_PI - HALF_PI;
            var hx = (cx + Math.cos(headRad).toFloat() * rOut).toNumber();
            var hy = (cy + Math.sin(headRad).toFloat() * rOut).toNumber();
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(hx, hy, (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
        }

        // Date eyebrow with flanking delicate accent hairlines
        if (_showDate) {
            drawDateEyebrow(dc, cx, (132 * s).toNumber(), s);
        }

        // Giant editorial digital time centered between left/right edge pills
        var ty = (210 * s).toNumber();
        var mf = pick(_minTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var timeWs2 = timeTextWidths(dc, mf, 1);
        var hhW = timeWs2[0];
        var mmW = timeWs2[1];
        var colonGap = (22 * s).toNumber();
        var totalW = hhW + colonGap + mmW;
        var startX = cx - totalW / 2;

        dc.setColor(_effData, CLEAR);
        dc.drawText(startX + hhW / 2, ty, mf, _hhStr, JUST);

        var colX = startX + hhW + colonGap / 2;
        var pipCol = Cfg.lerp(_effSec, _accBright, 0.30 + 0.70 * breath);
        drawDiamond(dc, colX, ty - (18 * s).toNumber(), 4.5 * s, pipCol);
        drawDiamond(dc, colX, ty + (16 * s).toNumber(), 4.5 * s, pipCol);

        dc.setColor(WHITE, CLEAR);
        dc.drawText(startX + hhW + colonGap + mmW / 2, ty, mf, _mmStr, JUST);

        // Breathing harmonic horizon accent rule with center diamond jewel
        var lineY = (273 * s).toNumber();
        var halfLine = ((44.0 + 18.0 * breath + 10.0 * secPulse) * s).toNumber();
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_effSec, CLEAR);
        dc.drawLine(cx - halfLine, lineY, cx + halfLine, lineY);
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(cx - (halfLine * 58) / 100, lineY, cx + (halfLine * 58) / 100, lineY);
        drawDiamond(dc, cx, lineY, 3.6 * s, _accBright);

        if (_showSeconds) {
            dc.setColor(_lblCol, CLEAR);
            dc.drawText(cx, (296 * s).toNumber(), pick(_secFont, Graphics.FONT_XTINY), _secStr, JUST);
        }

        // 6 slim editorial glass perimeter tiles
        drawAllTiles(dc, s);
    }

    // ==================== SHARED RENDERING PRIMITIVES ====================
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

    private function drawOrbitalBezel(dc as Dc, cx as Number, cy as Number, s as Float,
                                      smoothSec as Float, breath as Float, accentHours as Boolean) as Void {
        var rOut = 224.0 * s;
        var rInner = 214.0 * s;

        if (!_pureBlack) {
            // Subtle architectural perimeter bezel tracks
            dc.setPenWidth(1);
            dc.setColor(_bezelRimBright, CLEAR);
            dc.drawCircle(cx, cy, rOut.toNumber());
            dc.setColor(_mutedDim24, CLEAR);
            dc.drawCircle(cx, cy, rInner.toNumber());
        } else {
            // Full AMOLED Black: single crisp floating perimeter hairline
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
                var col = (i == 0) ? Cfg.lerp(_effAcc, WHITE, 0.35 * breath) : _effAcc;
                drawRadialBaton(dc, cx, cy, a, rOut - 10.5 * s, rOut - 1.5 * s, 1.9 * s, col);
            } else if (isHr) {
                var colH = accentHours ? _secDim65 : _mutedDim65;
                drawRadialBaton(dc, cx, cy, a, rOut - 8.5 * s, rOut - 1.5 * s, 1.2 * s, colH);
            } else {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim24, CLEAR);
                dc.drawLine((cx + ca * (rOut - 4.5 * s)).toNumber(), (cy + sa * (rOut - 4.5 * s)).toNumber(),
                            (cx + ca * (rOut - 1.0 * s)).toNumber(), (cy + sa * (rOut - 1.0 * s)).toNumber());
            }
        }

        if (_showSeconds && !_editMode) {
            var rDot = 219.0 * s;
            var degHead = 90.0 - (smoothSec / 60.0) * 360.0;
            var degTail = degHead + 18.0;
            // Graceful luminous comet tail strictly on the orbital track
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_secDim65, CLEAR);
            dc.drawArc(cx, cy, rDot.toNumber(), Graphics.ARC_CLOCKWISE, degTail.toNumber(), degHead.toNumber());

            var secAng = (smoothSec / 60.0) * TWO_PI - HALF_PI;
            var dx = (cx + Math.cos(secAng).toFloat() * rDot).toNumber();
            var dy = (cy + Math.sin(secAng).toFloat() * rDot).toNumber();
            if (_ambientGlow && !_pureBlack) {
                dc.setColor(_accDim28, CLEAR);
                dc.fillCircle(dx, dy, (7 * s).toNumber() < 4 ? 4 : (7 * s).toNumber());
            }
            dc.setColor(_effAcc, CLEAR);
            dc.fillCircle(dx, dy, (4 * s).toNumber() < 3 ? 3 : (4 * s).toNumber());
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(dx, dy, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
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
        var icon = _slotIcons[idx];
        var hasBar = (_slotFracs[idx] >= 0.0);
        var dispFrac = _dispFracs[idx];
        var isLow = _slotLowBatt[idx];
        var barCol = isLow ? Cfg.LOW_BATT_RED : _effAcc;
        var barTailCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.70) : _effSec;
        var trackCol = isLow ? _lowDim25 : _accDim28;
        var valCol = isLow ? Cfg.LOW_BATT_RED : _effData;
        var iconCol = isLow ? Cfg.LOW_BATT_RED : ((idx % 2 == 0) ? _effAcc : _effSec);

        if (_tileFrames) {
            if (_pureBlack) {
                // Full AMOLED Black: exact #000000 tile interior framed by crisp luminous hairlines
                dc.setColor(BLACK, CLEAR);
                dc.fillRoundedRectangle(x, y, w, h, rad);
                dc.setPenWidth(1);
                var bCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.75) : _blackTileBorder;
                dc.setColor(bCol, CLEAR);
                dc.drawRoundedRectangle(x, y, w, h, rad);

                // Crisp top-edge specular accent glint directly on top border
                var spPad = (rad > 6) ? rad : 6;
                if (w > spPad * 2 + 8) {
                    dc.setColor(isLow ? Cfg.LOW_BATT_RED : _blackTileSpec, CLEAR);
                    dc.drawLine(x + spPad, y, x + w - spPad, y);
                }
            } else {
                // Rich Architectural: recessed shadow + two-tone glass-ceramic bevel + double border + specular rim
                dc.setColor(0x04070C, CLEAR);
                dc.fillRoundedRectangle(x - 1, y - 1, w + 2, h + 2, rad + 1);

                var botFill = (variant == 4) ? Cfg.lerp(0x0B111B, _effSec, 0.05) : _tileFillBottom;
                var topFill = (variant == 4) ? Cfg.lerp(0x131D2D, _effAcc, 0.07) : _tileFillTop;
                dc.setColor(botFill, CLEAR);
                dc.fillRoundedRectangle(x, y, w, h, rad);

                // Upper glass sheen band cleanly inset inside tile curvature (zero corner bleed)
                if (variant == 1) {
                    var capInset = (rad * 45) / 100;
                    var topH1 = (h * 38) / 100;
                    if (w > capInset * 2 + 12 && topH1 > 6) {
                        dc.setColor(topFill, CLEAR);
                        dc.fillRoundedRectangle(x + capInset, y + 2, w - capInset * 2, topH1, topH1 / 2);
                    }
                } else {
                    var topH = (h * 42) / 100;
                    var shRad = (rad > 2) ? (rad - 2) : rad;
                    if (shRad > topH / 2) { shRad = topH / 2; }
                    if (topH > 8 && w > 8) {
                        dc.setColor(topFill, CLEAR);
                        dc.fillRoundedRectangle(x + 2, y + 2, w - 4, topH, shRad);
                    }
                }

                // Recessed inner shadow rim + crisp metallic-accent outer border
                dc.setPenWidth(1);
                dc.setColor(_tileBorderInner, CLEAR);
                dc.drawRoundedRectangle(x + 1, y + 1, w - 2, h - 2, (rad > 1) ? (rad - 1) : rad);

                var outerCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.72)
                                     : ((variant == 4) ? Cfg.lerp(_tileBorderOuter, _effSec, 0.25) : _tileBorderOuter);
                dc.setColor(outerCol, CLEAR);
                dc.drawRoundedRectangle(x, y, w, h, rad);

                // Top-edge specular glass highlight
                var spPad2 = (rad > 6) ? rad : 6;
                if (w > spPad2 * 2 + 8) {
                    dc.setColor(isLow ? Cfg.LOW_BATT_RED : Cfg.dim(_tileSpec, 0.76), CLEAR);
                    dc.drawLine(x + spPad2, y + 1, x + w - spPad2, y + 1);
                }

                // Chrono subdial subtle inner architectural ring
                if (variant == 3 && w > 20 && h > 20) {
                    dc.setColor(Cfg.dim(_effSec, 0.20), CLEAR);
                    dc.drawRoundedRectangle(x + 3, y + 3, w - 6, h - 6, (rad > 3) ? (rad - 3) : rad);
                }
            }
        }

        var fonts = chooseTileFonts(val, w, variant);
        var vf = fonts[0];
        var lf = fonts[1];
        var useCompact = tileUseCompact(val, w, variant);
        var mcx = x + w / 2;

        // Guard against unusually wide values (e.g. "1842m", "STORM") crowding rounded tile borders
        var maxValW = (variant == 1) ? ((w * 48) / 100) : (w - (14 * s).toNumber());
        if (!useCompact && textWidthCached(dc, idx, 0, val, vf) > maxValW) {
            vf = pick(_tileValCompactFont, Graphics.FONT_XTINY);
            useCompact = true;
        }

        if (variant == 1) {
            // Horizontal crown capsule: [icon] [LABEL] ... [VALUE] + bottom luminous bar
            var midY = hasBar ? (y + (h * 41) / 100) : (y + h / 2);
            var compactVf1 = pick(_tileValCompactFont, Graphics.FONT_XTINY);
            var valCx1 = x + (w * 72) / 100;
            var rightPad1 = (10 * s).toNumber();
            var vw1 = textWidthCached(dc, idx, 0, val, vf);
            if (vf != compactVf1 && (vw1 > (60 * s).toNumber() || valCx1 + vw1 / 2 > x + w - rightPad1)) {
                vf = compactVf1;
                vw1 = textWidthCached(dc, idx, 2, val, vf);
            }
            if (valCx1 + vw1 / 2 > x + w - rightPad1) {
                valCx1 = x + w - rightPad1 - vw1 / 2;
            }
            var icX1 = x + (w * 14) / 100;
            if (icon != Cfg.ICON_NONE) {
                drawMicroIcon(dc, icon, icX1, midY, s, iconCol);
            }
            var iconW1 = (icon != Cfg.ICON_NONE) ? (11 * s).toNumber() : 0;
            var lblMinX1 = icX1 + iconW1 + (4 * s).toNumber();
            if (icon == Cfg.ICON_NONE) { lblMinX1 = x + (8 * s).toNumber(); }
            var gap1 = (6 * s).toNumber();
            var lw1 = textWidthCached(dc, idx, 1, lbl, lf);
            var valLeft1 = valCx1 - vw1 / 2;
            if (lw1 <= valLeft1 - gap1 - lblMinX1) {
                var lblCx1 = x + (w * 35) / 100;
                if (lblCx1 - lw1 / 2 < lblMinX1) { lblCx1 = lblMinX1 + lw1 / 2; }
                if (lblCx1 + lw1 / 2 > valLeft1 - gap1) { lblCx1 = valLeft1 - gap1 - lw1 / 2; }
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(lblCx1, midY, lf, lbl, JUST);
            }
            dc.setColor(valCol, CLEAR);
            dc.drawText(valCx1, midY, vf, val, JUST);
        } else if (variant == 2) {
            // Tall side wing card: [icon] top, bold [VALUE] center, [LABEL] below, luminous bar bottom
            var icY = y + (h * 17) / 100;
            var valY = hasBar ? (y + (h * 44) / 100) : (y + (h * 46) / 100);
            var lblY = hasBar ? (y + (h * 72) / 100) : (y + (h * 75) / 100);
            if (icon != Cfg.ICON_NONE) {
                drawMicroIcon(dc, icon, mcx, icY, s, iconCol);
            }
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, vf, val, JUST);
            dc.setColor(_lblCol, CLEAR);
            dc.drawText(mcx, lblY, lf, lbl, JUST);
        } else {
            // Standard vertical mosaic card (0), Chrono subdial (3), or Minimal slim pill (4)
            var isSlim = (variant == 4);
            var isSubdial = (variant == 3);
            var valY = hasBar
                ? (y + (h * (isSlim ? 29 : (isSubdial ? 30 : 30))) / 100)
                : (y + (h * 37) / 100);
            var lblY = hasBar
                ? (y + (h * (isSlim ? 67 : (isSubdial ? 68 : 68))) / 100)
                : (y + (h * 73) / 100);
            var useVf = isSlim ? pick(_tileValCompactFont, Graphics.FONT_XTINY) : vf;
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, useVf, val, JUST);

            // Optically centered [micro-icon + label] pair
            var lw = textWidthCached(dc, idx, 1, lbl, lf);
            var hasIcon = (icon != Cfg.ICON_NONE && w >= (88 * s).toNumber());
            if (hasIcon) {
                var icW = (11 * s).toNumber();
                var icGap = (4 * s).toNumber();
                var pairX = mcx - (icW + icGap + lw) / 2;
                var icX = pairX + icW / 2;
                var tx = pairX + icW + icGap + lw / 2;
                drawMicroIcon(dc, icon, icX, lblY, s * 0.90, iconCol);
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(tx, lblY, lf, lbl, JUST);
            } else {
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(mcx, lblY, lf, lbl, JUST);
            }
        }

        // Dual-tone luminous progress bar with glowing leading tip
        if (hasBar && _tileFrames) {
            var pad = (variant == 1) ? (w * 15) / 100 : (w * 17) / 100;
            var barW = w - pad * 2;
            var barH = (3 * s).toNumber();
            if (barH < 2) { barH = 2; }
            var barInset = (variant == 4 || (variant == 1 && h <= (40 * s).toNumber())) ? (6 * s).toNumber() : (7 * s).toNumber();
            var barY = y + h - barInset;
            if (barW > 8) {
                dc.setColor(trackCol, CLEAR);
                dc.fillRoundedRectangle(x + pad, barY, barW, barH, 1);
                var fillW = (barW.toFloat() * Cfg.clamp01(dispFrac)).toNumber();
                if (fillW > 2) {
                    dc.setColor(barTailCol, CLEAR);
                    dc.fillRoundedRectangle(x + pad, barY, fillW, barH, 1);
                    var headW = (fillW > 6) ? (fillW * 56) / 100 : fillW;
                    dc.setColor(barCol, CLEAR);
                    dc.fillRoundedRectangle(x + pad + (fillW - headW), barY, headW, barH, 1);
                    // Bright luminous spark tip
                    if (fillW >= 4) {
                        dc.setColor(WHITE, CLEAR);
                        dc.fillRectangle(x + pad + fillW - 2, barY, 2, barH);
                    }
                }
            }
        }
    }

    // Crisp vector micro-icons (zero bitmaps, zero heap allocations, ~1.25x enlarged for AMOLED clarity)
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

    // Elevated horological faceted hand with drop shadow / backing halo + glowing central lume inlay
    private function drawLumedFacetedHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                          len as Float, tail as Float, hw as Float,
                                          colLight as Number, colDark as Number, lumeCol as Number,
                                          s as Float, heavyHalo as Boolean) as Void {
        if (heavyHalo) {
            drawFacetedHand(dc, cx, cy, ang, len + 2.0 * s, tail + 2.0 * s, hw + 2.0 * s, BLACK, BLACK);
        } else if (!_pureBlack) {
            drawFacetedHand(dc, cx + (1 * s).toNumber(), cy + (2 * s).toNumber(), ang, len, tail, hw + 0.5 * s, 0x04070C, 0x04070C);
        }
        drawFacetedHand(dc, cx, cy, ang, len, tail, hw, colLight, colDark);

        // Luminous central spine inlay
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var lStart = len * 0.16;
        var lEnd = len * 0.72;
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(lumeCol, CLEAR);
        dc.drawLine((cx + ca * lStart).toNumber(), (cy + sa * lStart).toNumber(),
                    (cx + ca * lEnd).toNumber(), (cy + sa * lEnd).toNumber());
    }

    private function drawSweepSecondHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                         len as Float, tail as Float, s as Float) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var tx = (cx + ca * len).toNumber();
        var ty = (cy + sa * len).toNumber();
        var bx = (cx - ca * tail).toNumber();
        var by = (cy - sa * tail).toNumber();
        var ringX = (cx - ca * (tail * 0.72)).toNumber();
        var ringY = (cy - sa * (tail * 0.72)).toNumber();

        if (_ambientGlow && !_pureBlack) {
            dc.setPenWidth((5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
            dc.setColor(_accDim28, CLEAR);
            dc.drawLine(bx, by, tx, ty);
        }
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(bx, by, tx, ty);

        // Sculpted hollow counterweight ring on tail
        var cwR = (3.5 * s).toNumber();
        if (cwR < 3) { cwR = 3; }
        dc.setColor(_effAcc, CLEAR);
        dc.fillCircle(ringX, ringY, cwR);
        dc.setColor(BLACK, CLEAR);
        dc.fillCircle(ringX, ringY, (cwR > 2) ? (cwR - 2) : 1);

        // Luminous needle tip pearl
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(tx, ty, (2.5 * s).toNumber() < 2 ? 2 : (2.5 * s).toNumber());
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
            var rDial = 136.0 * s;
            for (var i = 0; i < 12; i++) {
                var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
                var ca = Math.cos(a).toFloat();
                var sa = Math.sin(a).toFloat();
                var len = (i % 3 == 0) ? 12.0 * s : 6.0 * s;
                dc.setPenWidth((i % 3 == 0) ? 2 : 1);
                dc.setColor((i == 0) ? _accDim48 : _mutedDim42, CLEAR);
                dc.drawLine((ax + ca * (rDial - len)).toNumber(), (ay + sa * (rDial - len)).toNumber(),
                            (ax + ca * rDial).toNumber(), (ay + sa * rDial).toNumber());
            }
            var minFrac = ct.min.toFloat() / 60.0;
            var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
            drawFacetedHand(dc, ax, ay, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 12.0 * s, 5.2 * s, _dataDim55, _dataDim34);
            drawFacetedHand(dc, ax, ay, minFrac * TWO_PI - HALF_PI, rDial * 0.84, 14.0 * s, 3.8 * s, _accDim48, _secDim22);
            dc.setColor(_accDim48, CLEAR);
            dc.fillCircle(ax, ay, (5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
            dc.setColor(BLACK, CLEAR);
            dc.fillCircle(ax, ay, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());

            if (_aodContent == 0) {
                var batt = System.getSystemStats().battery.toNumber();
                var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
                dc.setColor(_mutedDim42, CLEAR);
                dc.drawText(ax, ay + (166 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
            }
        } else {
            var tf = pick(_aodTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
            dc.setColor(_dataDim55, CLEAR);
            dc.drawText(ax, ay - (12 * s).toNumber(), tf, _timeStr, JUST);

            dc.setPenWidth(1);
            dc.setColor(_accDim48, CLEAR);
            dc.drawLine(ax - (48 * s).toNumber(), ay + (46 * s).toNumber(), ax + (48 * s).toNumber(), ay + (46 * s).toNumber());

            if (_aodContent == 0) {
                var batt = System.getSystemStats().battery.toNumber();
                var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
                dc.setColor(_mutedDim42, CLEAR);
                dc.drawText(ax, ay + (76 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
            }
        }
    }
}
