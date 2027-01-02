import Toybox.Application;
import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Prisma: flagship kinetic glass & prismatic light refraction watch face for Garmin fenix 8 AMOLED (454x454).
// Features 5 native on-watch styles (Prism Editorial, Stained Glass Stack, Spectral Wave, Facet Chrono,
// and Full AMOLED Black #000000 Prism), 6 native configurable complication cards (WatchFaceConfig API 5.1.0),
// 16 tri-spectral dispersion accent palettes + 10 data colors, official Hold-to-Launch via Complications.exitTo,
// drift-free ~15 fps High-Power motion with zero per-frame allocations, and burn-in-safe 0-px-diff Always-On Display.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67;      // ~15 fps (safely above Garmin's 50 ms minimum)
    private const BREATH_PERIOD_MS = 3400;
    private const WAVE_PERIOD_MS = 4600;
    private const SHEEN_PERIOD_MS = 5200;
    private const BAR_ANIM_MS = 650;
    private const SEC_PULSE_MS = 580;
    private const TWO_PI = 6.283185307179586;
    private const PI = 3.141592653589793;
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

    // Native WatchFaceConfig state
    private var _style as Number = Cfg.DEFAULT_STYLE;
    private var _acc as Number = Cfg.DEFAULT_ACCENT;
    private var _dataCol as Number = Cfg.DEFAULT_DATA;
    private var _slotCompIds as Array<Complications.Id?>;

    // Resolved tri-spectral palette (honors companion ColorTheme preset & Pure AMOLED Black override)
    private var _effAcc as Number = Cfg.DEFAULT_ACCENT;
    private var _effSec as Number = Cfg.DEFAULT_SECONDARY;
    private var _effTert as Number = Cfg.DEFAULT_TERTIARY;
    private var _effData as Number = Cfg.DEFAULT_DATA;
    private var _pureBlack as Boolean = false;

    // Pre-computed spectral color cache (zero per-frame recomputation)
    private var _accBright as Number = 0;
    private var _accDim55 as Number = 0;
    private var _accDim35 as Number = 0;
    private var _accDim22 as Number = 0;
    private var _secDim62 as Number = 0;
    private var _secDim38 as Number = 0;
    private var _secDim22 as Number = 0;
    private var _tertBright as Number = 0;
    private var _tertDim60 as Number = 0;
    private var _tertDim36 as Number = 0;
    private var _tertDim22 as Number = 0;
    private var _dataDim55 as Number = 0;
    private var _dataDim34 as Number = 0;
    private var _lblCol as Number = 0;
    private var _mutedDim65 as Number = 0;
    private var _mutedDim42 as Number = 0;
    private var _mutedDim24 as Number = 0;
    private var _lowDim25 as Number = 0;

    // Frosted optical glass & refraction plane colors (never painted when _pureBlack is true)
    private var _bgVoid1 as Number = 0;
    private var _bgVoid2 as Number = 0;
    private var _bgVoid3 as Number = 0;
    private var _planeAcc as Number = 0;
    private var _planeSec as Number = 0;
    private var _planeTert as Number = 0;
    private var _stainedAcc as Number = 0;
    private var _stainedSec as Number = 0;
    private var _stainedTert as Number = 0;
    private var _stainedDeep as Number = 0;
    private var _glassFillBot as Number = 0;
    private var _glassFillTop as Number = 0;
    private var _glassBorderOuter as Number = 0;
    private var _glassBorderInner as Number = 0;
    private var _bevelLeft as Number = 0;
    private var _bevelRight as Number = 0;
    private var _dialBase as Number = 0;
    private var _dialFacetA as Number = 0;
    private var _dialFacetB as Number = 0;
    private var _dialFacetC as Number = 0;
    private var _blackBorderA as Number = 0;
    private var _blackBorderB as Number = 0;

    // Companion Connect IQ settings cache (exact keys from properties.xml)
    private var _colorTheme as Number = Cfg.THEME_ON_WATCH;
    private var _refractionIntensity as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _glassFrames as Boolean = true;
    private var _ambientGlow as Boolean = true;
    private var _calGoal as Number = 2400;
    private var _hrMax as Number = 190;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Screen geometry & pre-allocated complication buffers
    private var _screenW as Number = 454;
    private var _slotRects as Array<Array<Number>>;
    private var _slotVals as Array<String>;
    private var _slotLbls as Array<String>;
    private var _slotFracs as Array<Float>;
    private var _slotLowBatt as Array<Boolean>;
    private var _slotIcons as Array<Number>;

    // Smooth cubic ease-out bar animation buffers
    private var _barAnimStartMs as Number = -1;
    private var _barsAnimating as Boolean = false;
    private var _dispFracs as Array<Float>;
    private var _startFracs as Array<Float>;

    // Cached clock & date strings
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

    // Cached vector fonts
    private var _fontW as Number = -1;
    private var _heroTimeFont as VectorFont? = null;
    private var _stackTimeFont as VectorFont? = null;
    private var _waveTimeFont as VectorFont? = null;
    private var _insetTimeFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _tileValFont as VectorFont? = null;
    private var _tileValCompactFont as VectorFont? = null;
    private var _tileLblFont as VectorFont? = null;
    private var _aodTimeFont as VectorFont? = null;

    // Pre-allocated polygon scratch buffers (zero per-frame allocations)
    // Cached text widths (RC-7): slot widths per refresh/config, time/date per minute
    private var _txtWCache as Array<String>;
    private var _txtWCacheFontW as Array<Number>;
    private var _txtWCacheVals as Array<Number>;
    private var _timeWHH as Array<Number>;
    private var _timeWMM as Array<Number>;
    private var _timeWKeys as Array<Number>;
    private var _dateWCache as Number = -1;
    private var _dateWKey as Number = -1;
    private var _secWCache as Number = -1;
    private var _secWKey as Number = -1;

    // Precomputed 60-tick trig table
    private var _tickCos as Array<Float>;
    private var _tickSin as Array<Float>;

    // Precomputed wave-ribbon trig tables (33 points, freqs 2.0 / 2.35 / 1.75)
    private var _waveEnv as Array<Float>;
    private var _waveSinA as Array<Float>;
    private var _waveCosA as Array<Float>;
    private var _waveSinB as Array<Float>;
    private var _waveCosB as Array<Float>;
    private var _waveSinC as Array<Float>;
    private var _waveCosC as Array<Float>;

    private var _facetA as Array<Array<Numeric>>;
    private var _facetB as Array<Array<Numeric>>;
    private var _batonPts as Array<Array<Numeric>>;
    private var _triPts as Array<Array<Numeric>>;
    private var _quadPts as Array<Array<Numeric>>;
    private var _diamondPts as Array<Array<Numeric>>;
    private var _octPts as Array<Array<Numeric>>;
    private var _highlightDrawable as TileHighlightDrawable;

    function initialize(editMode as Boolean, configId as WatchFaceConfig.Id?) {
        WatchFace.initialize();
        _editMode = editMode;
        _configId = configId;
        _animAnchorMs = System.getTimer();
        _secAnchorMs = _animAnchorMs;

        _slotCompIds = [null, null, null, null, null, null];
        _slotRects = [
            [0, 0, 114, 62, 14, 0],
            [0, 0, 114, 62, 14, 0],
            [0, 0, 114, 62, 14, 0],
            [0, 0, 114, 62, 14, 0],
            [0, 0, 114, 62, 14, 0],
            [0, 0, 114, 62, 14, 0]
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
        _waveEnv = [] as Array<Float>;
        _waveSinA = [] as Array<Float>;
        _waveCosA = [] as Array<Float>;
        _waveSinB = [] as Array<Float>;
        _waveCosB = [] as Array<Float>;
        _waveSinC = [] as Array<Float>;
        _waveCosC = [] as Array<Float>;
        for (var wi = 0; wi <= 32; wi++) {
            var wu = wi.toFloat() / 32.0;
            _waveEnv.add(Math.sin(wu * PI).toFloat());
            _waveSinA.add(Math.sin(wu * 2.0 * TWO_PI).toFloat());
            _waveCosA.add(Math.cos(wu * 2.0 * TWO_PI).toFloat());
            _waveSinB.add(Math.sin(wu * 2.35 * TWO_PI).toFloat());
            _waveCosB.add(Math.cos(wu * 2.35 * TWO_PI).toFloat());
            _waveSinC.add(Math.sin(wu * 1.75 * TWO_PI).toFloat());
            _waveCosC.add(Math.cos(wu * 1.75 * TWO_PI).toFloat());
        }

        _facetA = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _facetB = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _batonPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _triPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _quadPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _diamondPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _octPts = [
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0],
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]
        ];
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
            _effTert = preset[2];
            _effData = preset[3];
        } else {
            _effAcc = _acc;
            _effSec = Cfg.harmonicSecondary(_acc);
            _effTert = Cfg.harmonicTertiary(_acc);
            _effData = _dataCol;
        }

        _accBright = Cfg.lerp(_effAcc, WHITE, 0.45);
        _accDim55 = Cfg.dim(_effAcc, 0.55);
        _accDim35 = Cfg.dim(_effAcc, 0.35);
        _accDim22 = Cfg.dim(_effAcc, 0.22);

        _secDim62 = Cfg.dim(_effSec, 0.62);
        _secDim38 = Cfg.dim(_effSec, 0.38);
        _secDim22 = Cfg.dim(_effSec, 0.22);

        _tertBright = Cfg.lerp(_effTert, WHITE, 0.42);
        _tertDim60 = Cfg.dim(_effTert, 0.60);
        _tertDim36 = Cfg.dim(_effTert, 0.36);
        _tertDim22 = Cfg.dim(_effTert, 0.22);

        _dataDim55 = Cfg.dim(_effData, 0.55);
        _dataDim34 = Cfg.dim(_effData, 0.34);

        _lblCol = _pureBlack ? Cfg.lerp(Cfg.MUTED_LABEL, WHITE, 0.25) : Cfg.lerp(Cfg.MUTED_LABEL, _effSec, 0.18);
        _mutedDim65 = Cfg.dim(_lblCol, 0.80);
        _mutedDim42 = Cfg.dim(_lblCol, 0.56);
        _mutedDim24 = Cfg.dim(_lblCol, 0.30);
        _lowDim25 = Cfg.dim(Cfg.LOW_BATT_RED, 0.25);

        // Rich optical crystal surfaces (strictly skipped whenever _pureBlack is true)
        _bgVoid1 = Cfg.lerp(0x04060D, _effSec, 0.04);
        _bgVoid2 = Cfg.lerp(0x070B16, _effAcc, 0.05);
        _bgVoid3 = Cfg.lerp(0x0A1020, _effSec, 0.06);

        var planeMix = (_refractionIntensity == 0) ? 0.12 : 0.07;
        _planeAcc = Cfg.lerp(0x080D18, _effAcc, planeMix);
        _planeSec = Cfg.lerp(0x080D18, _effSec, planeMix);
        _planeTert = Cfg.lerp(0x080D18, _effTert, planeMix);

        var stainMix = (_refractionIntensity == 0) ? 0.18 : 0.10;
        _stainedAcc = Cfg.lerp(0x090E1B, _effAcc, stainMix);
        _stainedSec = Cfg.lerp(0x090E1B, _effSec, stainMix);
        _stainedTert = Cfg.lerp(0x090E1B, _effTert, stainMix);
        _stainedDeep = Cfg.lerp(0x070A14, _effSec, 0.08);

        _glassFillBot = Cfg.lerp(Cfg.GLASS_BASE, _effSec, 0.08);
        _glassFillTop = Cfg.lerp(Cfg.GLASS_TOP, _effAcc, 0.10);
        _glassBorderOuter = Cfg.lerp(0x2B3D59, _effAcc, 0.36);
        _glassBorderInner = Cfg.lerp(0x060911, _effSec, 0.06);
        _bevelLeft = Cfg.lerp(_effAcc, WHITE, 0.36);
        _bevelRight = Cfg.lerp(_effTert, WHITE, 0.32);

        _dialBase = Cfg.lerp(0x0A101D, _effSec, 0.06);
        _dialFacetA = Cfg.lerp(0x101A2D, _effAcc, 0.11);
        _dialFacetB = Cfg.lerp(0x0F1729, _effSec, 0.10);
        _dialFacetC = Cfg.lerp(0x101627, _effTert, 0.10);

        // Electric dual-spectrum borders for Full AMOLED Black mode (interior stays exact #000000)
        _blackBorderA = Cfg.lerp(Cfg.dim(_effAcc, 0.78), _effSec, 0.20);
        _blackBorderB = Cfg.lerp(_effTert, _effSec, 0.35);
    }

    public function refreshAppSettings() as Void {
        // RC-9: in edit mode never re-read Properties once loaded.
        if (_editMode && _appSettingsLoaded) { return; }
        var nColorTheme = Cfg.num("ColorTheme", Cfg.THEME_ON_WATCH);
        var nRefractionIntensity = Cfg.num("RefractionIntensity", 0);
        var nTimeFormat = Cfg.num("TimeFormat", 0);
        var nShowSeconds = Cfg.flag("ShowSeconds", true);
        var nShowDate = Cfg.flag("ShowDate", true);
        var nDateFormat = Cfg.num("DateFormat", 0);
        var nGlassFrames = Cfg.flag("GlassFrames", true);
        var nAmbientGlow = Cfg.flag("AmbientGlow", true);
        var nCalGoal = Cfg.num("CalGoal", 2400);
        var nHrMax = Cfg.num("HrMax", 190);
        var nAodContent = Cfg.num("AodContent", 0);
        var nBurnInShift = Cfg.flag("BurnInShift", true);
        var changed = !_appSettingsLoaded || nColorTheme != _colorTheme || nRefractionIntensity != _refractionIntensity || nTimeFormat != _timeFormat || nShowSeconds != _showSeconds || nShowDate != _showDate || nDateFormat != _dateFormat || nGlassFrames != _glassFrames || nAmbientGlow != _ambientGlow || nCalGoal != _calGoal || nHrMax != _hrMax || nAodContent != _aodContent || nBurnInShift != _burnInShift;
        _colorTheme = nColorTheme;
        _refractionIntensity = nRefractionIntensity;
        _timeFormat = nTimeFormat;
        _showSeconds = nShowSeconds;
        _showDate = nShowDate;
        _dateFormat = nDateFormat;
        _glassFrames = nGlassFrames;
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

    private function tileUseCompact(val as String, w as Number, variant as Number) as Boolean {
        var isNarrow = (w <= (104 * _screenW / 454));
        var isWide = (variant == 1 || variant == 5);
        return ((val.length() >= 5 && (isNarrow || isWide)) || val.length() >= 6);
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
        var isChamfer = (_style == Cfg.STYLE_FACET);

        _highlightDrawable.configure(
            rect, val, lbl, frac, _effAcc, _effSec, _effTert, valCol,
            _pureBlack, isChamfer, vf, lf
        );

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
    public function getTertiaryColor() as Number { return _effTert; }
    public function getDataColor() as Number { return _effData; }
    public function getLabelColor() as Number { return _lblCol; }
    public function getMutedDim65() as Number { return _mutedDim65; }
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

    private function secTextWidth(dc as Dc, sf as FontType) as Number {
        var key = _lastSecStrVal + _fontW * 10000;
        if (_secWKey == key && _secWCache >= 0) {
            return _secWCache;
        }
        var w = dc.getTextWidthInPixels(_secStr, sf);
        _secWCache = w;
        _secWKey = key;
        return w;
    }

    private function loadFonts(w as Number) as Void {
        if (w == _fontW) { return; }
        _fontW = w;
        if (!(Graphics has :getVectorFont)) { return; }
        _heroTimeFont = vfont(true, 96.0, w);
        _stackTimeFont = vfont(true, 98.0, w);
        _waveTimeFont = vfont(true, 86.0, w);
        _insetTimeFont = vfont(true, Cfg.FONT_INSET_TIME, w);
        _secFont = vfont(true, Cfg.FONT_SEC, w);
        _dateFont = vfont(true, Cfg.FONT_DATE, w);
        _tileValFont = vfont(true, Cfg.FONT_TILE_VAL, w);
        _tileValCompactFont = vfont(true, Cfg.FONT_TILE_VAL_COMPACT, w);
        _tileLblFont = vfont(true, Cfg.FONT_TILE_LBL, w);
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
        if (timeKey != _lastDateKey) {
            _lastDateKey = timeKey;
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
        var wavePhase = _editMode ? 1.05 : (((animMs % WAVE_PERIOD_MS).toFloat() / WAVE_PERIOD_MS.toFloat()) * TWO_PI);
        var sheen = _editMode ? 0.38 : ((animMs % SHEEN_PERIOD_MS).toFloat() / SHEEN_PERIOD_MS.toFloat());

        // Start cleanly from pure OLED black (#000000)
        dc.setColor(WHITE, BLACK);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        var baseStyle = Cfg.baseLayoutStyle(_style);
        if (baseStyle == Cfg.STYLE_STAINED) {
            drawStyleStained(dc, cx, cy, s, smoothSec, breath, secPulse, sheen);
        } else if (baseStyle == Cfg.STYLE_WAVE) {
            drawStyleWave(dc, cx, cy, s, smoothSec, breath, wavePhase, secPulse, sheen);
        } else if (baseStyle == Cfg.STYLE_FACET) {
            drawStyleFacet(dc, cx, cy, s, ct, smoothSec, breath, sheen);
        } else {
            drawStyleEditorial(dc, cx, cy, s, smoothSec, breath, wavePhase, secPulse, sheen);
        }
    }

    // ==================== PRISMATIC BEZEL & ORBITING SPECTRAL ARC ====================
    private function drawPrismaticBezel(dc as Dc, cx as Number, cy as Number, s as Float,
                                        smoothSec as Float, breath as Float) as Void {
        var rOut = 223.0 * s;
        var rTick = 221.0 * s;

        if (_pureBlack) {
            // Pure AMOLED Black: razor-thin outer guide track directly on #000000
            dc.setPenWidth(1);
            dc.setColor(_accDim22, CLEAR);
            dc.drawCircle(cx, cy, rTick.toNumber());
        } else {
            dc.setPenWidth(1);
            dc.setColor(Cfg.lerp(0x1D2940, _effSec, 0.25), CLEAR);
            dc.drawCircle(cx, cy, rOut.toNumber());
            dc.setColor(_mutedDim24, CLEAR);
            dc.drawCircle(cx, cy, (214 * s).toNumber());
        }

        // 60 fine optical calibration ticks + 4 tri-spectral cardinal prism chevrons
        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            if (i % 15 == 0) {
                var cCol = _effAcc;
                if (i == 0) { cCol = Cfg.lerp(_effAcc, WHITE, 0.30 * breath); }
                else if (i == 30) { cCol = _effTert; }
                else { cCol = _effSec; }
                drawRadialBaton(dc, cx, cy, a, rTick - 9.5 * s, rTick - 1.0 * s, 2.0 * s, cCol);
            } else if (i % 5 == 0) {
                var hCol = (i % 10 == 0) ? _secDim62 : _mutedDim65;
                drawRadialBaton(dc, cx, cy, a, rTick - 7.0 * s, rTick - 1.5 * s, 1.1 * s, hCol);
            } else if (!_pureBlack || (i % 2 == 0)) {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim24, CLEAR);
                dc.drawLine((cx + ca * (rTick - 4.0 * s)).toNumber(), (cy + sa * (rTick - 4.0 * s)).toNumber(),
                            (cx + ca * (rTick - 1.0 * s)).toNumber(), (cy + sa * (rTick - 1.0 * s)).toNumber());
            }
        }

        // Kinetic traveling tri-spectral arc pulse along outer bezel rim
        if (_showSeconds && !_editMode) {
            var rArc = (221 * s).toNumber();
            var degHead = 90.0 - (smoothSec / 60.0) * 360.0;
            var degMid1 = degHead + 15.0;
            var degMid2 = degHead + 32.0;
            var degTail = degHead + 48.0;

            if (_ambientGlow && !_pureBlack) {
                dc.setPenWidth((6 * s).toNumber() < 3 ? 3 : (6 * s).toNumber());
                dc.setColor(_accDim22, CLEAR);
                dc.drawArc(cx, cy, rArc, Graphics.ARC_CLOCKWISE, degMid2.toNumber(), degHead.toNumber());
            }
            var wThin = (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber();
            var wThick = (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber();
            dc.setPenWidth(wThin);
            dc.setColor(_tertDim60, CLEAR);
            dc.drawArc(cx, cy, rArc, Graphics.ARC_CLOCKWISE, degTail.toNumber(), degMid2.toNumber());
            dc.setPenWidth(wThin);
            dc.setColor(_effSec, CLEAR);
            dc.drawArc(cx, cy, rArc, Graphics.ARC_CLOCKWISE, degMid2.toNumber(), degMid1.toNumber());
            dc.setPenWidth(wThick);
            dc.setColor(_effAcc, CLEAR);
            dc.drawArc(cx, cy, rArc, Graphics.ARC_CLOCKWISE, degMid1.toNumber(), degHead.toNumber());

            var headRad = (smoothSec / 60.0) * TWO_PI - HALF_PI;
            var hx = (cx + Math.cos(headRad).toFloat() * rArc).toNumber();
            var hy = (cy + Math.sin(headRad).toFloat() * rArc).toNumber();
            dc.setColor(_effAcc, CLEAR);
            dc.fillCircle(hx, hy, (4 * s).toNumber() < 3 ? 3 : (4 * s).toNumber());
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(hx, hy, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        }
    }

    // ==================== STYLE 1 & 5: PRISM EDITORIAL & AMOLED BLACK PRISM ====================
    private function drawStyleEditorial(dc as Dc, cx as Number, cy as Number, s as Float,
                                        smoothSec as Float, breath as Float, wavePhase as Float,
                                        secPulse as Float, sheen as Float) as Void {
        // Layered diagonal crystal refraction planes & caustic spectral rays (strictly skipped in pure black!)
        if (!_pureBlack) {
            drawCrystalBackdropEditorial(dc, cx, cy, s, wavePhase, breath);
        }

        drawPrismaticBezel(dc, cx, cy, s, smoothSec, breath);

        if (_showDate) {
            drawDateEyebrow(dc, cx, (42 * s).toNumber(), s);
        }

        // Bold contemporary editorial digital clock (y = 161 * s)
        var ty = (161 * s).toNumber();
        var hf = pick(_heroTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var timeWs = timeTextWidths(dc, hf, 1);
        var hhW = timeWs[0];
        var mmW = timeWs[1];
        var colonGap = (22 * s).toNumber();
        var totalW = hhW + colonGap + mmW;
        var startX = cx - totalW / 2;
        var hhCx = startX + hhW / 2;
        var mmCx = startX + hhW + colonGap + mmW / 2;

        // Subtle chromatic dispersion ghost behind digits (rich mode only)
        if (_ambientGlow && !_pureBlack) {
            dc.setColor(_secDim22, CLEAR);
            dc.drawText(hhCx - (2 * s).toNumber(), ty + (2 * s).toNumber(), hf, _hhStr, JUST);
            dc.setColor(_tertDim22, CLEAR);
            dc.drawText(mmCx + (2 * s).toNumber(), ty + (2 * s).toNumber(), hf, _mmStr, JUST);
        }

        dc.setColor(_effData, CLEAR);
        dc.drawText(hhCx, ty, hf, _hhStr, JUST);
        dc.setColor(_effAcc, CLEAR);
        dc.drawText(mmCx, ty, hf, _mmStr, JUST);

        // Glowing dual-spectrum prismatic colon (top diamond Accent, bottom diamond Tertiary, filament Secondary)
        var colX = startX + hhW + colonGap / 2;
        var topCol = Cfg.lerp(_effAcc, _accBright, 0.30 + 0.70 * breath);
        var botCol = Cfg.lerp(_effTert, _tertBright, 0.30 + 0.70 * (1.0 - breath));
        dc.setPenWidth(1);
        dc.setColor(_secDim62, CLEAR);
        dc.drawLine(colX, ty - (12 * s).toNumber(), colX, ty + (12 * s).toNumber());
        drawDiamond(dc, colX, ty - (17 * s).toNumber(), 4.8 * s, topCol);
        drawDiamond(dc, colX, ty + (15 * s).toNumber(), 4.8 * s, botCol);
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(colX, ty - (17 * s).toNumber(), 1);
        dc.fillCircle(colX, ty + (15 * s).toNumber(), 1);

        // Floating luminous seconds crystal badge
        if (_showSeconds) {
            var sx = startX + totalW + (30 * s).toNumber();
            var maxSx = (390 * s).toNumber();
            if (sx > maxSx) { sx = maxSx; }
            var bw = (48 * s).toNumber();
            var bh = (40 * s).toNumber();
            var bx = sx - bw / 2;
            var by = ty + (11 * s).toNumber() - bh / 2;
            var brad = (10 * s).toNumber();

            if (_pureBlack) {
                dc.setColor(BLACK, CLEAR);
                dc.fillRoundedRectangle(bx, by, bw, bh, brad);
                dc.setPenWidth(1);
                dc.setColor(_blackBorderA, CLEAR);
                dc.drawRoundedRectangle(bx, by, bw, bh, brad);
                dc.setColor(_effTert, CLEAR);
                dc.drawLine(bx + brad, by, bx + bw - brad, by);
            } else {
                dc.setColor(_glassFillBot, CLEAR);
                dc.fillRoundedRectangle(bx, by, bw, bh, brad);
                dc.setColor(_glassFillTop, CLEAR);
                dc.fillRoundedRectangle(bx + 1, by + 1, bw - 2, bh / 2, brad - 1);
                dc.setPenWidth(1);
                dc.setColor(_glassBorderOuter, CLEAR);
                dc.drawRoundedRectangle(bx, by, bw, bh, brad);
                dc.setColor(_bevelLeft, CLEAR);
                dc.drawLine(bx + brad, by + 1, bx + bw / 2, by + 1);
                dc.setColor(_bevelRight, CLEAR);
                dc.drawLine(bx + bw / 2, by + 1, bx + bw - brad, by + 1);
            }
            dc.setColor(Cfg.lerp(_effAcc, _accBright, 0.35 * secPulse), CLEAR);
            dc.drawText(sx, by + (bh * 42) / 100, pick(_secFont, Graphics.FONT_XTINY), _secStr, JUST);

            var sBarW = bw - (12 * s).toNumber();
            var sBarX = bx + (6 * s).toNumber();
            var sBarY = by + bh - (5 * s).toNumber();
            dc.setColor(_accDim22, CLEAR);
            dc.fillRoundedRectangle(sBarX, sBarY, sBarW, 2, 1);
            var sFill = (sBarW.toFloat() * Cfg.clamp01(smoothSec / 60.0)).toNumber();
            if (sFill > 2) {
                dc.setColor(_effTert, CLEAR);
                dc.fillRoundedRectangle(sBarX, sBarY, sFill, 2, 1);
                var sHead = (sFill > 6) ? (sFill * 55) / 100 : sFill;
                dc.setColor(_effAcc, CLEAR);
                dc.fillRoundedRectangle(sBarX + (sFill - sHead), sBarY, sHead, 2, 1);
            }
        }

        // Tri-spectral dispersion horizon beam separating clock from crystal card grid
        var ruleY = (216 * s).toNumber();
        var span = (156 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_mutedDim24, CLEAR);
        dc.drawLine(cx - span, ruleY, cx + span, ruleY);
        drawDiamond(dc, cx - span, ruleY, 2.8 * s, _effTert);
        drawDiamond(dc, cx + span, ruleY, 2.8 * s, _effAcc);

        var pHalf = ((42.0 + 26.0 * breath + 14.0 * secPulse) * s).toNumber();
        var seg = (pHalf * 2) / 3;
        var wBeam = (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber();
        dc.setPenWidth(wBeam);
        dc.setColor(_effTert, CLEAR);
        dc.drawLine(cx - pHalf, ruleY, cx - pHalf + seg, ruleY);
        dc.setColor(_effSec, CLEAR);
        dc.drawLine(cx - pHalf + seg, ruleY, cx + pHalf - seg, ruleY);
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(cx + pHalf - seg, ruleY, cx + pHalf, ruleY);

        if (!_editMode) {
            var shPos = (cx - pHalf) + ((2 * pHalf).toFloat() * sheen).toNumber();
            drawDiamond(dc, shPos, ruleY, 2.6 * s, WHITE);
        }

        drawAllTiles(dc, s, sheen, false);
    }

    private function drawCrystalBackdropEditorial(dc as Dc, cx as Number, cy as Number, s as Float,
                                                  wavePhase as Float, breath as Float) as Void {
        // Obsidian optical glass base vignette (strictly inside circular bezel)
        dc.setColor(_bgVoid1, CLEAR);
        dc.fillCircle(cx, cy, (222 * s).toNumber());
        dc.setColor(_bgVoid2, CLEAR);
        dc.fillCircle(cx, cy, (192 * s).toNumber());
        dc.setColor(_bgVoid3, CLEAR);
        dc.fillCircle(cx, cy, (148 * s).toNumber());

        var drift = (Math.sin(wavePhase).toFloat() * 8.0 * s);

        // Diagonal crystal refraction plane 1 (left-upper cyan/accent facet)
        setQuad(
            (62.0 * s + drift),  (98.0 * s),
            (184.0 * s + drift), (48.0 * s),
            (132.0 * s + drift), (222.0 * s),
            (32.0 * s + drift),  (210.0 * s)
        );
        dc.setColor(_planeAcc, CLEAR);
        dc.fillPolygon(_quadPts as Array<Point2D>);

        // Diagonal crystal refraction plane 2 (center spectral dispersion beam)
        setQuad(
            (176.0 * s - drift * 0.6), (56.0 * s),
            (294.0 * s - drift * 0.6), (60.0 * s),
            (218.0 * s - drift * 0.6), (236.0 * s),
            (118.0 * s - drift * 0.6), (232.0 * s)
        );
        dc.setColor(_planeSec, CLEAR);
        dc.fillPolygon(_quadPts as Array<Point2D>);

        // Diagonal crystal refraction plane 3 (right-upper tertiary crystal facet)
        if (_refractionIntensity == 0) {
            setQuad(
                (290.0 * s + drift * 0.8), (64.0 * s),
                (396.0 * s + drift * 0.8), (118.0 * s),
                (348.0 * s + drift * 0.8), (226.0 * s),
                (234.0 * s + drift * 0.8), (218.0 * s)
            );
            dc.setColor(_planeTert, CLEAR);
            dc.fillPolygon(_quadPts as Array<Point2D>);
        }

        // Sharp caustic spectral refraction light beams cutting across glass planes
        var rayAlpha = (_refractionIntensity == 0) ? 1.0 : 0.55;
        var rDrift = (Math.cos(wavePhase * 0.7).toFloat() * 10.0 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(Cfg.dim(_effAcc, 0.36 * rayAlpha + 0.14 * breath), CLEAR);
        dc.drawLine((82 * s).toNumber() + rDrift, (84 * s).toNumber(), (208 * s).toNumber() + rDrift, (214 * s).toNumber());
        dc.setColor(Cfg.dim(_effSec, 0.34 * rayAlpha), CLEAR);
        dc.drawLine((164 * s).toNumber() - rDrift / 2, (58 * s).toNumber(), (286 * s).toNumber() - rDrift / 2, (216 * s).toNumber());
        if (_refractionIntensity == 0) {
            dc.setColor(Cfg.dim(_effTert, 0.34 * rayAlpha + 0.12 * (1.0 - breath)), CLEAR);
            dc.drawLine((254 * s).toNumber() + rDrift / 2, (62 * s).toNumber(), (376 * s).toNumber() + rDrift / 2, (206 * s).toNumber());
            // Subtle cross-refraction facet hairline
            dc.setColor(Cfg.dim(_effAcc, 0.18), CLEAR);
            dc.drawLine((196 * s).toNumber(), (52 * s).toNumber(), (84 * s).toNumber(), (218 * s).toNumber());
        }
    }

    // ==================== STYLE 2: STAINED GLASS STACK ====================
    private function drawStyleStained(dc as Dc, cx as Number, cy as Number, s as Float,
                                      smoothSec as Float, breath as Float, secPulse as Float,
                                      sheen as Float) as Void {
        if (!_pureBlack) {
            drawStainedGlassBackdrop(dc, cx, cy, s, breath);
        } else {
            drawStainedLeadWireframe(dc, cx, cy, s);
        }

        drawPrismaticBezel(dc, cx, cy, s, smoothSec, breath);

        // Date eyebrow tucked neatly below Crown Transom (Slot 1)
        if (_showDate) {
            drawDateEyebrow(dc, cx, (100 * s).toNumber(), s);
        }

        // Architectural vertical spectral cathedral dividers flanking the stacked time nave
        var railL = (140 * s).toNumber();
        var railR = (314 * s).toNumber();
        var rTop = (118 * s).toNumber();
        var rMid = (227 * s).toNumber();
        var rBot = (336 * s).toNumber();
        var wRail = (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber();
        dc.setPenWidth(wRail);
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(railL, rTop, railL, rMid - (16 * s).toNumber());
        dc.drawLine(railR, rTop, railR, rMid - (16 * s).toNumber());
        dc.setColor(_effTert, CLEAR);
        dc.drawLine(railL, rMid + (16 * s).toNumber(), railL, rBot);
        dc.drawLine(railR, rMid + (16 * s).toNumber(), railR, rBot);
        drawDiamond(dc, railL, rMid, 3.8 * s, _effSec);
        drawDiamond(dc, railR, rMid, 3.8 * s, _effSec);
        drawDiamond(dc, railL, rTop, 2.6 * s, _accBright);
        drawDiamond(dc, railR, rTop, 2.6 * s, _accBright);
        drawDiamond(dc, railL, rBot, 2.6 * s, _tertBright);
        drawDiamond(dc, railR, rBot, 2.6 * s, _tertBright);

        // Monumental stacked editorial hours over minutes
        var sf = pick(_stackTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var hrY = (162 * s).toNumber();
        var mnY = (290 * s).toNumber();

        if (_ambientGlow && !_pureBlack) {
            dc.setColor(_secDim22, CLEAR);
            dc.drawText(cx + (2 * s).toNumber(), hrY + (2 * s).toNumber(), sf, _hhStr, JUST);
            dc.setColor(_tertDim22, CLEAR);
            dc.drawText(cx + (2 * s).toNumber(), mnY + (2 * s).toNumber(), sf, _mmStr, JUST);
        }
        dc.setColor(_effData, CLEAR);
        dc.drawText(cx, hrY, sf, _hhStr, JUST);
        dc.setColor(_effAcc, CLEAR);
        dc.drawText(cx, mnY, sf, _mmStr, JUST);

        // Central prismatic waist divider + luminous seconds crystal pill at y = 227
        var waistY = (227 * s).toNumber();
        var beamIn = _showSeconds ? (34 * s).toNumber() : (6 * s).toNumber();
        var beamOut = (76 * s).toNumber();
        dc.setPenWidth(wRail);
        dc.setColor(_effTert, CLEAR);
        dc.drawLine(cx - beamOut, waistY, cx - (beamIn + beamOut) / 2, waistY);
        dc.setColor(_effSec, CLEAR);
        dc.drawLine(cx - (beamIn + beamOut) / 2, waistY, cx - beamIn, waistY);
        dc.setColor(_effSec, CLEAR);
        dc.drawLine(cx + beamIn, waistY, cx + (beamIn + beamOut) / 2, waistY);
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(cx + (beamIn + beamOut) / 2, waistY, cx + beamOut, waistY);

        if (_showSeconds) {
            var pw = (56 * s).toNumber();
            var ph = (30 * s).toNumber();
            var px = cx - pw / 2;
            var py = waistY - ph / 2;
            var prad = (9 * s).toNumber();
            dc.setColor(_pureBlack ? BLACK : _glassFillBot, CLEAR);
            dc.fillRoundedRectangle(px, py, pw, ph, prad);
            dc.setPenWidth(1);
            dc.setColor(_pureBlack ? _blackBorderA : _glassBorderOuter, CLEAR);
            dc.drawRoundedRectangle(px, py, pw, ph, prad);
            dc.setColor(Cfg.lerp(_effAcc, _accBright, 0.35 + 0.45 * secPulse), CLEAR);
            dc.drawText(cx, waistY, pick(_secFont, Graphics.FONT_XTINY), _secStr, JUST);
        } else {
            drawDiamond(dc, cx, waistY, 4.5 * s, Cfg.lerp(_effAcc, _accBright, breath));
        }

        drawAllTiles(dc, s, sheen, false);
    }

    private function drawStainedGlassBackdrop(dc as Dc, cx as Number, cy as Number, s as Float, breath as Float) as Void {
        dc.setColor(_bgVoid1, CLEAR);
        dc.fillCircle(cx, cy, (222 * s).toNumber());

        // 4 architectural stained-glass corner spandrel mosaics (strictly inside r <= 206)
        // Upper-left spandrel: outer jewel quad + inner prism triangle
        setQuad(54.0 * s, 124.0 * s, 82.0 * s, 82.0 * s, 126.0 * s, 56.0 * s, 78.0 * s, 118.0 * s);
        dc.setColor(_stainedSec, CLEAR);
        dc.fillPolygon(_quadPts as Array<Point2D>);
        setTri(78.0 * s, 118.0 * s, 136.0 * s, 64.0 * s, 136.0 * s, 124.0 * s);
        dc.setColor(_stainedAcc, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);

        // Upper-right spandrel
        setQuad(400.0 * s, 124.0 * s, 372.0 * s, 82.0 * s, 328.0 * s, 56.0 * s, 376.0 * s, 118.0 * s);
        dc.setColor(_stainedSec, CLEAR);
        dc.fillPolygon(_quadPts as Array<Point2D>);
        setTri(376.0 * s, 118.0 * s, 318.0 * s, 64.0 * s, 318.0 * s, 124.0 * s);
        dc.setColor(_stainedTert, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);

        // Lower-left spandrel
        setQuad(54.0 * s, 330.0 * s, 82.0 * s, 372.0 * s, 126.0 * s, 398.0 * s, 78.0 * s, 336.0 * s);
        dc.setColor(_stainedDeep, CLEAR);
        dc.fillPolygon(_quadPts as Array<Point2D>);
        setTri(78.0 * s, 336.0 * s, 136.0 * s, 390.0 * s, 136.0 * s, 330.0 * s);
        dc.setColor(_stainedTert, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);

        // Lower-right spandrel
        setQuad(400.0 * s, 330.0 * s, 372.0 * s, 372.0 * s, 328.0 * s, 398.0 * s, 376.0 * s, 336.0 * s);
        dc.setColor(_stainedDeep, CLEAR);
        dc.fillPolygon(_quadPts as Array<Point2D>);
        setTri(376.0 * s, 336.0 * s, 318.0 * s, 390.0 * s, 318.0 * s, 330.0 * s);
        dc.setColor(_stainedAcc, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);

        // Subtle central stained-glass cathedral nave backdrop panel
        dc.setColor(_stainedDeep, CLEAR);
        dc.fillRoundedRectangle((144 * s).toNumber(), (116 * s).toNumber(), (166 * s).toNumber(), (222 * s).toNumber(), (12 * s).toNumber());

        // Stained-glass dark lead mullions + delicate luminous internal glass edge glint
        var leadW = (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber();
        dc.setPenWidth(leadW);
        dc.setColor(Cfg.GLASS_SHADOW, CLEAR);
        dc.drawLine((52 * s).toNumber(), (124 * s).toNumber(), (142 * s).toNumber(), (124 * s).toNumber());
        dc.drawLine((312 * s).toNumber(), (124 * s).toNumber(), (402 * s).toNumber(), (124 * s).toNumber());
        dc.drawLine((52 * s).toNumber(), (330 * s).toNumber(), (142 * s).toNumber(), (330 * s).toNumber());
        dc.drawLine((312 * s).toNumber(), (330 * s).toNumber(), (402 * s).toNumber(), (330 * s).toNumber());
        dc.drawLine((44 * s).toNumber(), (227 * s).toNumber(), (138 * s).toNumber(), (227 * s).toNumber());
        dc.drawLine((316 * s).toNumber(), (227 * s).toNumber(), (410 * s).toNumber(), (227 * s).toNumber());
        dc.drawLine((78 * s).toNumber(), (118 * s).toNumber(), (136 * s).toNumber(), (64 * s).toNumber());
        dc.drawLine((376 * s).toNumber(), (118 * s).toNumber(), (318 * s).toNumber(), (64 * s).toNumber());
        dc.drawLine((78 * s).toNumber(), (336 * s).toNumber(), (136 * s).toNumber(), (390 * s).toNumber());
        dc.drawLine((376 * s).toNumber(), (336 * s).toNumber(), (318 * s).toNumber(), (390 * s).toNumber());

        if (_refractionIntensity == 0) {
            dc.setPenWidth(1);
            dc.setColor(Cfg.dim(_effAcc, 0.40 + 0.15 * breath), CLEAR);
            dc.drawLine((78 * s).toNumber(), (118 * s).toNumber(), (136 * s).toNumber(), (64 * s).toNumber());
            dc.drawLine((376 * s).toNumber(), (336 * s).toNumber(), (318 * s).toNumber(), (390 * s).toNumber());
            dc.setColor(Cfg.dim(_effTert, 0.40 + 0.15 * (1.0 - breath)), CLEAR);
            dc.drawLine((376 * s).toNumber(), (118 * s).toNumber(), (318 * s).toNumber(), (64 * s).toNumber());
            dc.drawLine((78 * s).toNumber(), (336 * s).toNumber(), (136 * s).toNumber(), (390 * s).toNumber());
        }
    }

    private function drawStainedLeadWireframe(dc as Dc, cx as Number, cy as Number, s as Float) as Void {
        dc.setPenWidth(1);
        dc.setColor(_accDim35, CLEAR);
        dc.drawLine((78 * s).toNumber(), (118 * s).toNumber(), (138 * s).toNumber(), (68 * s).toNumber());
        dc.drawLine((376 * s).toNumber(), (336 * s).toNumber(), (316 * s).toNumber(), (386 * s).toNumber());
        dc.setColor(_tertDim36, CLEAR);
        dc.drawLine((376 * s).toNumber(), (118 * s).toNumber(), (316 * s).toNumber(), (68 * s).toNumber());
        dc.drawLine((78 * s).toNumber(), (336 * s).toNumber(), (138 * s).toNumber(), (386 * s).toNumber());
    }

    // ==================== STYLE 3: SPECTRAL WAVE ====================
    private function drawStyleWave(dc as Dc, cx as Number, cy as Number, s as Float,
                                   smoothSec as Float, breath as Float, wavePhase as Float,
                                   secPulse as Float, sheen as Float) as Void {
        if (!_pureBlack) {
            dc.setColor(_bgVoid1, CLEAR);
            dc.fillCircle(cx, cy, (222 * s).toNumber());
            dc.setColor(_bgVoid2, CLEAR);
            dc.fillCircle(cx, cy, (186 * s).toNumber());
            // Soft dark prism horizon band behind the iridescent wave ribbons
            if (_refractionIntensity == 0) {
                dc.setColor(Cfg.lerp(0x090F1E, _effSec, 0.09), CLEAR);
                dc.fillRoundedRectangle((28 * s).toNumber(), (208 * s).toNumber(), (398 * s).toNumber(), (52 * s).toNumber(), (26 * s).toNumber());
            }
        }

        drawPrismaticBezel(dc, cx, cy, s, smoothSec, breath);

        if (_showDate) {
            drawDateEyebrow(dc, cx, (40 * s).toNumber(), s);
        }

        // Sleek high-contrast horizontal digital clock floating cleanly above the wave horizon (y = 152)
        var ty = (152 * s).toNumber();
        var wf = pick(_waveTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var timeWs = timeTextWidths(dc, wf, 2);
        var hhW = timeWs[0];
        var mmW = timeWs[1];
        var colonGap = (18 * s).toNumber();
        var secF = pick(_secFont, Graphics.FONT_XTINY);
        var secW = _showSeconds ? (secTextWidth(dc, secF) + (14 * s).toNumber()) : 0;
        var totalW = hhW + colonGap + mmW + secW;
        var startX = cx - totalW / 2;

        dc.setColor(_effData, CLEAR);
        dc.drawText(startX + hhW / 2, ty, wf, _hhStr, JUST);

        var colX = startX + hhW + colonGap / 2;
        drawDiamond(dc, colX, ty - (15 * s).toNumber(), 4.2 * s, Cfg.lerp(_effAcc, _accBright, breath));
        drawDiamond(dc, colX, ty + (13 * s).toNumber(), 4.2 * s, Cfg.lerp(_effTert, _tertBright, 1.0 - breath));

        dc.setColor(WHITE, CLEAR);
        dc.drawText(startX + hhW + colonGap + mmW / 2, ty, wf, _mmStr, JUST);

        if (_showSeconds) {
            var sx = startX + hhW + colonGap + mmW + secW / 2 + (2 * s).toNumber();
            dc.setColor(Cfg.lerp(_effAcc, _accBright, 0.40 * secPulse), CLEAR);
            dc.drawText(sx, ty + (14 * s).toNumber(), secF, _secStr, JUST);
        }

        // Flowing 3-ribbon iridescent dispersion sine waves + traveling seconds wave photon
        drawSpectralWaveBand(dc, cx, (234 * s).toNumber(), s, smoothSec, wavePhase);

        drawAllTiles(dc, s, sheen, false);
    }

    private function drawSpectralWaveBand(dc as Dc, cx as Number, wy as Number, s as Float,
                                          smoothSec as Float, wavePhase as Float) as Void {
        var xStart = 32.0 * s;
        var xSpan = 390.0 * s;
        var steps = 32;
        var ampScale = (_refractionIntensity == 0) ? 1.0 : 0.72;

        // Subtle baseline optical horizon filament
        dc.setPenWidth(1);
        dc.setColor(_mutedDim24, CLEAR);
        dc.drawLine((36 * s).toNumber(), wy, (418 * s).toNumber(), wy);

        // Ribbon 1 (Tertiary iridescent wave)
        drawWaveRibbon(dc, xStart, xSpan, wy, 20.0 * s * ampScale, 1, -wavePhase * 1.1 + 0.8, steps, _effTert, _tertDim22, 2, s);
        // Ribbon 2 (Secondary harmonic wave)
        drawWaveRibbon(dc, xStart, xSpan, wy, 17.0 * s * ampScale, 2, wavePhase * 1.4 + 2.1, steps, _effSec, _secDim22, 2, s);
        // Ribbon 3 (Primary luminous hero wave)
        drawWaveRibbon(dc, xStart, xSpan, wy, 14.0 * s * ampScale, 3, wavePhase * 1.85, steps, _effAcc, _accDim22, 3, s);

        // Glowing traveling wave photon dot for seconds riding directly on Ribbon 3
        if (_showSeconds) {
            var uSec = 0.05 + 0.90 * Cfg.clamp01(smoothSec / 60.0);
            // Bright luminous trailing crest behind photon
            var trailW = (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber();
            dc.setPenWidth(trailW);
            dc.setColor(_accBright, CLEAR);
            var prevTx = 0;
            var prevTy = 0;
            for (var k = 0; k <= 5; k++) {
                var uk = uSec - (5 - k).toFloat() * 0.018;
                if (uk < 0.02) { uk = 0.02; }
                var envK = Math.sin(uk * PI).toFloat();
                var pxK = (xStart + uk * xSpan).toNumber();
                var pyK = (wy.toFloat() + Math.sin(uk * 1.75 * TWO_PI + wavePhase * 1.85).toFloat() * (14.0 * s * ampScale * envK)).toNumber();
                if (k > 0) {
                    dc.drawLine(prevTx, prevTy, pxK, pyK);
                }
                prevTx = pxK;
                prevTy = pyK;
            }

            var envS = Math.sin(uSec * PI).toFloat();
            var phX = (xStart + uSec * xSpan).toNumber();
            var phY = (wy.toFloat() + Math.sin(uSec * 1.75 * TWO_PI + wavePhase * 1.85).toFloat() * (14.0 * s * ampScale * envS)).toNumber();

            if (_ambientGlow && !_pureBlack) {
                dc.setColor(_accDim35, CLEAR);
                dc.fillCircle(phX, phY, (9 * s).toNumber() < 5 ? 5 : (9 * s).toNumber());
            }
            dc.setColor(_effAcc, CLEAR);
            dc.fillCircle(phX, phY, (5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(phX, phY, (2 * s).toNumber() < 2 ? 2 : (2 * s).toNumber());
        }
    }

    // freqSel selects the precomputed trig table (1 = 2.0, 2 = 2.35, 3 = 1.75).
    // Per-frame sin(u*freq + phase) via angle addition: sinU*cosPhase + cosU*sinPhase.
    private function drawWaveRibbon(dc as Dc, xStart as Float, xSpan as Float, wy as Number,
                                     amp as Float, freqSel as Number, phase as Float, steps as Number,
                                     col as Number, glowCol as Number, basePen as Number, s as Float) as Void {
        var glowPen = ((basePen + 3).toFloat() * s).toNumber();
        var mainPen = (basePen.toFloat() * s).toNumber();
        if (mainPen < 1) { mainPen = 1; }
        if (glowPen < 3) { glowPen = 3; }

        var sinT = _waveSinA;
        var cosT = _waveCosA;
        if (freqSel == 1) {
            sinT = _waveSinA;
            cosT = _waveCosA;
        } else if (freqSel == 2) {
            sinT = _waveSinB;
            cosT = _waveCosB;
        } else {
            sinT = _waveSinC;
            cosT = _waveCosC;
        }
        var cosPhase = Math.cos(phase).toFloat();
        var sinPhase = Math.sin(phase).toFloat();

        if (_ambientGlow && !_pureBlack) {
            dc.setPenWidth(glowPen);
            dc.setColor(glowCol, CLEAR);
            var gx0 = xStart.toNumber();
            var gy0 = wy;
            for (var g = 1; g <= steps; g++) {
                var ug = g.toFloat() / steps.toFloat();
                var gx1 = (xStart + ug * xSpan).toNumber();
                var gy1 = (wy.toFloat() + (sinT[g] * cosPhase + cosT[g] * sinPhase) * amp * _waveEnv[g]).toNumber();
                dc.drawLine(gx0, gy0, gx1, gy1);
                gx0 = gx1;
                gy0 = gy1;
            }
        }

        dc.setPenWidth(mainPen);
        dc.setColor(col, CLEAR);
        var x0 = xStart.toNumber();
        var y0 = wy;
        for (var i = 1; i <= steps; i++) {
            var u = i.toFloat() / steps.toFloat();
            var x1 = (xStart + u * xSpan).toNumber();
            var y1 = (wy.toFloat() + (sinT[i] * cosPhase + cosT[i] * sinPhase) * amp * _waveEnv[i]).toNumber();
            dc.drawLine(x0, y0, x1, y1);
            x0 = x1;
            y0 = y1;
        }
    }

    // ==================== STYLE 4: FACET CHRONO ====================
    private function drawStyleFacet(dc as Dc, cx as Number, cy as Number, s as Float,
                                    ct as System.ClockTime, smoothSec as Float,
                                    breath as Float, sheen as Float) as Void {
        var dcy = (198 * s).toNumber();
        var rDial = 84.0 * s;

        if (!_pureBlack) {
            dc.setColor(_bgVoid1, CLEAR);
            dc.fillCircle(cx, cy, (222 * s).toNumber());
            dc.setColor(_bgVoid2, CLEAR);
            dc.fillCircle(cx, cy, (182 * s).toNumber());

            // Subtle outward crystal refraction rays clipped cleanly to inner bezel circle (r <= 212)
            if (_refractionIntensity == 0) {
                var dyRay = (dcy - cy).toFloat();
                var rLim = 211.0 * s;
                var cTerm = dyRay * dyRay - rLim * rLim;
                dc.setPenWidth(1);
                for (var r = 0; r < 12; r++) {
                    var ra = (r.toFloat() / 12.0) * TWO_PI;
                    var rca = Math.cos(ra).toFloat();
                    var rsa = Math.sin(ra).toFloat();
                    var bTerm = dyRay * rsa;
                    var tMax = (-bTerm + Math.sqrt((bTerm * bTerm - cTerm).toDouble()).toFloat());
                    var rCol = (r % 3 == 0) ? _accDim22 : ((r % 3 == 1) ? _secDim22 : _tertDim22);
                    dc.setColor(rCol, CLEAR);
                    dc.drawLine((cx + rca * (rDial + 4.0 * s)).toNumber(),
                                (dcy + rsa * (rDial + 4.0 * s)).toNumber(),
                                (cx + rca * tMax).toNumber(),
                                (dcy + rsa * tMax).toNumber());
                }
            }
        }

        drawPrismaticBezel(dc, cx, cy, s, smoothSec, breath);

        if (_showDate) {
            drawDateEyebrow(dc, cx, (95 * s).toNumber(), s);
        }

        // 6 chamfered octagonal crystal complication tiles
        drawAllTiles(dc, s, sheen, true);

        // Sculpted octagonal cut-crystal prism dial at (cx, dcy)
        var rOct = 86.0 * s;
        setRegularOctagon(cx.toFloat(), dcy.toFloat(), rOct);

        if (_pureBlack) {
            dc.setColor(BLACK, CLEAR);
            dc.fillPolygon(_octPts as Array<Point2D>);
            drawOctagonOutline(dc, _blackBorderA, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setPenWidth(1);
            dc.setColor(_accDim35, CLEAR);
            dc.drawCircle(cx, dcy, (rDial - 6.0 * s).toNumber());
        } else {
            // Drop shadow + ambient crystal aura
            if (_ambientGlow) {
                dc.setPenWidth((4 * s).toNumber() < 2 ? 2 : (4 * s).toNumber());
                dc.setColor(_accDim22, CLEAR);
                dc.drawCircle(cx, dcy, (rDial + 3.0 * s).toNumber());
            }
            dc.setColor(_dialBase, CLEAR);
            dc.fillPolygon(_octPts as Array<Point2D>);

            // 8 alternating refracting crystal wedge facets radiating from center pinion
            if (_refractionIntensity == 0) {
                for (var f = 0; f < 8; f++) {
                    var a0 = _octPts[f];
                    var a1 = _octPts[(f + 1) % 8];
                    setTri(cx.toFloat(), dcy.toFloat(),
                           (a0[0] as Float), (a0[1] as Float),
                           (a1[0] as Float), (a1[1] as Float));
                    var fCol = (f % 3 == 0) ? _dialFacetA : ((f % 3 == 1) ? _dialFacetB : _dialFacetC);
                    dc.setColor(fCol, CLEAR);
                    dc.fillPolygon(_triPts as Array<Point2D>);
                }
                // Crisp internal crystal facet ribs
                dc.setPenWidth(1);
                for (var f2 = 0; f2 < 8; f2++) {
                    var pt = _octPts[f2];
                    dc.setColor((f2 % 2 == 0) ? _accDim22 : _secDim22, CLEAR);
                    dc.drawLine(cx, dcy, (pt[0] as Float).toNumber(), (pt[1] as Float).toNumber());
                }
            }

            // Inner concentric crystal ring + double octagonal prism bezel with gliding iridescent glint
            dc.setPenWidth(1);
            dc.setColor(Cfg.lerp(_dialBase, _effSec, 0.28), CLEAR);
            dc.drawCircle(cx, dcy, (rDial * 0.68).toNumber());
            drawOctagonOutline(dc, _glassBorderOuter, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());

            // Highlight rotating crystal bezel facet edge
            var hiIdx = ((sheen * 8.0).toNumber()) % 8;
            var hp0 = _octPts[hiIdx];
            var hp1 = _octPts[(hiIdx + 1) % 8];
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_bevelLeft, CLEAR);
            dc.drawLine((hp0[0] as Float).toNumber(), (hp0[1] as Float).toNumber(),
                        (hp1[0] as Float).toNumber(), (hp1[1] as Float).toNumber());
        }

        // 60 micro ticks + 12 razor-sharp diamond/crystal hour markers
        var rMark = rDial - 6.0 * s;
        for (var i = 0; i < 60; i++) {
            var a = (i.toFloat() / 60.0) * TWO_PI - HALF_PI;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            if (i % 5 == 0) {
                if (i == 0) {
                    var c12 = Cfg.lerp(_effAcc, WHITE, 0.30 * breath);
                    drawRadialBaton(dc, cx, dcy, a - 0.036, rMark - 12.0 * s, rMark, 1.6 * s, c12);
                    drawRadialBaton(dc, cx, dcy, a + 0.036, rMark - 12.0 * s, rMark, 1.6 * s, c12);
                } else if (i % 15 == 0) {
                    var dCol = (i == 30) ? _effTert : _effSec;
                    drawDiamond(dc, (cx + ca * (rMark - 6.0 * s)).toNumber(), (dcy + sa * (rMark - 6.0 * s)).toNumber(), 3.6 * s, dCol);
                } else {
                    drawRadialBaton(dc, cx, dcy, a, rMark - 8.0 * s, rMark, 1.3 * s, _effData);
                }
            } else if (!_pureBlack || (i % 2 == 0)) {
                dc.setPenWidth(1);
                dc.setColor(_mutedDim24, CLEAR);
                dc.drawLine((cx + ca * (rMark - 4.0 * s)).toNumber(), (dcy + sa * (rMark - 4.0 * s)).toNumber(),
                            (cx + ca * rMark).toNumber(), (dcy + sa * rMark).toNumber());
            }
        }

        // Crisp chamfered digital time inset at 6 o'clock of prism dial
        var insetY = dcy + (38 * s).toNumber();
        var iw = (94 * s).toNumber();
        var ih = (30 * s).toNumber();
        if (_pureBlack) {
            dc.setPenWidth(1);
            dc.setColor(_accDim55, CLEAR);
            dc.drawLine(cx - (30 * s).toNumber(), insetY - (16 * s).toNumber(), cx + (30 * s).toNumber(), insetY - (16 * s).toNumber());
        } else {
            setChamferRect(cx - iw / 2, insetY - ih / 2, iw, ih, (7 * s).toNumber());
            dc.setColor(0x060A13, CLEAR);
            dc.fillPolygon(_octPts as Array<Point2D>);
            drawOctagonOutline(dc, Cfg.lerp(_glassBorderOuter, _effSec, 0.30), 1);
        }
        dc.setColor(_effData, CLEAR);
        dc.drawText(cx, insetY, pick(_insetTimeFont, Graphics.FONT_SMALL), _timeStr, JUST);

        // Spectral comet sweep arc inside dial rim + razor-sharp geometric prismatic crystal blade hands
        var secFrac = smoothSec / 60.0;
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        if (_showSeconds && !_editMode) {
            var rComet = (rMark - 2.0 * s).toNumber();
            var degHead = 90.0 - secFrac * 360.0;
            var degMid = degHead + 15.0;
            var degTail = degHead + 32.0;
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(_tertDim60, CLEAR);
            dc.drawArc(cx, dcy, rComet, Graphics.ARC_CLOCKWISE, degTail.toNumber(), degMid.toNumber());
            dc.setColor(_effAcc, CLEAR);
            dc.drawArc(cx, dcy, rComet, Graphics.ARC_CLOCKWISE, degMid.toNumber(), degHead.toNumber());
        }

        drawPrismaticBladeHand(dc, cx, dcy, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 12.0 * s, 5.4 * s, _effData, _secDim62, _effAcc, s);
        drawPrismaticBladeHand(dc, cx, dcy, minFrac * TWO_PI - HALF_PI, rDial * 0.80, 14.0 * s, 4.0 * s, WHITE, _effAcc, _accBright, s);

        if (_showSeconds) {
            drawSpectralSecondNeedle(dc, cx, dcy, secFrac * TWO_PI - HALF_PI, rDial * 0.86, 18.0 * s, s);
        }

        // Faceted crystal pinion jewel
        drawDiamond(dc, cx, dcy, 6.2 * s, _effSec);
        drawDiamond(dc, cx, dcy, 4.0 * s, _effAcc);
        drawDiamond(dc, cx, dcy, 1.8 * s, WHITE);
    }

    // ==================== SHARED CRYSTAL CARD RENDERING ====================
    private function drawDateEyebrow(dc as Dc, cx as Number, y as Number, s as Float) as Void {
        var df = pick(_dateFont, Graphics.FONT_XTINY);
        dc.setColor(_pureBlack ? _effData : _lblCol, CLEAR);
        dc.drawText(cx, y, df, _dateText, JUST);
        var tw = dateTextWidth(dc, df);
        var gap = (10 * s).toNumber();
        var dash = (14 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_effTert, CLEAR);
        dc.drawLine(cx - tw / 2 - gap - dash, y, cx - tw / 2 - gap, y);
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(cx + tw / 2 + gap, y, cx + tw / 2 + gap + dash, y);
    }

    private function drawAllTiles(dc as Dc, s as Float, sheen as Float, chamfered as Boolean) as Void {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            if (_editingComplication && _selectedSlotId == (i + 1)) {
                continue;
            }
            drawTile(dc, i, s, sheen, chamfered);
        }
    }

    private function drawTile(dc as Dc, idx as Number, s as Float, sheen as Float, chamfered as Boolean) as Void {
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
        var valCol = isLow ? Cfg.LOW_BATT_RED : _effData;
        var iconCol = isLow ? Cfg.LOW_BATT_RED : ((idx % 3 == 0) ? _effAcc : ((idx % 3 == 1) ? _effSec : _effTert));

        if (_glassFrames) {
            if (chamfered) {
                drawChamferedCardFrame(dc, x, y, w, h, s, isLow, sheen, idx);
            } else {
                drawRoundedCrystalFrame(dc, x, y, w, h, rad, variant, s, isLow, sheen, idx);
            }
        }

        var isWide = (variant == 1 || variant == 5);
        var tileFonts = chooseTileFonts(val, w, variant);
        var vf = tileFonts[0];
        var lf = tileFonts[1];
        var mcx = x + w / 2;

        if (isWide) {
            var midY = hasBar ? (y + (h * 41) / 100) : (y + h / 2);
            var icX = x + (w * 14) / 100;
            var lblX = (icon != Cfg.ICON_NONE) ? (icX + (11 * s).toNumber()) : (x + (15 * s).toNumber());
            var valX = x + w - (((variant == 1) ? 16 : 14) * s).toNumber();
            var compactVf1 = pick(_tileValCompactFont, Graphics.FONT_XTINY);
            var lw1 = textWidthCached(dc, idx, 1, lbl, lf);
            var vw1 = textWidthCached(dc, idx, 0, val, vf);
            var gap1 = (8 * s).toNumber();
            if (vf != compactVf1 && (lw1 + vw1 + gap1) > (valX - lblX)) {
                vf = compactVf1;
                vw1 = textWidthCached(dc, idx, 2, val, vf);
            }
            var showLbl1 = (lw1 + vw1 + gap1) <= (valX - lblX);
            var iconRight1 = icX + (8 * s).toNumber();
            var showIc1 = (icon != Cfg.ICON_NONE && (valX - vw1) >= (iconRight1 + (4 * s).toNumber()));
            if (showIc1) {
                drawMicroIcon(dc, icon, icX, midY, s, iconCol);
            }
            if (showLbl1) {
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(lblX, midY, lf, lbl, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            }
            dc.setColor(valCol, CLEAR);
            dc.drawText(valX, midY, vf, val, Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (variant == 2) {
            var icY = y + (h * 18) / 100;
            var valY = hasBar ? (y + (h * 45) / 100) : (y + (h * 48) / 100);
            var lblY = hasBar ? (y + (h * 73) / 100) : (y + (h * 76) / 100);
            if (icon != Cfg.ICON_NONE) {
                drawMicroIcon(dc, icon, mcx, icY, s, iconCol);
            }
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, vf, val, JUST);
            dc.setColor(_lblCol, CLEAR);
            dc.drawText(mcx, lblY, lf, lbl, JUST);
        } else {
            var isSlim = (variant == 4 && h <= (46 * s).toNumber());
            var valY = hasBar ? (y + (h * (isSlim ? 29 : 32)) / 100) : (y + (h * 37) / 100);
            var lblY = hasBar ? (y + (h * (isSlim ? 65 : 68)) / 100) : (y + (h * 72) / 100);
            var useVf = isSlim ? pick(_tileValCompactFont, Graphics.FONT_XTINY) : vf;
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, useVf, val, JUST);

            var lw = textWidthCached(dc, idx, 1, lbl, lf);
            var showIc = (icon != Cfg.ICON_NONE && w >= (88 * s).toNumber());
            if (showIc) {
                var icW = (13 * s).toNumber();
                var icGap = (5 * s).toNumber();
                var totalLW = icW + icGap + lw;
                var leftEdge = mcx - totalLW / 2;
                drawMicroIcon(dc, icon, leftEdge + icW / 2, lblY, s * 0.90, iconCol);
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(leftEdge + icW + icGap + lw / 2, lblY, lf, lbl, JUST);
            } else {
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(mcx, lblY, lf, lbl, JUST);
            }
        }

        // Dual/Tri-spectrum progress bar along bottom edge
        if (hasBar && _glassFrames) {
            var pad = isWide ? (w * 15) / 100 : (w * 17) / 100;
            var barW = w - pad * 2;
            var isShortCard = (h <= (46 * s).toNumber());
            var barH = ((isShortCard ? 2.0 : 3.0) * s).toNumber();
            if (barH < 2) { barH = 2; }
            var barY = y + h - ((isShortCard ? 6 : 7) * s).toNumber();
            if (barW > 8) {
                dc.setColor(isLow ? _lowDim25 : _accDim22, CLEAR);
                dc.fillRoundedRectangle(x + pad, barY, barW, barH, 1);
                var fillW = (barW.toFloat() * Cfg.clamp01(dispFrac)).toNumber();
                if (fillW > 2) {
                    if (isLow) {
                        dc.setColor(Cfg.LOW_BATT_RED, CLEAR);
                        dc.fillRoundedRectangle(x + pad, barY, fillW, barH, 1);
                    } else {
                        dc.setColor(_effTert, CLEAR);
                        dc.fillRoundedRectangle(x + pad, barY, fillW, barH, 1);
                        var midW = (fillW > 8) ? (fillW * 68) / 100 : fillW;
                        dc.setColor(_effSec, CLEAR);
                        dc.fillRoundedRectangle(x + pad + (fillW - midW), barY, midW, barH, 1);
                        var headW = (fillW > 6) ? (fillW * 38) / 100 : fillW;
                        dc.setColor(_effAcc, CLEAR);
                        dc.fillRoundedRectangle(x + pad + (fillW - headW), barY, headW, barH, 1);
                    }
                    if (fillW >= 4) {
                        dc.setColor(WHITE, CLEAR);
                        dc.fillRectangle(x + pad + fillW - 2, barY, 2, barH);
                    }
                }
            }
        }
    }

    private function drawRoundedCrystalFrame(dc as Dc, x as Number, y as Number, w as Number, h as Number,
                                             rad as Number, variant as Number, s as Float,
                                             isLow as Boolean, sheen as Float, idx as Number) as Void {
        if (_pureBlack) {
            // Pure AMOLED Black: exact #000000 interior + electric dual-spectrum neon prism borders
            dc.setColor(BLACK, CLEAR);
            dc.fillRoundedRectangle(x, y, w, h, rad);
            dc.setPenWidth(1);
            var bCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.80) : ((idx % 2 == 0) ? _blackBorderA : _blackBorderB);
            dc.setColor(bCol, CLEAR);
            dc.drawRoundedRectangle(x, y, w, h, rad);

            var sp = (rad > 6) ? rad : 6;
            if (w > sp * 2 + 8) {
                var midX = x + w / 2;
                dc.setColor(isLow ? Cfg.LOW_BATT_RED : _effAcc, CLEAR);
                dc.drawLine(x + sp, y, midX, y);
                dc.setColor(isLow ? Cfg.LOW_BATT_RED : _effTert, CLEAR);
                dc.drawLine(midX, y, x + w - sp, y);
                // Gliding shimmer glint directly on top border edge (skipped in edit mode, RC-5)
                if (!_editMode) {
                    var glX = x + sp + ((w - sp * 2).toFloat() * ((sheen + idx * 0.16) - ((sheen + idx * 0.16).toNumber()).toFloat())).toNumber();
                    dc.setColor(WHITE, CLEAR);
                    dc.drawLine(glX - 3, y, glX + 3, y);
                }
            }
            return;
        }

        // Frosted cut-crystal card with recessed dark drop + upper crystal sheen + dual-spectrum top bevel
        dc.setColor(Cfg.GLASS_SHADOW, CLEAR);
        dc.fillRoundedRectangle(x - 1, y - 1, w + 2, h + 2, rad + 1);

        dc.setColor(_glassFillBot, CLEAR);
        dc.fillRoundedRectangle(x, y, w, h, rad);

        // Upper frosted glass highlight cleanly inset inside tile curvature
        if (variant == 1 || variant == 5) {
            var capInset = (rad * 45) / 100;
            var topH1 = (h * 38) / 100;
            if (w > capInset * 2 + 12 && topH1 > 6) {
                dc.setColor(_glassFillTop, CLEAR);
                dc.fillRoundedRectangle(x + capInset, y + 2, w - capInset * 2, topH1, topH1 / 2);
            }
        } else {
            var topH = (h * 42) / 100;
            var shRad = (rad > 2) ? (rad - 2) : rad;
            if (shRad > topH / 2) { shRad = topH / 2; }
            if (topH > 8 && w > 8) {
                dc.setColor(_glassFillTop, CLEAR);
                dc.fillRoundedRectangle(x + 2, y + 2, w - 4, topH, shRad);
            }
        }

        dc.setPenWidth(1);
        dc.setColor(_glassBorderInner, CLEAR);
        dc.drawRoundedRectangle(x + 1, y + 1, w - 2, h - 2, (rad > 1) ? (rad - 1) : rad);

        var outerCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.75) : _glassBorderOuter;
        dc.setColor(outerCol, CLEAR);
        dc.drawRoundedRectangle(x, y, w, h, rad);

        // Dual-spectrum prismatic top bevel + subtle gliding iridescent shimmer highlight
        var sp2 = (rad > 6) ? rad : 6;
        if (w > sp2 * 2 + 8) {
            var midX2 = x + w / 2;
            dc.setColor(isLow ? Cfg.LOW_BATT_RED : _bevelLeft, CLEAR);
            dc.drawLine(x + sp2, y + 1, midX2, y + 1);
            dc.setColor(isLow ? Cfg.LOW_BATT_RED : _bevelRight, CLEAR);
            dc.drawLine(midX2, y + 1, x + w - sp2, y + 1);

            if (!_editMode) {
                var shT = sheen + idx.toFloat() * 0.17;
                shT = shT - shT.toNumber().toFloat();
                var glX2 = x + sp2 + ((w - sp2 * 2).toFloat() * shT).toNumber();
                var glHalf = (5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber();
                var gxA = (glX2 - glHalf < x + sp2) ? (x + sp2) : (glX2 - glHalf);
                var gxB = (glX2 + glHalf > x + w - sp2) ? (x + w - sp2) : (glX2 + glHalf);
                dc.setColor(WHITE, CLEAR);
                dc.drawLine(gxA, y + 1, gxB, y + 1);
            }
        }
    }

    private function drawChamferedCardFrame(dc as Dc, x as Number, y as Number, w as Number, h as Number,
                                            s as Float, isLow as Boolean, sheen as Float, idx as Number) as Void {
        var ch = (8 * s).toNumber();
        if (h < (44 * s).toNumber()) { ch = (6 * s).toNumber(); }
        if (ch < 4) { ch = 4; }

        setChamferRect(x, y, w, h, ch);
        if (_pureBlack) {
            dc.setColor(BLACK, CLEAR);
            dc.fillPolygon(_octPts as Array<Point2D>);
            drawOctagonOutline(dc, isLow ? Cfg.LOW_BATT_RED : ((idx % 2 == 0) ? _blackBorderA : _blackBorderB), 1);
        } else {
            dc.setColor(_glassFillBot, CLEAR);
            dc.fillPolygon(_octPts as Array<Point2D>);
            // Upper faceted crystal bevel band
            var topH = (h * 40) / 100;
            if (topH > ch + 2 && w > ch * 2 + 6) {
                setQuad(
                    (x + ch + 1).toFloat(), (y + 2).toFloat(),
                    (x + w - ch - 1).toFloat(), (y + 2).toFloat(),
                    (x + w - 2).toFloat(), (y + topH).toFloat(),
                    (x + 2).toFloat(), (y + topH).toFloat()
                );
                dc.setColor(_glassFillTop, CLEAR);
                dc.fillPolygon(_quadPts as Array<Point2D>);
            }
            drawOctagonOutline(dc, isLow ? Cfg.LOW_BATT_RED : _glassBorderOuter, 1);
        }

        // Dual-spectrum top chamfer bevel + gliding shimmer
        if (w > ch * 2 + 8) {
            var midX = x + w / 2;
            dc.setPenWidth(1);
            dc.setColor(isLow ? Cfg.LOW_BATT_RED : _bevelLeft, CLEAR);
            dc.drawLine(x + ch, y + 1, midX, y + 1);
            dc.setColor(isLow ? Cfg.LOW_BATT_RED : _bevelRight, CLEAR);
            dc.drawLine(midX, y + 1, x + w - ch, y + 1);

            var shT = sheen + idx.toFloat() * 0.17;
            shT = shT - shT.toNumber().toFloat();
            var glX = x + ch + ((w - ch * 2).toFloat() * shT).toNumber();
            dc.setColor(WHITE, CLEAR);
            dc.drawLine(glX - 3, y + 1, glX + 3, y + 1);
        }
    }

    // ==================== VECTOR MICRO-ICONS & GEOMETRY PRIMITIVES ====================
    private function drawMicroIcon(dc as Dc, kind as Number, cx as Number, cy as Number, s as Float, col as Number) as Void {
        var m = s * 1.25;
        var r = 4.0 * m;
        dc.setColor(col, CLEAR);
        dc.setPenWidth(1);

        if (kind == Cfg.ICON_BATT) {
            var bw = (9 * m).toNumber();
            var bh = (5.5 * m).toNumber();
            if (bw < 8) { bw = 8; }
            if (bh < 5) { bh = 5; }
            dc.drawRoundedRectangle(cx - bw / 2, cy - bh / 2, bw, bh, 1);
            dc.fillRectangle(cx + bw / 2, cy - 1, 2, 3);
            dc.fillRectangle(cx - bw / 2 + 2, cy - bh / 2 + 1, (bw * 55) / 100, bh - 2);
        } else if (kind == Cfg.ICON_STEPS) {
            var dr = (2 * m).toNumber();
            if (dr < 2) { dr = 2; }
            dc.fillCircle(cx - (2 * m).toNumber(), cy - (1 * m).toNumber(), dr);
            dc.fillCircle(cx + (2 * m).toNumber(), cy + (2 * m).toNumber(), dr);
            dc.drawLine(cx - (3 * m).toNumber(), cy - (4 * m).toNumber(), cx - (1 * m).toNumber(), cy - (4 * m).toNumber());
            dc.drawLine(cx + (1 * m).toNumber(), cy - (1 * m).toNumber(), cx + (3 * m).toNumber(), cy - (1 * m).toNumber());
        } else if (kind == Cfg.ICON_HR) {
            var hr = (2.2 * m).toNumber();
            if (hr < 2) { hr = 2; }
            dc.fillCircle(cx - hr + 1, cy - 1, hr);
            dc.fillCircle(cx + hr - 1, cy - 1, hr);
            setTri((cx - 2 * hr + 1).toFloat(), cy.toFloat(),
                   (cx + 2 * hr - 1).toFloat(), cy.toFloat(),
                   cx.toFloat(), cy.toFloat() + 4.5 * m);
            dc.fillPolygon(_triPts as Array<Point2D>);
        } else if (kind == Cfg.ICON_TEMP) {
            var br = (2.3 * m).toNumber();
            if (br < 2) { br = 2; }
            dc.fillCircle(cx, cy + (2 * m).toNumber(), br);
            dc.setPenWidth((2 * s).toNumber() < 2 ? 2 : (2 * s).toNumber());
            dc.drawLine(cx, cy - (4 * m).toNumber(), cx, cy + (2 * m).toNumber());
        } else if (kind == Cfg.ICON_BODY) {
            dc.setPenWidth((2 * s).toNumber() < 2 ? 2 : (2 * s).toNumber());
            dc.drawLine(cx + (1 * m).toNumber(), cy - (4 * m).toNumber(), cx - (2 * m).toNumber(), cy);
            dc.drawLine(cx - (2 * m).toNumber(), cy, cx + (2 * m).toNumber(), cy);
            dc.drawLine(cx + (2 * m).toNumber(), cy, cx - (1 * m).toNumber(), cy + (4 * m).toNumber());
        } else if (kind == Cfg.ICON_CAL) {
            drawDiamond(dc, cx, cy, r, col);
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(cx, cy + 1, 1);
        } else if (kind == Cfg.ICON_WEATHER) {
            var sr = (2 * m).toNumber();
            if (sr < 2) { sr = 2; }
            dc.fillCircle(cx, cy, sr);
            var d = (4.5 * m).toNumber();
            dc.drawLine(cx - d, cy, cx - sr - 1, cy);
            dc.drawLine(cx + sr + 1, cy, cx + d, cy);
            dc.drawLine(cx, cy - d, cx, cy - sr - 1);
            dc.drawLine(cx, cy + sr + 1, cx, cy + d);
        } else if (kind == Cfg.ICON_TIME) {
            dc.drawLine(cx - (4 * m).toNumber(), cy + (2 * m).toNumber(), cx + (4 * m).toNumber(), cy + (2 * m).toNumber());
            dc.drawArc(cx, cy + (2 * m).toNumber(), (3 * m).toNumber(), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        } else if (kind == Cfg.ICON_MSG) {
            dc.drawRoundedRectangle(cx - (4 * m).toNumber(), cy - (3 * m).toNumber(), (8 * m).toNumber(), (6 * m).toNumber(), 1);
            dc.fillCircle(cx, cy, 1);
        } else if (kind == Cfg.ICON_TREND) {
            dc.setPenWidth((2 * s).toNumber() < 2 ? 2 : (2 * s).toNumber());
            dc.drawLine(cx - (3 * m).toNumber(), cy + (3 * m).toNumber(), cx - (3 * m).toNumber(), cy + (1 * m).toNumber());
            dc.drawLine(cx, cy + (3 * m).toNumber(), cx, cy - (1 * m).toNumber());
            dc.drawLine(cx + (3 * m).toNumber(), cy + (3 * m).toNumber(), cx + (3 * m).toNumber(), cy - (3 * m).toNumber());
        }
    }

    private function setTri(x0 as Float, y0 as Float, x1 as Float, y1 as Float, x2 as Float, y2 as Float) as Void {
        var t0 = _triPts[0]; t0[0] = x0; t0[1] = y0;
        var t1 = _triPts[1]; t1[0] = x1; t1[1] = y1;
        var t2 = _triPts[2]; t2[0] = x2; t2[1] = y2;
    }

    private function setQuad(x0 as Float, y0 as Float, x1 as Float, y1 as Float,
                             x2 as Float, y2 as Float, x3 as Float, y3 as Float) as Void {
        var q0 = _quadPts[0]; q0[0] = x0; q0[1] = y0;
        var q1 = _quadPts[1]; q1[0] = x1; q1[1] = y1;
        var q2 = _quadPts[2]; q2[0] = x2; q2[1] = y2;
        var q3 = _quadPts[3]; q3[0] = x3; q3[1] = y3;
    }

    private function setChamferRect(x as Number, y as Number, w as Number, h as Number, c as Number) as Void {
        var x0 = x.toFloat();
        var y0 = y.toFloat();
        var x1 = (x + w).toFloat();
        var y1 = (y + h).toFloat();
        var cf = c.toFloat();
        var p0 = _octPts[0]; p0[0] = x0 + cf; p0[1] = y0;
        var p1 = _octPts[1]; p1[0] = x1 - cf; p1[1] = y0;
        var p2 = _octPts[2]; p2[0] = x1;      p2[1] = y0 + cf;
        var p3 = _octPts[3]; p3[0] = x1;      p3[1] = y1 - cf;
        var p4 = _octPts[4]; p4[0] = x1 - cf; p4[1] = y1;
        var p5 = _octPts[5]; p5[0] = x0 + cf; p5[1] = y1;
        var p6 = _octPts[6]; p6[0] = x0;      p6[1] = y1 - cf;
        var p7 = _octPts[7]; p7[0] = x0;      p7[1] = y0 + cf;
    }

    private function setRegularOctagon(cx as Float, cy as Float, r as Float) as Void {
        var step = TWO_PI / 8.0;
        var startAng = step * 0.5;
        for (var i = 0; i < 8; i++) {
            var a = startAng + i.toFloat() * step;
            var pt = _octPts[i];
            pt[0] = cx + Math.cos(a).toFloat() * r;
            pt[1] = cy + Math.sin(a).toFloat() * r;
        }
    }

    private function drawOctagonOutline(dc as Dc, col as Number, penW as Number) as Void {
        dc.setPenWidth(penW);
        dc.setColor(col, CLEAR);
        for (var i = 0; i < 8; i++) {
            var a = _octPts[i];
            var b = _octPts[(i + 1) % 8];
            dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                        (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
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

    private function drawFacetedCrystalHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                            len as Float, tail as Float, hw as Float,
                                            colLight as Number, colDark as Number) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;
        var bx = cx.toFloat() - ca * tail;
        var by = cy.toFloat() - sa * tail;
        var midX = cx.toFloat() + ca * (len * 0.24);
        var midY = cy.toFloat() + sa * (len * 0.24);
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

    private function drawPrismaticBladeHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                            len as Float, tail as Float, hw as Float,
                                            colLight as Number, colDark as Number, ridgeCol as Number,
                                            s as Float) as Void {
        if (!_pureBlack) {
            drawFacetedCrystalHand(dc, cx + (1 * s).toNumber(), cy + (2 * s).toNumber(), ang, len, tail, hw + 0.6 * s, Cfg.GLASS_SHADOW, Cfg.GLASS_SHADOW);
        }
        drawFacetedCrystalHand(dc, cx, cy, ang, len, tail, hw, colLight, colDark);
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(ridgeCol, CLEAR);
        dc.drawLine((cx + ca * (len * 0.16)).toNumber(), (cy + sa * (len * 0.16)).toNumber(),
                    (cx + ca * (len * 0.76)).toNumber(), (cy + sa * (len * 0.76)).toNumber());
    }

    private function drawSpectralSecondNeedle(dc as Dc, cx as Number, cy as Number, ang as Float,
                                              len as Float, tail as Float, s as Float) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var tx = (cx + ca * len).toNumber();
        var ty = (cy + sa * len).toNumber();
        var bx = (cx - ca * tail).toNumber();
        var by = (cy - sa * tail).toNumber();
        var cwX = (cx - ca * (tail * 0.70)).toNumber();
        var cwY = (cy - sa * (tail * 0.70)).toNumber();

        if (_ambientGlow && !_pureBlack) {
            dc.setPenWidth((5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
            dc.setColor(_accDim22, CLEAR);
            dc.drawLine(bx, by, tx, ty);
        }
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(bx, by, tx, ty);

        drawDiamond(dc, cwX, cwY, 4.2 * s, _effTert);
        drawDiamond(dc, cwX, cwY, 2.0 * s, BLACK);
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(tx, ty, (2.5 * s).toNumber() < 2 ? 2 : (2.5 * s).toNumber());
    }

    // ==================== ALWAYS-ON DISPLAY (Pure #000000, 0 px diff) ====================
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
            var rDial = 134.0 * s;
            for (var i = 0; i < 12; i++) {
                var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
                var ca = Math.cos(a).toFloat();
                var sa = Math.sin(a).toFloat();
                if (i % 3 == 0) {
                    var cCol = (i == 0) ? _accDim55 : ((i == 6) ? _tertDim36 : _secDim38);
                    drawDiamond(dc, (ax + ca * (rDial - 6.0 * s)).toNumber(), (ay + sa * (rDial - 6.0 * s)).toNumber(), 3.6 * s, cCol);
                } else {
                    dc.setPenWidth(1);
                    dc.setColor(_mutedDim42, CLEAR);
                    dc.drawLine((ax + ca * (rDial - 7.0 * s)).toNumber(), (ay + sa * (rDial - 7.0 * s)).toNumber(),
                                (ax + ca * rDial).toNumber(), (ay + sa * rDial).toNumber());
                }
            }
            var minFrac = ct.min.toFloat() / 60.0;
            var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
            drawFacetedCrystalHand(dc, ax, ay, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 12.0 * s, 5.0 * s, _dataDim55, _dataDim34);
            drawFacetedCrystalHand(dc, ax, ay, minFrac * TWO_PI - HALF_PI, rDial * 0.82, 14.0 * s, 3.6 * s, _accDim55, _secDim22);
            drawDiamond(dc, ax, ay, 4.8 * s, _accDim55);
            drawDiamond(dc, ax, ay, 2.0 * s, BLACK);

            if (_aodContent == 0) {
                var batt = System.getSystemStats().battery.toNumber();
                var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
                dc.setColor(_mutedDim42, CLEAR);
                dc.drawText(ax, ay + (162 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
            }
        } else {
            var tf = pick(_aodTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
            dc.setColor(_dataDim55, CLEAR);
            dc.drawText(ax, ay - (12 * s).toNumber(), tf, _timeStr, JUST);

            // Hairline dimmed tri-spectral divider
            var divY = ay + (46 * s).toNumber();
            var span = (54 * s).toNumber();
            var seg = (span * 2) / 3;
            dc.setPenWidth(1);
            dc.setColor(_tertDim36, CLEAR);
            dc.drawLine(ax - span, divY, ax - span + seg, divY);
            dc.setColor(_secDim38, CLEAR);
            dc.drawLine(ax - span + seg, divY, ax + span - seg, divY);
            dc.setColor(_accDim55, CLEAR);
            dc.drawLine(ax + span - seg, divY, ax + span, divY);

            if (_aodContent == 0) {
                var batt2 = System.getSystemStats().battery.toNumber();
                var sub2 = _showDate ? (_dateText + "  ·  " + batt2 + "%") : (batt2 + "%");
                dc.setColor(_mutedDim42, CLEAR);
                dc.drawText(ax, ay + (76 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub2, JUST);
            }
        }
    }
}
