import Toybox.Activity;
import Toybox.Application;
import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Terranova: flagship luxury expedition & alpine cartography watch face for Garmin fenix 8 AMOLED (454x454).
// Features 5 native on-watch styles (Alpine Expedition, Topo Digital, Compass Rose Hybrid,
// Summit Horizon, and Pure AMOLED Black Field #000000), 5 native on-watch configurable chamfered
// expedition complication bays (WatchFaceConfig API 5.1.0), 16 earthy/alpine harmonic accent palettes,
// 10 high-contrast data colors, official Hold-to-Launch via Complications.exitTo, smooth ~15 fps
// High-Power zero-allocation animation, and burn-in-safe 0-px-diff Always-On Display.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 67;      // ~15 fps (above Garmin's 50 ms minimum)
    private const BREATH_PERIOD_MS = 3600;
    private const TOPO_PERIOD_MS = 4800;
    private const DRIFT_PERIOD_MS = 6400;
    private const BAR_ANIM_MS = 650;
    private const SEC_PULSE_MS = 550;
    private const TWO_PI = 6.283185307179586;
    private const HALF_PI = 1.5707963267948966;

    private const TOPO_RING_COUNT = 7;
    private const TOPO_VERTS = 32;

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

    // Native WatchFaceConfig state (style, accent, data color, 5 complication IDs)
    private var _style as Number = Cfg.DEFAULT_STYLE;
    private var _acc as Number = Cfg.DEFAULT_ACCENT;
    private var _dataCol as Number = Cfg.DEFAULT_DATA;
    private var _slotCompIds as Array<Complications.Id?>;

    // Effective resolved palette (honors companion ColorTheme override when non-zero)
    private var _effAcc as Number = Cfg.DEFAULT_ACCENT;
    private var _effSec as Number = 0xF0C24B;
    private var _effData as Number = Cfg.DEFAULT_DATA;
    private var _pureBlack as Boolean = false;

    // Pre-computed palette cache (zero per-frame recomputation)
    private var _accBright as Number = 0;
    private var _accDim55 as Number = 0;
    private var _accDim32 as Number = 0;
    private var _secDim68 as Number = 0;
    private var _secDim40 as Number = 0;
    private var _secDim22 as Number = 0;
    private var _dataDim55 as Number = 0;
    private var _dataDim34 as Number = 0;
    private var _lblCol as Number = 0;
    private var _mutedDim68 as Number = 0;
    private var _mutedDim44 as Number = 0;
    private var _mutedDim24 as Number = 0;
    private var _lowDim25 as Number = 0;

    // Rich alpine-obsidian & brushed titanium surface cache (unused when _pureBlack is true)
    private var _bgRing1 as Number = 0;
    private var _bgRing2 as Number = 0;
    private var _bgRing3 as Number = 0;
    private var _bgRing4 as Number = 0;
    private var _bgRing5 as Number = 0;
    private var _topoBase as Number = 0;
    private var _topoPulse as Number = 0;
    private var _bayFillBot as Number = 0;
    private var _bayFillTop as Number = 0;
    private var _bayBorderOuter as Number = 0;
    private var _bayBorderInner as Number = 0;
    private var _baySpec as Number = 0;
    private var _bezelRim as Number = 0;
    private var _ridgeFar as Number = 0;
    private var _ridgeMid as Number = 0;
    private var _ridgeNear as Number = 0;
    private var _blackBayBorder as Number = 0;
    private var _blackBaySpec as Number = 0;

    // Phone-side Connect IQ settings cache (matches properties.xml)
    private var _colorTheme as Number = Cfg.THEME_ON_WATCH;
    private var _topoDetail as Number = 0;
    private var _timeFormat as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _showDate as Boolean = true;
    private var _dateFormat as Number = 0;
    private var _showCompass as Boolean = true;
    private var _bayFrames as Boolean = true;
    private var _calGoal as Number = 2400;
    private var _hrMax as Number = 190;
    private var _aodContent as Number = 0;
    private var _burnInShift as Boolean = true;

    // Screen geometry & pre-allocated slot buffers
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
    private var _summitTimeFont as VectorFont? = null;
    private var _insetTimeFont as VectorFont? = null;
    private var _secFont as VectorFont? = null;
    private var _dateFont as VectorFont? = null;
    private var _cardinalFont as VectorFont? = null;
    private var _degFont as VectorFont? = null;
    private var _bayValFont as VectorFont? = null;
    private var _bayValCompactFont as VectorFont? = null;
    private var _bayLblFont as VectorFont? = null;
    private var _aodTimeFont as VectorFont? = null;

    // Pre-computed topographic contour coordinate cache (zero per-frame trig or allocations)
    private var _topoW as Number = -1;
    private var _topoX as Array<Array<Number>>;
    private var _topoY as Array<Array<Number>>;

    // Reusable polygon & vector buffers (strictly zero per-frame heap allocations)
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

    private var _chamferPts as Array<Array<Numeric>>;
    private var _facetA as Array<Array<Numeric>>;
    private var _facetB as Array<Array<Numeric>>;
    private var _batonPts as Array<Array<Numeric>>;
    private var _triPts as Array<Array<Numeric>>;
    private var _diamondPts as Array<Array<Numeric>>;
    private var _ridgePts as Array<Array<Numeric>>;
    private var _highlightDrawable as TileHighlightDrawable;

    function initialize(editMode as Boolean, configId as WatchFaceConfig.Id?) {
        WatchFace.initialize();
        _editMode = editMode;
        _configId = configId;
        _animAnchorMs = System.getTimer();
        _secAnchorMs = _animAnchorMs;

        _slotCompIds = [null, null, null, null, null];
        _slotRects = [
            [0, 0, 148, 38, 9, 1],
            [0, 0, 88, 72, 9, 2],
            [0, 0, 88, 72, 9, 2],
            [0, 0, 134, 62, 9, 0],
            [0, 0, 134, 62, 9, 0]
        ];
        _slotVals = ["--", "--", "--", "--", "--"];
        _slotLbls = ["BAT", "ALT", "TEMP", "STEPS", "HR"];
        _slotFracs = [-1.0, -1.0, -1.0, -1.0, -1.0];
        _slotLowBatt = [false, false, false, false, false];
        _slotIcons = [Cfg.ICON_BATT, Cfg.ICON_ALT, Cfg.ICON_TEMP, Cfg.ICON_STEPS, Cfg.ICON_HR];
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
        for (var ti = 0; ti < 72; ti++) {
            var ta = (ti.toFloat() * 5.0 / 360.0) * TWO_PI - HALF_PI;
            _tickCos.add(Math.cos(ta).toFloat());
            _tickSin.add(Math.sin(ta).toFloat());
        }

        _chamferPts = [
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0],
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]
        ];
        _facetA = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _facetB = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _batonPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _triPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _diamondPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _ridgePts = [
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0],
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0],
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]
        ];
        _topoX = new Array<Array<Number>>[TOPO_RING_COUNT];
        _topoY = new Array<Array<Number>>[TOPO_RING_COUNT];
        for (var r = 0; r < TOPO_RING_COUNT; r++) {
            _topoX[r] = new Array<Number>[TOPO_VERTS];
            _topoY[r] = new Array<Number>[TOPO_VERTS];
        }
        _highlightDrawable = new TileHighlightDrawable();

        initDefaultComplications();
        refreshAppSettings();
        rebuildPaletteCache();
        TileLayout.fillScaled(_style, _screenW, _slotRects);
        buildTopoCache(_screenW);
    }

    private function initDefaultComplications() as Void {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var defType = Cfg.DEFAULT_COMP_TYPES[i] as Complications.Type;
            _slotCompIds[i] = new Complications.Id(defType);
            _slotLbls[i] = ComplicationStore.defaultLabelForType(defType);
            _slotIcons[i] = ComplicationStore.iconForType(defType);
        }
    }

    // Pre-computes 7 organic multi-peak cartographic elevation contour loops once per screen resolution.
    private function buildTopoCache(w as Number) as Void {
        if (w == _topoW) { return; }
        _topoW = w;
        var s = w.toFloat() / 454.0;
        var cx = w.toFloat() * 0.5;
        var cy = w.toFloat() * 0.5;
        var maxR = 198.0 * s;

        // [centerX, centerY, baseRadius, amp2, ph2, amp3, ph3]
        var specs = [
            [154.0, 148.0,  28.0, 0.18,  0.5, 0.11, -0.7],
            [154.0, 148.0,  54.0, 0.20,  0.6, 0.10, -0.8],
            [154.0, 148.0,  84.0, 0.17,  0.7, 0.09, -0.5],
            [154.0, 148.0, 118.0, 0.14,  0.5, 0.08, -0.6],
            [302.0, 294.0,  32.0, 0.21, -0.9, 0.10,  1.1],
            [302.0, 294.0,  64.0, 0.19, -0.8, 0.11,  1.0],
            [227.0, 227.0, 166.0, 0.08,  0.4, 0.05, -0.7]
        ];

        for (var r = 0; r < TOPO_RING_COUNT; r++) {
            var sp = specs[r] as Array<Float>;
            var ocx = sp[0] * s;
            var ocy = sp[1] * s;
            var rBase = sp[2] * s;
            var a2 = sp[3];
            var p2 = sp[4];
            var a3 = sp[5];
            var p3 = sp[6];
            var xs = _topoX[r];
            var ys = _topoY[r];
            for (var k = 0; k < TOPO_VERTS; k++) {
                var ang = (k.toFloat() / TOPO_VERTS.toFloat()) * TWO_PI;
                var rad = rBase * (1.0 + a2 * Math.sin(2.0 * ang + p2).toFloat() + a3 * Math.cos(3.0 * ang + p3).toFloat());
                var px = ocx + Math.cos(ang).toFloat() * rad;
                var py = ocy + Math.sin(ang).toFloat() * rad;
                // Keep contour vertices smoothly tucked inside the compass bezel
                var dx = px - cx;
                var dy = py - cy;
                var dist = Math.sqrt(dx * dx + dy * dy).toFloat();
                if (dist > maxR && dist > 1.0) {
                    var clampF = maxR / dist;
                    px = cx + dx * clampF;
                    py = cy + dy * clampF;
                }
                xs[k] = px.toNumber();
                ys[k] = py.toNumber();
            }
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

        _accBright = Cfg.lerp(_effAcc, WHITE, 0.40);
        _accDim55 = Cfg.dim(_effAcc, 0.55);
        _accDim32 = Cfg.dim(_effAcc, 0.32);

        _secDim68 = Cfg.dim(_effSec, 0.78);
        _secDim40 = Cfg.dim(_effSec, 0.44);
        _secDim22 = Cfg.dim(_effSec, 0.22);

        _dataDim55 = Cfg.dim(_effData, 0.55);
        _dataDim34 = Cfg.dim(_effData, 0.34);

        _lblCol = Cfg.lerp(Cfg.MUTED_LABEL, _effSec, 0.20);
        _mutedDim68 = Cfg.dim(_lblCol, 0.84);
        _mutedDim44 = Cfg.dim(_lblCol, 0.56);
        _mutedDim24 = Cfg.dim(_lblCol, 0.32);
        _lowDim25 = Cfg.dim(Cfg.LOW_BATT_RED, 0.25);

        // Rich alpine-obsidian & brushed titanium surfaces (never drawn when _pureBlack is true)
        _bgRing1 = Cfg.lerp(0x05080A, _effSec, 0.03);
        _bgRing2 = Cfg.lerp(0x080D10, _effSec, 0.04);
        _bgRing3 = Cfg.lerp(0x0C1317, _effAcc, 0.04);
        _bgRing4 = Cfg.lerp(0x10181D, _effAcc, 0.05);
        _bgRing5 = Cfg.lerp(0x141E24, _effAcc, 0.06);

        // Keep engraved topographic contours subtle behind text so legibility always wins
        _topoBase = Cfg.lerp(0x182228, _effSec, 0.12);
        _topoPulse = Cfg.lerp(0x243138, _effAcc, 0.30);

        _bayFillBot = Cfg.lerp(Cfg.BAY_BG, _effSec, 0.05);
        _bayFillTop = Cfg.lerp(Cfg.BAY_BG_TOP, _effAcc, 0.07);
        _bayBorderOuter = Cfg.lerp(0x3B4C56, _effAcc, 0.36);
        _bayBorderInner = Cfg.lerp(0x070B0E, _effSec, 0.04);
        _baySpec = Cfg.lerp(_effSec, WHITE, 0.42);
        _bezelRim = Cfg.lerp(0x41535D, _effSec, 0.30);

        _ridgeFar = Cfg.lerp(0x131D22, _effSec, 0.12);
        _ridgeMid = Cfg.lerp(0x1B262D, _effAcc, 0.14);
        _ridgeNear = Cfg.lerp(0x0A1014, _effAcc, 0.05);

        // Ultra-crisp hairlines for Full AMOLED Black Field (exact #000000 canvas + bay interiors)
        _blackBayBorder = Cfg.lerp(Cfg.dim(_effAcc, 0.72), _effSec, 0.28);
        _blackBaySpec = Cfg.lerp(_effAcc, WHITE, 0.48);
    }

    public function refreshAppSettings() as Void {
        // RC-9: in edit mode never re-read Properties once loaded.
        if (_editMode && _appSettingsLoaded) { return; }
        var nColorTheme = Cfg.num("ColorTheme", Cfg.THEME_ON_WATCH);
        var nTopoDetail = Cfg.num("TopoDetail", 0);
        var nTimeFormat = Cfg.num("TimeFormat", 0);
        var nShowSeconds = Cfg.flag("ShowSeconds", true);
        var nShowDate = Cfg.flag("ShowDate", true);
        var nDateFormat = Cfg.num("DateFormat", 0);
        var nShowCompass = Cfg.flag("ShowCompass", true);
        var nBayFrames = Cfg.flag("BayFrames", true);
        var nCalGoal = Cfg.num("CalGoal", 2400);
        var nHrMax = Cfg.num("HrMax", 190);
        var nAodContent = Cfg.num("AodContent", 0);
        var nBurnInShift = Cfg.flag("BurnInShift", true);
        var changed = !_appSettingsLoaded || nColorTheme != _colorTheme || nTopoDetail != _topoDetail || nTimeFormat != _timeFormat || nShowSeconds != _showSeconds || nShowDate != _showDate || nDateFormat != _dateFormat || nShowCompass != _showCompass || nBayFrames != _bayFrames || nCalGoal != _calGoal || nHrMax != _hrMax || nAodContent != _aodContent || nBurnInShift != _burnInShift;
        _colorTheme = nColorTheme;
        _topoDetail = nTopoDetail;
        _timeFormat = nTimeFormat;
        _showSeconds = nShowSeconds;
        _showDate = nShowDate;
        _dateFormat = nDateFormat;
        _showCompass = nShowCompass;
        _bayFrames = nBayFrames;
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
        buildTopoCache(_screenW);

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
            ? pick(_bayValCompactFont, Graphics.FONT_XTINY)
            : pick(_bayValFont, Graphics.FONT_SMALL);
        var lf = pick(_bayLblFont, Graphics.FONT_XTINY);
        return [vf, lf];
    }

    private function rectKeyOf(rect as Array<Number>) as String {
        return rect[0].toString() + "," + rect[1].toString() + "," + rect[2].toString() + ","
            + rect[3].toString() + "," + rect[4].toString() + "," + rect[5].toString();
    }

    // Native Watch Face Editor: returns highlight drawable + bounding box for a complication bay.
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

    // Returns 1..5 if (x, y) lies within a bay in the active style, otherwise null.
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
        _summitTimeFont = vfont(true, 82.0, w);
        _insetTimeFont = vfont(true, Cfg.FONT_INSET_TIME, w);
        _secFont = vfont(true, Cfg.FONT_SEC, w);
        _dateFont = vfont(true, Cfg.FONT_DATE, w);
        _cardinalFont = vfont(true, Cfg.FONT_CARDINAL, w);
        _degFont = vfont(true, Cfg.FONT_DEG, w);
        _bayValFont = vfont(true, Cfg.FONT_BAY_VAL, w);
        _bayValCompactFont = vfont(true, Cfg.FONT_BAY_VAL_COMPACT, w);
        _bayLblFont = vfont(true, Cfg.FONT_BAY_LBL, w);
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

    // RC-11: heading cached once per second instead of per frame.
    private var _headingCacheBucket as Number = -1;
    private var _headingCacheDeg as Float = 0.0;

    // Safely reads live activity heading if available, otherwise returns a gentle compass shimmer angle.
    private function readHeadingDeg(animMs as Number) as Float {
        if (_editMode) { return 0.0; }
        var bucket = animMs / 1000;
        if (bucket == _headingCacheBucket) {
            return _headingCacheDeg;
        }
        var deg = -1.0;
        if ((Toybox has :Activity) && (Activity has :getActivityInfo)) {
            try {
                var aInfo = Activity.getActivityInfo();
                if (aInfo != null && (aInfo has :currentHeading) && aInfo.currentHeading != null) {
                    deg = (aInfo.currentHeading as Float) * 57.2957795;
                    while (deg < 0.0) { deg += 360.0; }
                    while (deg >= 360.0) { deg -= 360.0; }
                }
            } catch (e) {
                // Safe fallback to gentle compass drift
            }
        }
        if (deg < 0.0) {
            var ph = ((animMs % DRIFT_PERIOD_MS).toFloat() / DRIFT_PERIOD_MS.toFloat()) * TWO_PI;
            deg = (Math.sin(ph) * 5.0).toFloat();
            if (deg < 0.0) { deg += 360.0; }
        }
        _headingCacheBucket = bucket;
        _headingCacheDeg = deg;
        return deg;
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
        buildTopoCache(w);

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
        var topoPhase = _editMode ? 0.35 : ((animMs % TOPO_PERIOD_MS).toFloat() / TOPO_PERIOD_MS.toFloat());
        var driftPhase = _editMode ? 0.0 : ((animMs % DRIFT_PERIOD_MS).toFloat() / DRIFT_PERIOD_MS.toFloat());

        // Always start from pure OLED black (#000000)
        dc.setColor(WHITE, BLACK);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        var baseStyle = Cfg.baseLayoutStyle(_style);
        if (baseStyle == Cfg.STYLE_TOPO_DIGITAL) {
            drawStyleTopoDigital(dc, cx, cy, s, smoothSec, breath, secPulse, topoPhase, driftPhase, animMs);
        } else if (baseStyle == Cfg.STYLE_COMPASS) {
            drawStyleCompass(dc, cx, cy, s, ct, smoothSec, breath, topoPhase);
        } else if (baseStyle == Cfg.STYLE_SUMMIT) {
            drawStyleSummit(dc, cx, cy, s, ct, smoothSec, breath, secPulse, topoPhase, driftPhase);
        } else {
            drawStyleAlpine(dc, cx, cy, s, ct, smoothSec, breath, topoPhase);
        }
    }

    // ==================== ALPINE BACKDROP & ENGRAVED TOPOGRAPHIC CONTOURS ====================
    // Strictly skipped in Full AMOLED Black mode (_pureBlack == true) so open canvas is exact RGB(0,0,0).
    private function drawAlpineBackdrop(dc as Dc, cx as Number, cy as Number, s as Float,
                                        topoPhase as Float, drawContours as Boolean) as Void {
        if (_pureBlack) {
            return;
        }
        dc.setColor(_bgRing1, CLEAR);
        dc.fillCircle(cx, cy, (224 * s).toNumber());
        dc.setColor(_bgRing2, CLEAR);
        dc.fillCircle(cx, cy, (200 * s).toNumber());
        dc.setColor(_bgRing3, CLEAR);
        dc.fillCircle(cx, cy, (172 * s).toNumber());
        dc.setColor(_bgRing4, CLEAR);
        dc.fillCircle(cx, cy, (140 * s).toNumber());
        dc.setColor(_bgRing5, CLEAR);
        dc.fillCircle(cx, cy, (104 * s).toNumber());

        if (drawContours && _topoDetail == 0) {
            drawTopoContours(dc, topoPhase);
        }
    }

    private function drawTopoContours(dc as Dc, topoPhase as Float) as Void {
        dc.setPenWidth(1);
        for (var r = 0; r < TOPO_RING_COUNT; r++) {
            // Subtle elevation contour pulse sweeping gently across elevation bands
            var ringPos = r.toFloat() / TOPO_RING_COUNT.toFloat();
            var d = topoPhase - ringPos;
            if (d < 0.0) { d = -d; }
            if (d > 0.5) { d = 1.0 - d; }
            var glow = _editMode ? 0.0 : (1.0 - Cfg.clamp01(d * 3.8));
            var col = Cfg.lerp(_topoBase, _topoPulse, glow * 0.85);
            dc.setColor(col, CLEAR);

            var xs = _topoX[r];
            var ys = _topoY[r];
            for (var k = 0; k < TOPO_VERTS; k++) {
                var nk = (k + 1 == TOPO_VERTS) ? 0 : (k + 1);
                dc.drawLine(xs[k], ys[k], xs[nk], ys[nk]);
            }
        }
    }

    // ==================== 360-DEGREE EXPEDITION COMPASS BEZEL ====================
    private function drawCompassBezel(dc as Dc, cx as Number, cy as Number, s as Float,
                                      breath as Float, showDegrees as Boolean) as Void {
        var rOut = 223.0 * s;
        var rIn = 207.0 * s;

        if (_pureBlack) {
            dc.setPenWidth(1);
            dc.setColor(_accDim55, CLEAR);
            dc.drawCircle(cx, cy, rOut.toNumber());
        } else {
            dc.setPenWidth(1);
            dc.setColor(_bezelRim, CLEAR);
            dc.drawCircle(cx, cy, rOut.toNumber());
            dc.setColor(_mutedDim24, CLEAR);
            dc.drawCircle(cx, cy, rIn.toNumber());
        }

        if (!_showCompass) {
            // Clean 12-hour precision expedition indices when compass markers are toggled off
            for (var h = 0; h < 12; h++) {
                var ha = (h.toFloat() / 12.0) * TWO_PI - HALF_PI;
                var isCard = (h % 3 == 0);
                drawRadialBaton(dc, cx, cy, ha, rOut - (isCard ? 13.0 : 8.5) * s, rOut - 2.0 * s,
                                (isCard ? 2.1 : 1.3) * s, (h == 0) ? _effAcc : (isCard ? _effData : _mutedDim68));
            }
            return;
        }

        // 72 precision degree ticks (every 5 deg) around 360 deg compass bezel
        for (var i = 0; i < 72; i++) {
            var deg = i * 5;
            // Clear cardinal text zones at 0/90/180/270
            if (deg == 0 || deg == 90 || deg == 180 || deg == 270) {
                continue;
            }
            var a = (deg.toFloat() / 360.0) * TWO_PI - HALF_PI;
            var ca = _tickCos[i];
            var sa = _tickSin[i];
            var is30 = (deg % 30 == 0);
            var is15 = (deg % 15 == 0);

            if (is30) {
                drawRadialBaton(dc, cx, cy, a, rOut - 13.0 * s, rOut - 2.0 * s, 1.7 * s, _effData);
            } else if (is15) {
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_secDim68, CLEAR);
                dc.drawLine((cx + ca * (rOut - 10.0 * s)).toNumber(), (cy + sa * (rOut - 10.0 * s)).toNumber(),
                            (cx + ca * (rOut - 2.0 * s)).toNumber(), (cy + sa * (rOut - 2.0 * s)).toNumber());
            } else {
                dc.setPenWidth(1);
                dc.setColor(_pureBlack ? _mutedDim44 : _mutedDim24, CLEAR);
                dc.drawLine((cx + ca * (rOut - 6.0 * s)).toNumber(), (cy + sa * (rOut - 6.0 * s)).toNumber(),
                            (cx + ca * (rOut - 1.5 * s)).toNumber(), (cy + sa * (rOut - 1.5 * s)).toNumber());
            }
        }

        // Glowing Expedition Copper North Chevron Triangle at 12 o'clock (000 deg)
        var nCol = Cfg.lerp(_effAcc, _accBright, 0.45 * breath);
        var t0 = _triPts[0]; t0[0] = cx.toFloat(); t0[1] = (12.0 * s);
        var t1 = _triPts[1]; t1[0] = (cx - 8.0 * s); t1[1] = (26.0 * s);
        var t2 = _triPts[2]; t2[0] = (cx + 8.0 * s); t2[1] = (26.0 * s);
        dc.setColor(nCol, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);

        var cf = pick(_cardinalFont, Graphics.FONT_XTINY);
        dc.setColor(nCol, CLEAR);
        dc.drawText(cx, (37 * s).toNumber(), cf, "N", JUST);

        // E / S / W crisp cardinal bezel markers
        var cardCol = _pureBlack ? _effData : _effSec;
        dc.setColor(cardCol, CLEAR);
        dc.drawText(cx + (206 * s).toNumber(), cy, cf, "E", JUST);
        dc.drawText(cx, cy + (206 * s).toNumber(), cf, "S", JUST);
        dc.drawText(cx - (206 * s).toNumber(), cy, cf, "W", JUST);

        if (showDegrees) {
            var df = pick(_degFont, Graphics.FONT_XTINY);
            var rTxt = 195.0 * s;
            // Place degree markers in the 4 open diagonal azimuth bays (030, 150, 210, 330)
            // so zero labels collide with the 4 navigator complication pods at 60/120/240/300 deg.
            dc.setColor(_pureBlack ? _lblCol : _mutedDim68, CLEAR);
            dc.drawText((cx + 0.5000 * rTxt).toNumber(), (cy - 0.8660 * rTxt).toNumber(), df, "030", JUST);
            dc.drawText((cx + 0.5000 * rTxt).toNumber(), (cy + 0.8660 * rTxt).toNumber(), df, "150", JUST);
            dc.drawText((cx - 0.5000 * rTxt).toNumber(), (cy + 0.8660 * rTxt).toNumber(), df, "210", JUST);
            dc.drawText((cx - 0.5000 * rTxt).toNumber(), (cy - 0.8660 * rTxt).toNumber(), df, "330", JUST);
        }
    }

    // ==================== STYLE 1 & 5: ALPINE EXPEDITION (+ AMOLED BLACK FIELD) ====================
    private function drawStyleAlpine(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float,
                                     breath as Float, topoPhase as Float) as Void {
        drawAlpineBackdrop(dc, cx, cy, s, topoPhase, true);
        drawCompassBezel(dc, cx, cy, s, breath, false);

        // Crisp inner minute/azimuth chapter track framing the analog field
        var rTrack = 194.0 * s;
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _accDim32 : _mutedDim24, CLEAR);
        dc.drawCircle(cx, cy, rTrack.toNumber());

        // Date eyebrow neatly positioned below Slot 1 crown bay
        if (_showDate) {
            drawDateEyebrow(dc, cx, (104 * s).toNumber(), s);
        }

        // Subtle animated alpine ridge contour arc in the lower horizon amphitheater (y = 358..396)
        // Skipped in Pure AMOLED Black Field so open canvas remains pure #000000
        if (!_pureBlack) {
            drawLowerHorizonRidge(dc, cx, s, smoothSec, breath);
        }

        // 5 rugged chamfered expedition instrument bays (drawn beneath analog hands)
        drawAllBays(dc, s);

        // Luminous expedition broad-arrow / syringe hands with dark backing halo
        var secFrac = smoothSec / 60.0;
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
        var hrAng = hrFrac * TWO_PI - HALF_PI;
        var minAng = minFrac * TWO_PI - HALF_PI;

        drawExpeditionHourHand(dc, cx, cy, hrAng, 108.0 * s, 22.0 * s, 7.2 * s, s, false);
        drawExpeditionMinuteHand(dc, cx, cy, minAng, 162.0 * s, 26.0 * s, 5.2 * s, s, false);

        if (_showSeconds) {
            drawCompassSecondHand(dc, cx, cy, secFrac * TWO_PI - HALF_PI, 184.0 * s, 32.0 * s, s);
        }

        drawCenterPinion(dc, cx, cy, (8 * s).toNumber(), s);
    }

    // Animated lower horizon alpine elevation profile tucked cleanly under Slots 4 & 5 in Style 1
    private function drawLowerHorizonRidge(dc as Dc, cx as Number, s as Float,
                                           smoothSec as Float, breath as Float) as Void {
        var baseY = 392.0 * s;
        var xL = cx - 92.0 * s;
        var span = 184.0 * s;
        var elevs = [2.0, 9.0, 17.0, 13.0, 26.0, 32.0, 21.0, 29.0, 16.0, 10.0, 2.0];

        // Fill subtle alpine peak silhouette
        for (var i = 0; i < 11; i++) {
            var px = xL + (span * i.toFloat() / 10.0);
            var breatheH = (i == 4 || i == 5 || i == 7) ? (1.5 * breath * s) : 0.0;
            var py = baseY - (elevs[i] as Float) * s - breatheH;
            var rp = _ridgePts[i];
            rp[0] = px;
            rp[1] = py;
        }
        var rpEnd = _ridgePts[11];
        rpEnd[0] = xL + span;
        rpEnd[1] = baseY;

        dc.setColor(_ridgeMid, CLEAR);
        dc.fillPolygon(_ridgePts as Array<Point2D>);

        // Crisp illuminated crest contour polyline
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_secDim68, CLEAR);
        for (var j = 0; j < 10; j++) {
            var a = _ridgePts[j];
            var b = _ridgePts[j + 1];
            dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                        (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
        }

        // Gliding luminous alpine waypoint dot traversing the ridge across 60s
        if (_showSeconds) {
            var posF = Cfg.clamp01(smoothSec / 60.0) * 10.0;
            var idx = posF.toNumber();
            if (idx > 9) { idx = 9; }
            var frac = posF - idx.toFloat();
            var pA = _ridgePts[idx];
            var pB = _ridgePts[idx + 1];
            var wx = ((pA[0] as Float) + ((pB[0] as Float) - (pA[0] as Float)) * frac).toNumber();
            var wy = ((pA[1] as Float) + ((pB[1] as Float) - (pA[1] as Float)) * frac).toNumber();
            dc.setColor(_effAcc, CLEAR);
            dc.fillCircle(wx, wy, (4 * s).toNumber() < 2 ? 2 : (4 * s).toNumber());
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(wx, wy, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        }
    }

    // ==================== STYLE 2: TOPO DIGITAL ====================
    private function drawStyleTopoDigital(dc as Dc, cx as Number, cy as Number, s as Float,
                                          smoothSec as Float, breath as Float, secPulse as Float,
                                          topoPhase as Float, driftPhase as Float, animMs as Number) as Void {
        drawAlpineBackdrop(dc, cx, cy, s, topoPhase, true);

        // Crisp outer instrument bezel hairline + 12 perimeter ticks + gliding seconds jewel
        var rOut = 222.0 * s;
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _accDim55 : _bezelRim, CLEAR);
        dc.drawCircle(cx, cy, rOut.toNumber());
        for (var i = 0; i < 12; i++) {
            var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
            drawRadialBaton(dc, cx, cy, a, rOut - ((i % 3 == 0) ? 9.0 : 5.5) * s, rOut - 1.5 * s,
                            ((i % 3 == 0) ? 1.8 : 1.0) * s, (i % 3 == 0) ? _effAcc : _mutedDim44);
        }
        if (_showSeconds) {
            var sAng = (smoothSec / 60.0) * TWO_PI - HALF_PI;
            var sxDot = (cx + Math.cos(sAng).toFloat() * (217.0 * s)).toNumber();
            var syDot = (cy + Math.sin(sAng).toFloat() * (217.0 * s)).toNumber();
            dc.setColor(_effAcc, CLEAR);
            dc.fillCircle(sxDot, syDot, (4 * s).toNumber() < 3 ? 3 : (4 * s).toNumber());
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(sxDot, syDot, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        }

        // Sliding upper compass heading tape (330 · N · 030)
        if (_showCompass) {
            drawHeadingTape(dc, cx, (46 * s).toNumber(), s, readHeadingDeg(animMs));
        }

        // Date eyebrow cleanly positioned between Slot 1 and Hero Digital Clock
        if (_showDate) {
            drawDateEyebrow(dc, cx, (119 * s).toNumber(), s);
        }

        // Oversized expedition digital clock (y = 166*s)
        var ty = (166 * s).toNumber();
        var hf = pick(_heroTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var timeWs = timeTextWidths(dc, hf, 1);
        var hhW = timeWs[0];
        var mmW = timeWs[1];
        var colonGap = (20 * s).toNumber();
        var totalW = hhW + colonGap + mmW;
        var startX = cx - totalW / 2;
        var mmCx = startX + hhW + colonGap + mmW / 2;

        if (!_pureBlack) {
            dc.setColor(_accDim32, CLEAR);
            dc.drawText(mmCx, ty + (2 * s).toNumber(), hf, _mmStr, JUST);
        }
        dc.setColor(_effData, CLEAR);
        dc.drawText(startX + hhW / 2, ty, hf, _hhStr, JUST);
        dc.setColor(_effAcc, CLEAR);
        dc.drawText(mmCx, ty, hf, _mmStr, JUST);

        // Twin chamfered diamond colon pips
        var colX = startX + hhW + colonGap / 2;
        var pipCol = Cfg.lerp(_effSec, _accBright, 0.35 + 0.65 * breath);
        drawDiamond(dc, colX, ty - (15 * s).toNumber(), 4.0 * s, pipCol);
        drawDiamond(dc, colX, ty + (14 * s).toNumber(), 4.0 * s, pipCol);

        // Rugged chamfered seconds badge to right of clock
        if (_showSeconds) {
            drawSecondsBadge(dc, startX + totalW + (30 * s).toNumber(), ty + (10 * s).toNumber(), s, smoothSec, secPulse);
        }

        // Live animated topographic terrain ridge & contour waves sweeping gently across middle band
        drawAnimatedTerrainBand(dc, cx, (226 * s).toNumber(), s, driftPhase, breath);

        // 5 chamfered titanium data bays
        drawAllBays(dc, s);

        // Subtle cartographic scale rule at bottom
        var sy = (394 * s).toNumber();
        var hw = (54 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_mutedDim44, CLEAR);
        dc.drawLine(cx - hw, sy, cx + hw, sy);
        dc.drawLine(cx - hw, sy - (3 * s).toNumber(), cx - hw, sy + (3 * s).toNumber());
        dc.drawLine(cx, sy - (3 * s).toNumber(), cx, sy + (3 * s).toNumber());
        dc.drawLine(cx + hw, sy - (3 * s).toNumber(), cx + hw, sy + (3 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        dc.fillRectangle(cx - hw, sy - 1, hw, 2);
        dc.setColor(_pureBlack ? _lblCol : _mutedDim68, CLEAR);
        dc.drawText(cx, sy + (14 * s).toNumber(), pick(_degFont, Graphics.FONT_XTINY), "TERRANOVA  ·  1:25K", JUST);
    }

    private function drawHeadingTape(dc as Dc, cx as Number, y as Number, s as Float, headingDeg as Float) as Void {
        var halfW = 86.0 * s;
        var pxPerDeg = 1.65 * s;

        // Horizon baseline rail
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _accDim32 : _mutedDim44, CLEAR);
        dc.drawLine((cx - halfW).toNumber(), y + (10 * s).toNumber(), (cx + halfW).toNumber(), y + (10 * s).toNumber());

        // Glowing Expedition Copper center lubber chevron pointing at live heading
        var t0 = _triPts[0]; t0[0] = cx.toFloat(); t0[1] = y + 10.0 * s;
        var t1 = _triPts[1]; t1[0] = cx - 5.0 * s; t1[1] = y + 16.0 * s;
        var t2 = _triPts[2]; t2[0] = cx + 5.0 * s; t2[1] = y + 16.0 * s;
        dc.setColor(_effAcc, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);

        // Ticks & degree/cardinal labels every 15 degrees visible within [-50..+50] deg window
        var centerStep = ((headingDeg / 15.0) + 0.5).toNumber();
        var df = pick(_degFont, Graphics.FONT_XTINY);
        var cf = pick(_cardinalFont, Graphics.FONT_XTINY);
        for (var k = -4; k <= 4; k++) {
            var tickDeg = (centerStep + k) * 15;
            var diff = tickDeg.toFloat() - headingDeg;
            while (diff > 180.0) { diff -= 360.0; }
            while (diff < -180.0) { diff += 360.0; }
            var tx = cx.toFloat() + diff * pxPerDeg;
            if (tx < (cx - halfW + 4.0 * s) || tx > (cx + halfW - 4.0 * s)) {
                continue;
            }
            var normDeg = tickDeg % 360;
            if (normDeg < 0) { normDeg += 360; }
            var isCard = (normDeg % 90 == 0);
            var is30 = (normDeg % 30 == 0);

            dc.setPenWidth(isCard ? 2 : 1);
            dc.setColor(isCard ? _effAcc : (is30 ? _effSec : _mutedDim44), CLEAR);
            var tickH = isCard ? 7.0 * s : (is30 ? 5.5 * s : 3.5 * s);
            dc.drawLine(tx.toNumber(), (y + 10.0 * s - tickH).toNumber(), tx.toNumber(), (y + 10.0 * s).toNumber());

            if (isCard) {
                var cLbl = (normDeg == 0) ? "N" : ((normDeg == 90) ? "E" : ((normDeg == 180) ? "S" : "W"));
                dc.setColor(_effAcc, CLEAR);
                dc.drawText(tx.toNumber(), (y - 8.0 * s).toNumber(), cf, cLbl, JUST);
            } else if (is30) {
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(tx.toNumber(), (y - 6.0 * s).toNumber(), df, normDeg.format("%03d"), JUST);
            }
        }
    }

    private function drawAnimatedTerrainBand(dc as Dc, cx as Number, midY as Number, s as Float,
                                             driftPhase as Float, breath as Float) as Void {
        var halfW = 166.0 * s;
        var xStart = cx - halfW;
        var segs = 28;
        var stepX = (2.0 * halfW) / segs.toFloat();
        var shift1 = driftPhase * TWO_PI;
        var shift2 = -driftPhase * TWO_PI * 0.5;

        // Subtle secondary contour wave + primary alpine ridge wave
        var prevX1 = 0;
        var prevY1 = 0;
        var prevX2 = 0;
        var prevY2 = 0;
        for (var i = 0; i <= segs; i++) {
            var u = i.toFloat() / segs.toFloat();
            // Smooth Hann window taper so waves feather elegantly into edges
            var env = Math.sin(u * 3.14159265).toFloat();
            var px = (xStart + i.toFloat() * stepX).toNumber();
            var w1 = (Math.sin(u * 9.5 + shift1).toFloat() * 6.5 + Math.cos(u * 17.0 - shift1 * 0.5).toFloat() * 3.5) * env * s;
            var w2 = (Math.sin(u * 7.0 + shift2).toFloat() * 5.0 + Math.sin(u * 13.5 + shift1).toFloat() * 2.5) * env * s;
            var py1 = (midY.toFloat() - w1 - (1.5 * breath * env * s)).toNumber();
            var py2 = (midY.toFloat() + 5.0 * s - w2).toNumber();

            if (i > 0) {
                dc.setPenWidth(1);
                dc.setColor(_secDim40, CLEAR);
                dc.drawLine(prevX2, prevY2, px, py2);
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_effAcc, CLEAR);
                dc.drawLine(prevX1, prevY1, px, py1);
            }
            prevX1 = px;
            prevY1 = py1;
            prevX2 = px;
            prevY2 = py2;
        }
    }

    // ==================== STYLE 3: COMPASS ROSE HYBRID ====================
    private function drawStyleCompass(dc as Dc, cx as Number, cy as Number, s as Float,
                                      ct as System.ClockTime, smoothSec as Float,
                                      breath as Float, topoPhase as Float) as Void {
        drawAlpineBackdrop(dc, cx, cy, s, topoPhase, true);
        drawCompassBezel(dc, cx, cy, s, breath, true);

        // Central etched 8-point expedition compass rose beneath open-worked hands
        drawCompassRose(dc, cx, cy, s, breath);

        // Date eyebrow below Slot 1
        if (_showDate) {
            drawDateEyebrow(dc, cx, (108 * s).toNumber(), s);
        }

        // 5 balanced expedition bays framing the rose
        drawAllBays(dc, s);

        // Framed digital time readout at 6 o'clock (y = 362*s)
        var apW = (118 * s).toNumber();
        var apH = (36 * s).toNumber();
        var apX = cx - apW / 2;
        var apY = (344 * s).toNumber();
        var apCh = (7 * s).toNumber();
        if (_pureBlack) {
            dc.setColor(BLACK, CLEAR);
            fillChamfer(dc, apX, apY, apW, apH, apCh);
            dc.setPenWidth(1);
            dc.setColor(_blackBayBorder, CLEAR);
            strokeChamfer(dc, apX, apY, apW, apH, apCh);
        } else {
            dc.setColor(_bayFillBot, CLEAR);
            fillChamfer(dc, apX, apY, apW, apH, apCh);
            dc.setPenWidth(1);
            dc.setColor(_bayBorderOuter, CLEAR);
            strokeChamfer(dc, apX, apY, apW, apH, apCh);
            dc.setColor(Cfg.dim(_baySpec, 0.72), CLEAR);
            dc.drawLine(apX + apCh, apY + 1, apX + apW - apCh, apY + 1);
        }
        dc.setColor(_effData, CLEAR);
        dc.drawText(cx, apY + apH / 2, pick(_insetTimeFont, Graphics.FONT_SMALL), _timeStr, JUST);

        if (_showSeconds) {
            dc.setColor(_effAcc, CLEAR);
            dc.drawText(cx, apY + apH + (14 * s).toNumber(), pick(_bayLblFont, Graphics.FONT_XTINY), _secStr, JUST);
        }

        // Open-worked skeletonized luminous expedition analog hands
        var secFrac = smoothSec / 60.0;
        var minFrac = (ct.min.toFloat() + secFrac) / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;

        drawExpeditionHourHand(dc, cx, cy, hrFrac * TWO_PI - HALF_PI, 102.0 * s, 20.0 * s, 6.8 * s, s, true);
        drawExpeditionMinuteHand(dc, cx, cy, minFrac * TWO_PI - HALF_PI, 156.0 * s, 24.0 * s, 4.8 * s, s, true);

        if (_showSeconds) {
            drawCompassSecondHand(dc, cx, cy, secFrac * TWO_PI - HALF_PI, 178.0 * s, 30.0 * s, s);
        }

        drawCenterPinion(dc, cx, cy, (8 * s).toNumber(), s);
    }

    private function drawCompassRose(dc as Dc, cx as Number, cy as Number, s as Float, breath as Float) as Void {
        var rCard = 78.0 * s;
        var rDiag = 54.0 * s;
        var rWaist = 16.0 * s;

        // Concentric azimuth reticle rings
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _accDim32 : _mutedDim24, CLEAR);
        dc.drawCircle(cx, cy, (84 * s).toNumber());
        dc.drawCircle(cx, cy, (56 * s).toNumber());

        // 4 Intercardinal diagonal star arms (NE, SE, SW, NW)
        var diagLight = _pureBlack ? _secDim68 : Cfg.lerp(_bezelRim, _effSec, 0.35);
        var diagDark = _pureBlack ? _secDim22 : Cfg.dim(_bgRing5, 0.90);
        for (var d = 0; d < 4; d++) {
            var a = (d.toFloat() * 0.25 + 0.125) * TWO_PI - HALF_PI;
            drawRoseArm(dc, cx, cy, a, rDiag, rWaist * 0.72, diagLight, diagDark);
        }

        // 4 Cardinal primary star arms (N, E, S, W) — North spire highlighted in Expedition Copper/Accent
        var cardLight = _pureBlack ? _effData : Cfg.lerp(_effData, _effSec, 0.25);
        var cardDark = _pureBlack ? _mutedDim44 : Cfg.dim(_bezelRim, 0.75);
        var nLight = Cfg.lerp(_effAcc, _accBright, 0.35 * breath);
        var nDark = _accDim55;
        for (var c = 0; c < 4; c++) {
            var a2 = (c.toFloat() * 0.25) * TWO_PI - HALF_PI;
            if (c == 0) {
                drawRoseArm(dc, cx, cy, a2, rCard, rWaist, nLight, nDark);
            } else {
                drawRoseArm(dc, cx, cy, a2, rCard, rWaist, cardLight, cardDark);
            }
        }
    }

    private function drawRoseArm(dc as Dc, cx as Number, cy as Number, ang as Float,
                                 len as Float, waist as Float, colLight as Number, colDark as Number) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var lAng = ang - 0.78539816;
        var rAng = ang + 0.78539816;

        var tipX = cx.toFloat() + ca * len;
        var tipY = cy.toFloat() + sa * len;
        var lx = cx.toFloat() + Math.cos(lAng).toFloat() * waist;
        var ly = cy.toFloat() + Math.sin(lAng).toFloat() * waist;
        var rx = cx.toFloat() + Math.cos(rAng).toFloat() * waist;
        var ry = cy.toFloat() + Math.sin(rAng).toFloat() * waist;

        var t0 = _triPts[0]; t0[0] = cx.toFloat(); t0[1] = cy.toFloat();
        var t1 = _triPts[1]; t1[0] = tipX; t1[1] = tipY;
        var t2 = _triPts[2]; t2[0] = lx; t2[1] = ly;
        dc.setColor(colLight, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);

        t2[0] = rx; t2[1] = ry;
        dc.setColor(colDark, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);
    }

    // ==================== STYLE 4: SUMMIT HORIZON ====================
    private function drawStyleSummit(dc as Dc, cx as Number, cy as Number, s as Float,
                                     ct as System.ClockTime, smoothSec as Float,
                                     breath as Float, secPulse as Float,
                                     topoPhase as Float, driftPhase as Float) as Void {
        drawAlpineBackdrop(dc, cx, cy, s, topoPhase, true);

        // Delicate outer rim
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _accDim55 : _bezelRim, CLEAR);
        dc.drawCircle(cx, cy, (222 * s).toNumber());

        // Sweeping Golden-Hour Solar Daylight Arc tracking time-of-day across upper horizon dome
        drawSolarDaylightArc(dc, cx, s, ct, breath);

        // Date tucked cleanly beneath solar zenith
        if (_showDate) {
            drawDateEyebrow(dc, cx, (72 * s).toNumber(), s);
        }

        // Bold readable summit digital clock (y = 178*s)
        var ty = (178 * s).toNumber();
        var sf = pick(_summitTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
        var timeWs = timeTextWidths(dc, sf, 2);
        var hhW = timeWs[0];
        var mmW = timeWs[1];
        var colonGap = (18 * s).toNumber();
        var totalW = hhW + colonGap + mmW;
        var startX = cx - totalW / 2;

        dc.setColor(_effData, CLEAR);
        dc.drawText(startX + hhW / 2, ty, sf, _hhStr, JUST);

        var colX = startX + hhW + colonGap / 2;
        var pipCol = Cfg.lerp(_effSec, _accBright, 0.35 + 0.65 * breath);
        drawDiamond(dc, colX, ty - (14 * s).toNumber(), 3.8 * s, pipCol);
        drawDiamond(dc, colX, ty + (13 * s).toNumber(), 3.8 * s, pipCol);

        dc.setColor(_effAcc, CLEAR);
        dc.drawText(startX + hhW + colonGap + mmW / 2, ty, sf, _mmStr, JUST);

        if (_showSeconds) {
            drawSecondsBadge(dc, startX + totalW + (29 * s).toNumber(), ty + (9 * s).toNumber(), s, smoothSec, secPulse);
        }

        // Layered parallax alpine mountain ridge silhouette spanning middle horizon (y = 218..274)
        drawParallaxAlpineRange(dc, cx, s, driftPhase, breath);

        // 5 clean expedition data modules
        drawAllBays(dc, s);
    }

    private function drawSolarDaylightArc(dc as Dc, cx as Number, s as Float,
                                          ct as System.ClockTime, breath as Float) as Void {
        var acy = (196 * s).toNumber();
        var rArc = (168 * s).toNumber();
        // Arc spans 144 deg (left dawn horizon) clockwise to 36 deg (right dusk horizon), zenith at 90 deg
        var startDeg = 144;
        var endDeg = 36;

        // Subtle track + golden-hour dawn/dusk horizon ticks
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_mutedDim24, CLEAR);
        dc.drawArc(cx, acy, rArc, Graphics.ARC_CLOCKWISE, startDeg, endDeg);

        // Dawn & Dusk horizon tick markers
        var rInTick = rArc - (6 * s);
        var rOutTick = rArc + (5 * s);
        var dawnRad = (144.0 * 0.01745329);
        var duskRad = (36.0 * 0.01745329);
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_secDim68, CLEAR);
        dc.drawLine((cx + Math.cos(dawnRad).toFloat() * rInTick).toNumber(), (acy - Math.sin(dawnRad).toFloat() * rInTick).toNumber(),
                    (cx + Math.cos(dawnRad).toFloat() * rOutTick).toNumber(), (acy - Math.sin(dawnRad).toFloat() * rOutTick).toNumber());
        dc.drawLine((cx + Math.cos(duskRad).toFloat() * rInTick).toNumber(), (acy - Math.sin(duskRad).toFloat() * rInTick).toNumber(),
                    (cx + Math.cos(duskRad).toFloat() * rOutTick).toNumber(), (acy - Math.sin(duskRad).toFloat() * rOutTick).toNumber());
        // Solar noon zenith tick at 90 deg
        dc.drawLine(cx, acy - rArc - (5 * s).toNumber(), cx, acy - rArc + (4 * s).toNumber());

        // Compute smooth solar progress across 06:00..18:00 daylight window (clamped cleanly for night hours)
        var mins = ct.hour.toFloat() * 60.0 + ct.min.toFloat();
        var isDay = (mins >= 360.0 && mins <= 1080.0);
        var frac = 0.5;
        if (isDay) {
            frac = (mins - 360.0) / 720.0;
        } else {
            // Night arc tracks lunar progress smoothly from dusk to dawn
            var nMins = (mins > 1080.0) ? (mins - 1080.0) : (mins + 360.0);
            frac = Cfg.clamp01(nMins / 720.0);
        }

        var curDeg = 144.0 - frac * 108.0;
        var curDegInt = curDeg.toNumber();
        if (curDegInt < startDeg) {
            dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
            dc.setColor(isDay ? _effSec : _mutedDim68, CLEAR);
            dc.drawArc(cx, acy, rArc, Graphics.ARC_CLOCKWISE, startDeg, curDegInt);
            var leadDeg = curDegInt + 18;
            if (leadDeg > startDeg) { leadDeg = startDeg; }
            dc.setColor(isDay ? _effAcc : _effSec, CLEAR);
            dc.drawArc(cx, acy, rArc, Graphics.ARC_CLOCKWISE, leadDeg, curDegInt);
        }

        // Glowing sun (or silver moon at night) marker orb on the horizon arc
        var curRad = curDeg * 0.01745329;
        var sx = (cx.toFloat() + Math.cos(curRad).toFloat() * rArc.toFloat()).toNumber();
        var sy = (acy.toFloat() - Math.sin(curRad).toFloat() * rArc.toFloat()).toNumber();

        if (!_pureBlack) {
            dc.setColor(_accDim32, CLEAR);
            dc.fillCircle(sx, sy, ((9.0 + 2.0 * breath) * s).toNumber());
        }
        dc.setColor(isDay ? _effAcc : _effSec, CLEAR);
        dc.fillCircle(sx, sy, (5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle(sx, sy, (2.5 * s).toNumber() < 2 ? 2 : (2.5 * s).toNumber());
    }

    private function drawParallaxAlpineRange(dc as Dc, cx as Number, s as Float,
                                             driftPhase as Float, breath as Float) as Void {
        var baseY = 274.0 * s;
        var xL = cx - 186.0 * s;
        var span = 372.0 * s;
        var drift = Math.sin(driftPhase * TWO_PI).toFloat() * 5.0 * s;

        // 3 distinct alpine ridge elevation profiles (10 summit samples each)
        var farH  = [4.0, 18.0, 34.0, 22.0, 44.0, 29.0, 38.0, 48.0, 24.0, 6.0];
        var midH  = [2.0, 14.0, 24.0, 38.0, 20.0, 32.0, 42.0, 26.0, 19.0, 3.0];
        var nearH = [0.0, 10.0, 19.0, 12.0, 24.0, 16.0, 22.0, 15.0, 11.0, 0.0];

        if (!_pureBlack) {
            fillRidgeLayer(dc, xL, span, baseY, farH, drift * 0.35, s, _ridgeFar);
            fillRidgeLayer(dc, xL, span, baseY, midH, drift * 0.70, s, _ridgeMid);
            // Sunlit alpenglow crest highlight along mid-ground granite peaks
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.setColor(Cfg.lerp(_effSec, _effAcc, 0.45 + 0.35 * breath), CLEAR);
            for (var m = 0; m < 9; m++) {
                var a = _ridgePts[m];
                var b = _ridgePts[m + 1];
                dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                            (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
            }
            fillRidgeLayer(dc, xL, span, baseY, nearH, drift, s, _ridgeNear);
        }

        // Crisp foreground contour crest hairline (rendered in both rich & pure-black override)
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _effAcc : _accDim55, CLEAR);
        var prevX = 0;
        var prevY = 0;
        for (var i = 0; i < 10; i++) {
            var u = i.toFloat() / 9.0;
            var px = (xL + span * u + ((i > 0 && i < 9) ? drift : 0.0)).toNumber();
            var py = (baseY - (nearH[i] as Float) * s).toNumber();
            if (i > 0) {
                dc.drawLine(prevX, prevY, px, py);
            }
            prevX = px;
            prevY = py;
        }
        // Baseline horizon rule separating mountain vista from instrument bays
        dc.setColor(_mutedDim24, CLEAR);
        dc.drawLine((cx - 178.0 * s).toNumber(), baseY.toNumber(), (cx + 178.0 * s).toNumber(), baseY.toNumber());
    }

    private function fillRidgeLayer(dc as Dc, xL as Float, span as Float, baseY as Float,
                                    heights as Array<Float>, shiftX as Float, s as Float, col as Number) as Void {
        for (var i = 0; i < 10; i++) {
            var u = i.toFloat() / 9.0;
            var px = xL + span * u + ((i > 0 && i < 9) ? shiftX : 0.0);
            var py = baseY - heights[i] * s;
            var rp = _ridgePts[i];
            rp[0] = px;
            rp[1] = py;
        }
        var p10 = _ridgePts[10]; p10[0] = xL + span; p10[1] = baseY;
        var p11 = _ridgePts[11]; p11[0] = xL;        p11[1] = baseY;
        dc.setColor(col, CLEAR);
        dc.fillPolygon(_ridgePts as Array<Point2D>);
    }

    // ==================== SHARED RENDERING PRIMITIVES ====================
    private function drawDateEyebrow(dc as Dc, cx as Number, y as Number, s as Float) as Void {
        var df = pick(_dateFont, Graphics.FONT_XTINY);
        dc.setColor(_pureBlack ? _effData : _lblCol, CLEAR);
        dc.drawText(cx, y, df, _dateText, JUST);
        var tw = dateTextWidth(dc, df);
        var gap = (9 * s).toNumber();
        var dash = (13 * s).toNumber();
        dc.setPenWidth(1);
        dc.setColor(_accDim55, CLEAR);
        dc.drawLine(cx - tw / 2 - gap - dash, y, cx - tw / 2 - gap, y);
        dc.drawLine(cx + tw / 2 + gap, y, cx + tw / 2 + gap + dash, y);
    }

    private function drawSecondsBadge(dc as Dc, sxIn as Number, sy as Number, s as Float,
                                      smoothSec as Float, secPulse as Float) as Void {
        var sx = sxIn;
        var maxSx = (394 * s).toNumber();
        if (sx > maxSx) { sx = maxSx; }
        var bw = (44 * s).toNumber();
        var bh = (35 * s).toNumber();
        var bx = sx - bw / 2;
        var by = sy - bh / 2;
        var ch = (6 * s).toNumber();

        if (_pureBlack) {
            dc.setColor(BLACK, CLEAR);
            fillChamfer(dc, bx, by, bw, bh, ch);
            dc.setPenWidth(1);
            dc.setColor(_blackBayBorder, CLEAR);
            strokeChamfer(dc, bx, by, bw, bh, ch);
        } else {
            dc.setColor(_bayFillBot, CLEAR);
            fillChamfer(dc, bx, by, bw, bh, ch);
            dc.setPenWidth(1);
            dc.setColor(_bayBorderOuter, CLEAR);
            strokeChamfer(dc, bx, by, bw, bh, ch);
        }
        dc.setColor(Cfg.lerp(_effAcc, _accBright, 0.35 * secPulse), CLEAR);
        dc.drawText(sx, by + (bh * 43) / 100, pick(_secFont, Graphics.FONT_XTINY), _secStr, JUST);

        var sBarW = bw - (12 * s).toNumber();
        var sBarX = bx + (6 * s).toNumber();
        var sBarY = by + bh - (5 * s).toNumber();
        dc.setColor(_accDim32, CLEAR);
        dc.fillRectangle(sBarX, sBarY, sBarW, 2);
        var sFill = (sBarW.toFloat() * Cfg.clamp01(smoothSec / 60.0)).toNumber();
        if (sFill > 1) {
            dc.setColor(_effSec, CLEAR);
            dc.fillRectangle(sBarX, sBarY, sFill, 2);
        }
    }

    private function drawAllBays(dc as Dc, s as Float) as Void {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            if (_editingComplication && _selectedSlotId == (i + 1)) {
                continue;
            }
            drawBay(dc, i, s);
        }
    }

    private function fillChamfer(dc as Dc, x as Number, y as Number, w as Number, h as Number, ch as Number) as Void {
        var c = ch;
        if (c > w / 3) { c = w / 3; }
        if (c > h / 3) { c = h / 3; }
        var p0 = _chamferPts[0]; p0[0] = (x + c).toFloat();     p0[1] = y.toFloat();
        var p1 = _chamferPts[1]; p1[0] = (x + w - c).toFloat(); p1[1] = y.toFloat();
        var p2 = _chamferPts[2]; p2[0] = (x + w).toFloat();     p2[1] = (y + c).toFloat();
        var p3 = _chamferPts[3]; p3[0] = (x + w).toFloat();     p3[1] = (y + h - c).toFloat();
        var p4 = _chamferPts[4]; p4[0] = (x + w - c).toFloat(); p4[1] = (y + h).toFloat();
        var p5 = _chamferPts[5]; p5[0] = (x + c).toFloat();     p5[1] = (y + h).toFloat();
        var p6 = _chamferPts[6]; p6[0] = x.toFloat();           p6[1] = (y + h - c).toFloat();
        var p7 = _chamferPts[7]; p7[0] = x.toFloat();           p7[1] = (y + c).toFloat();
        dc.fillPolygon(_chamferPts as Array<Point2D>);
    }

    private function strokeChamfer(dc as Dc, x as Number, y as Number, w as Number, h as Number, ch as Number) as Void {
        var c = ch;
        if (c > w / 3) { c = w / 3; }
        if (c > h / 3) { c = h / 3; }
        dc.drawLine(x + c, y, x + w - c, y);
        dc.drawLine(x + w - c, y, x + w, y + c);
        dc.drawLine(x + w, y + c, x + w, y + h - c);
        dc.drawLine(x + w, y + h - c, x + w - c, y + h);
        dc.drawLine(x + w - c, y + h, x + c, y + h);
        dc.drawLine(x + c, y + h, x, y + h - c);
        dc.drawLine(x, y + h - c, x, y + c);
        dc.drawLine(x, y + c, x + c, y);
    }

    private function drawBay(dc as Dc, idx as Number, s as Float) as Void {
        var r = _slotRects[idx];
        var x = r[0];
        var y = r[1];
        var w = r[2];
        var h = r[3];
        var ch = r[4];
        var variant = r[5];

        var val = _slotVals[idx];
        var lbl = _slotLbls[idx];
        var icon = _slotIcons[idx];
        var hasBar = (_slotFracs[idx] >= 0.0);
        var dispFrac = _dispFracs[idx];
        var isLow = _slotLowBatt[idx];
        var barCol = isLow ? Cfg.LOW_BATT_RED : _effAcc;
        var barTailCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.70) : _effSec;
        var trackCol = isLow ? _lowDim25 : _accDim32;
        var valCol = isLow ? Cfg.LOW_BATT_RED : _effData;
        var iconCol = isLow ? Cfg.LOW_BATT_RED : ((idx % 2 == 0) ? _effAcc : _effSec);

        if (_bayFrames) {
            if (_pureBlack) {
                // Full AMOLED Black Field: exact #000000 bay interior + crisp chamfered titanium hairline
                dc.setColor(BLACK, CLEAR);
                fillChamfer(dc, x, y, w, h, ch);
                dc.setPenWidth(1);
                var bCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.75) : _blackBayBorder;
                dc.setColor(bCol, CLEAR);
                strokeChamfer(dc, x, y, w, h, ch);

                // Razor-sharp top-edge specular titanium glint directly on top chamfer edge
                if (w > ch * 2 + 8) {
                    dc.setColor(isLow ? Cfg.LOW_BATT_RED : _blackBaySpec, CLEAR);
                    dc.drawLine(x + ch + 1, y, x + w - ch - 1, y);
                }
            } else {
                // Rich Expedition Titanium: recessed shadow + two-tone chamfered housing + metallic bevel
                dc.setColor(0x040709, CLEAR);
                fillChamfer(dc, x - 1, y - 1, w + 2, h + 2, ch + 1);

                dc.setColor(_bayFillBot, CLEAR);
                fillChamfer(dc, x, y, w, h, ch);

                // Subtle upper brushed titanium bevel inset cleanly inside chamfer
                var topH = (h * 40) / 100;
                if (topH > 6 && w > ch * 2 + 6) {
                    dc.setColor(_bayFillTop, CLEAR);
                    fillChamfer(dc, x + 2, y + 2, w - 4, topH, (ch > 2) ? (ch - 2) : ch);
                }

                // Inner shadow bevel + outer metallic-copper chamfer border
                dc.setPenWidth(1);
                dc.setColor(_bayBorderInner, CLEAR);
                strokeChamfer(dc, x + 1, y + 1, w - 2, h - 2, (ch > 1) ? (ch - 1) : ch);

                var outerCol = isLow ? Cfg.dim(Cfg.LOW_BATT_RED, 0.75) : _bayBorderOuter;
                dc.setColor(outerCol, CLEAR);
                strokeChamfer(dc, x, y, w, h, ch);

                // Top specular titanium edge highlight
                if (w > ch * 2 + 8) {
                    dc.setColor(isLow ? Cfg.LOW_BATT_RED : Cfg.dim(_baySpec, 0.72), CLEAR);
                    dc.drawLine(x + ch + 1, y + 1, x + w - ch - 1, y + 1);
                }
            }
        }

        var tileFonts = chooseTileFonts(val, w, variant);
        var vf = tileFonts[0];
        var lf = tileFonts[1];
        var mcx = x + w / 2;

        if (variant == 1) {
            // Horizontal crown bay: [icon] [LABEL] ... [VALUE] + bottom bar
            var midY = hasBar ? (y + (h * 43) / 100) : (y + h / 2);
            var compactVf1 = pick(_bayValCompactFont, Graphics.FONT_XTINY);
            var valCx1 = x + (w * 73) / 100;
            var rightPad1 = (8 * s).toNumber();
            var vw1 = textWidthCached(dc, idx, 0, val, vf);
            if (vf != compactVf1 && (vw1 > (60 * s).toNumber() || valCx1 + vw1 / 2 > x + w - rightPad1)) {
                vf = compactVf1;
                vw1 = textWidthCached(dc, idx, 2, val, vf);
            }
            if (valCx1 + vw1 / 2 > x + w - rightPad1) {
                valCx1 = x + w - rightPad1 - vw1 / 2;
            }
            var icX1 = x + (w * 15) / 100;
            if (icon != Cfg.ICON_NONE) {
                drawMicroIcon(dc, icon, icX1, midY, s * 1.22, iconCol);
            }
            var iconW1 = (icon != Cfg.ICON_NONE) ? (8 * s).toNumber() : 0;
            var lblMinX1 = (icon != Cfg.ICON_NONE) ? (icX1 + iconW1 + (4 * s).toNumber()) : (x + (8 * s).toNumber());
            var lblPct1 = (icon != Cfg.ICON_NONE) ? 36 : 29;
            var lblCx1 = x + (w * lblPct1) / 100;
            var gap1 = (6 * s).toNumber();
            var lw1 = textWidthCached(dc, idx, 1, lbl, lf);
            var valLeft1 = valCx1 - vw1 / 2;
            if (lw1 <= valLeft1 - gap1 - lblMinX1) {
                if (lblCx1 - lw1 / 2 < lblMinX1) { lblCx1 = lblMinX1 + lw1 / 2; }
                if (lblCx1 + lw1 / 2 > valLeft1 - gap1) { lblCx1 = valLeft1 - gap1 - lw1 / 2; }
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(lblCx1, midY, lf, lbl, JUST);
            }
            dc.setColor(valCol, CLEAR);
            dc.drawText(valCx1, midY, vf, val, JUST);
        } else if (variant == 2) {
            // Rugged mid-flank pod: [icon] top, bold [VALUE] center, [LABEL] bottom
            var icY = y + (h * 19) / 100;
            var valY = hasBar ? (y + (h * 49) / 100) : (y + (h * 52) / 100);
            var lblY = hasBar ? (y + (h * 78) / 100) : (y + (h * 81) / 100);
            if (icon != Cfg.ICON_NONE) {
                drawMicroIcon(dc, icon, mcx, icY, s * 1.24, iconCol);
            }
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, vf, val, JUST);
            dc.setColor(_lblCol, CLEAR);
            dc.drawText(mcx, lblY, lf, lbl, JUST);
        } else {
            // Standard chamfered expedition card (0) or Compass Rose navigator bay (3)
            var isCompactH = (h <= (54 * s).toNumber());
            var valY = hasBar ? (y + (h * (isCompactH ? 32 : 33)) / 100) : (y + (h * 38) / 100);
            var lblY = hasBar ? (y + (h * (isCompactH ? 71 : 70)) / 100) : (y + (h * 74) / 100);
            dc.setColor(valCol, CLEAR);
            dc.drawText(mcx, valY, vf, val, JUST);

            var lw = textWidthCached(dc, idx, 1, lbl, lf);
            var showInlineIcon = (icon != Cfg.ICON_NONE && w >= (88 * s).toNumber());
            if (showInlineIcon) {
                var icW = 11.0 * s;
                var icGap = 4.5 * s;
                var icX = (mcx.toFloat() - (icGap + lw.toFloat()) * 0.5).toNumber();
                var tx = (mcx.toFloat() + (icW + icGap) * 0.5).toNumber();
                drawMicroIcon(dc, icon, icX, lblY, s * 1.12, iconCol);
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(tx, lblY, lf, lbl, JUST);
            } else {
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(mcx, lblY, lf, lbl, JUST);
            }
        }

        // Crisp expedition progress bar along bottom edge
        if (hasBar && _bayFrames) {
            var pad = (variant == 1) ? (w * 14) / 100 : (w * 15) / 100;
            var barW = w - pad * 2;
            var barH = (3 * s).toNumber();
            if (barH < 2) { barH = 2; }
            var compactBar = (h <= (54 * s).toNumber());
            var barY = y + h - ((compactBar ? 5 : 6) * s).toNumber();
            if (barW > 8) {
                dc.setColor(trackCol, CLEAR);
                dc.fillRectangle(x + pad, barY, barW, barH);
                var fillW = (barW.toFloat() * Cfg.clamp01(dispFrac)).toNumber();
                if (fillW > 2) {
                    dc.setColor(barTailCol, CLEAR);
                    dc.fillRectangle(x + pad, barY, fillW, barH);
                    var headW = (fillW > 6) ? (fillW * 55) / 100 : fillW;
                    dc.setColor(barCol, CLEAR);
                    dc.fillRectangle(x + pad + (fillW - headW), barY, headW, barH);
                    if (fillW >= 4) {
                        dc.setColor(WHITE, CLEAR);
                        dc.fillRectangle(x + pad + fillW - 2, barY, 2, barH);
                    }
                }
            }
        }
    }

    // Crisp vector expedition micro-icons (zero bitmaps, zero heap allocations)
    private function drawMicroIcon(dc as Dc, kind as Number, cx as Number, cy as Number, s as Float, col as Number) as Void {
        var r = 4.0 * s;
        dc.setColor(col, CLEAR);
        dc.setPenWidth(1);

        if (kind == Cfg.ICON_BATT) {
            var bw = (9 * s).toNumber();
            var bh = (5 * s).toNumber();
            if (bw < 6) { bw = 6; }
            if (bh < 4) { bh = 4; }
            dc.drawRectangle(cx - bw / 2, cy - bh / 2, bw, bh);
            dc.fillRectangle(cx + bw / 2, cy - 1, 2, 3);
            dc.fillRectangle(cx - bw / 2 + 2, cy - bh / 2 + 1, (bw * 55) / 100, bh - 2);
        } else if (kind == Cfg.ICON_ALT) {
            // Alpine mountain twin-peak badge
            var t0 = _triPts[0]; t0[0] = (cx - 5.0 * s); t0[1] = (cy + 3.5 * s);
            var t1 = _triPts[1]; t1[0] = (cx - 0.5 * s); t1[1] = (cy - 4.0 * s);
            var t2 = _triPts[2]; t2[0] = (cx + 4.5 * s); t2[1] = (cy + 3.5 * s);
            dc.fillPolygon(_triPts as Array<Point2D>);
            dc.setColor(WHITE, CLEAR);
            dc.drawLine((cx - 1.5 * s).toNumber(), (cy - 1.5 * s).toNumber(),
                        (cx - 0.5 * s).toNumber(), (cy - 3.5 * s).toNumber());
            dc.drawLine((cx - 0.5 * s).toNumber(), (cy - 3.5 * s).toNumber(),
                        (cx + 1.0 * s).toNumber(), (cy - 1.5 * s).toNumber());
        } else if (kind == Cfg.ICON_TEMP) {
            var br = (2.2 * s + 0.5).toNumber();
            if (br < 2) { br = 2; }
            dc.fillCircle(cx, cy + (2 * s).toNumber(), br);
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.drawLine(cx, cy - (4 * s).toNumber(), cx, cy + (2 * s).toNumber());
        } else if (kind == Cfg.ICON_STEPS) {
            var dr = (2 * s).toNumber();
            if (dr < 1) { dr = 1; }
            dc.fillCircle(cx - (2 * s).toNumber(), cy - (1 * s).toNumber(), dr);
            dc.fillCircle(cx + (2 * s).toNumber(), cy + (2 * s).toNumber(), dr);
            dc.drawLine(cx - (3 * s).toNumber(), cy - (4 * s).toNumber(), cx - (1 * s).toNumber(), cy - (4 * s).toNumber());
            dc.drawLine(cx + (1 * s).toNumber(), cy - (1 * s).toNumber(), cx + (3 * s).toNumber(), cy - (1 * s).toNumber());
        } else if (kind == Cfg.ICON_HR) {
            var hr = (2.2 * s + 0.5).toNumber();
            if (hr < 2) { hr = 2; }
            dc.fillCircle(cx - hr + 1, cy - 1, hr);
            dc.fillCircle(cx + hr - 1, cy - 1, hr);
            var h0 = _triPts[0]; h0[0] = (cx - 2 * hr + 1).toFloat(); h0[1] = cy.toFloat();
            var h1 = _triPts[1]; h1[0] = (cx + 2 * hr - 1).toFloat(); h1[1] = cy.toFloat();
            var h2 = _triPts[2]; h2[0] = cx.toFloat(); h2[1] = (cy + 4.5 * s);
            dc.fillPolygon(_triPts as Array<Point2D>);
        } else if (kind == Cfg.ICON_BODY) {
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.drawLine(cx + (1 * s).toNumber(), cy - (4 * s).toNumber(), cx - (2 * s).toNumber(), cy);
            dc.drawLine(cx - (2 * s).toNumber(), cy, cx + (2 * s).toNumber(), cy);
            dc.drawLine(cx + (2 * s).toNumber(), cy, cx - (1 * s).toNumber(), cy + (4 * s).toNumber());
        } else if (kind == Cfg.ICON_CAL) {
            drawDiamond(dc, cx, cy, r, col);
            dc.setColor(WHITE, CLEAR);
            dc.fillCircle(cx, cy + 1, 1);
        } else if (kind == Cfg.ICON_WEATHER) {
            var sr = (2 * s).toNumber();
            if (sr < 2) { sr = 2; }
            dc.fillCircle(cx, cy, sr);
            var d = (4.5 * s).toNumber();
            dc.drawLine(cx - d, cy, cx - sr - 1, cy);
            dc.drawLine(cx + sr + 1, cy, cx + d, cy);
            dc.drawLine(cx, cy - d, cx, cy - sr - 1);
            dc.drawLine(cx, cy + sr + 1, cx, cy + d);
        } else if (kind == Cfg.ICON_TIME) {
            dc.drawLine(cx - (4 * s).toNumber(), cy + (2 * s).toNumber(), cx + (4 * s).toNumber(), cy + (2 * s).toNumber());
            dc.drawArc(cx, cy + (2 * s).toNumber(), (3 * s).toNumber(), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        } else if (kind == Cfg.ICON_BARO) {
            dc.drawArc(cx, cy + (1 * s).toNumber(), (4 * s).toNumber(), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
            dc.drawLine(cx, cy + (1 * s).toNumber(), cx + (2 * s).toNumber(), cy - (2 * s).toNumber());
        } else if (kind == Cfg.ICON_MSG) {
            dc.drawRectangle(cx - (4 * s).toNumber(), cy - (3 * s).toNumber(), (8 * s).toNumber(), (6 * s).toNumber());
            dc.fillCircle(cx, cy, 1);
        } else if (kind == Cfg.ICON_TREND) {
            dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
            dc.drawLine(cx - (3 * s).toNumber(), cy + (3 * s).toNumber(), cx - (3 * s).toNumber(), cy + (1 * s).toNumber());
            dc.drawLine(cx, cy + (3 * s).toNumber(), cx, cy - (1 * s).toNumber());
            dc.drawLine(cx + (3 * s).toNumber(), cy + (3 * s).toNumber(), cx + (3 * s).toNumber(), cy - (3 * s).toNumber());
        }
    }

    private function drawDiamond(dc as Dc, cx as Number, cy as Number, r as Float, col as Number) as Void {
        var d0 = _diamondPts[0]; d0[0] = cx.toFloat();     d0[1] = cy.toFloat() - r;
        var d1 = _diamondPts[1]; d1[0] = cx.toFloat() + r; d1[1] = cy.toFloat();
        var d2 = _diamondPts[2]; d2[0] = cx.toFloat();     d2[1] = cy.toFloat() + r;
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

    // Broad-arrow expedition hour hand with dark backing halo + luminous parchment spine
    private function drawExpeditionHourHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                            len as Float, tail as Float, hw as Float,
                                            s as Float, skeleton as Boolean) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;
        var arrowBase = len * 0.68;

        // Crisp dark backing halo for instantaneous contrast over bays & compass rose
        drawRadialBaton(dc, cx, cy, ang, -tail - 2.0 * s, arrowBase + 2.0 * s, hw * 0.72 + 2.0 * s, BLACK);
        var h0 = _triPts[0]; h0[0] = cx + ca * (len + 3.0 * s);                          h0[1] = cy + sa * (len + 3.0 * s);
        var h1 = _triPts[1]; h1[0] = cx + ca * (arrowBase - 2.0 * s) + px * (hw * 1.48); h1[1] = cy + sa * (arrowBase - 2.0 * s) + py * (hw * 1.48);
        var h2 = _triPts[2]; h2[0] = cx + ca * (arrowBase - 2.0 * s) - px * (hw * 1.48); h2[1] = cy + sa * (arrowBase - 2.0 * s) - py * (hw * 1.48);
        dc.setColor(BLACK, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);

        // Main broad-arrow shaft
        drawRadialBaton(dc, cx, cy, ang, -tail, arrowBase, hw * 0.56, _effData);
        if (skeleton) {
            drawRadialBaton(dc, cx, cy, ang, 14.0 * s, arrowBase - 4.0 * s, hw * 0.25, BLACK);
        }

        // Broad-arrow head (two-tone expedition facet)
        var a0 = _triPts[0]; a0[0] = cx + ca * len;                               a0[1] = cy + sa * len;
        var a1 = _triPts[1]; a1[0] = cx + ca * arrowBase + px * (hw * 1.24);      a1[1] = cy + sa * arrowBase + py * (hw * 1.24);
        var a2 = _triPts[2]; a2[0] = cx + ca * arrowBase;                         a2[1] = cy + sa * arrowBase;
        dc.setColor(_effData, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);

        a1[0] = cx + ca * arrowBase - px * (hw * 1.24);
        a1[1] = cy + sa * arrowBase - py * (hw * 1.24);
        dc.setColor(Cfg.dim(_effData, 0.62), CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);

        // Luminous spine inlay inside hour hand
        if (!skeleton) {
            dc.setPenWidth((2.5 * s).toNumber() < 2 ? 2 : (2.5 * s).toNumber());
            dc.setColor(_effSec, CLEAR);
            dc.drawLine((cx + ca * 16.0 * s).toNumber(), (cy + sa * 16.0 * s).toNumber(),
                        (cx + ca * (len * 0.78)).toNumber(), (cy + sa * (len * 0.78)).toNumber());
        }
    }

    // Syringe expedition minute hand with dark backing halo + sharp needle tip
    private function drawExpeditionMinuteHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                              len as Float, tail as Float, hw as Float,
                                              s as Float, skeleton as Boolean) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;
        var shoulder = len * 0.78;

        // Backing halo silhouette
        drawFacetedHand(dc, cx, cy, ang, len + 2.0 * s, tail + 2.0 * s, hw + 2.2 * s, BLACK, BLACK);

        // Twin-faceted syringe blade
        var a0 = _facetA[0]; a0[0] = cx - ca * tail;                                  a0[1] = cy - sa * tail;
        var a1 = _facetA[1]; a1[0] = cx + ca * (len * 0.14) + px * hw;                a1[1] = cy + sa * (len * 0.14) + py * hw;
        var a2 = _facetA[2]; a2[0] = cx + ca * shoulder + px * (hw * 0.62);           a2[1] = cy + sa * shoulder + py * (hw * 0.62);
        var a3 = _facetA[3]; a3[0] = cx + ca * len;                                   a3[1] = cy + sa * len;
        dc.setColor(WHITE, CLEAR);
        dc.fillPolygon(_facetA as Array<Point2D>);

        var b0 = _facetB[0]; b0[0] = cx - ca * tail;                                  b0[1] = cy - sa * tail;
        var b1 = _facetB[1]; b1[0] = cx + ca * len;                                   b1[1] = cy + sa * len;
        var b2 = _facetB[2]; b2[0] = cx + ca * shoulder - px * (hw * 0.62);           b2[1] = cy + sa * shoulder - py * (hw * 0.62);
        var b3 = _facetB[3]; b3[0] = cx + ca * (len * 0.14) - px * hw;                b3[1] = cy + sa * (len * 0.14) - py * hw;
        dc.setColor(Cfg.lerp(_effData, _effSec, 0.28), CLEAR);
        dc.fillPolygon(_facetB as Array<Point2D>);

        if (skeleton) {
            drawRadialBaton(dc, cx, cy, ang, 18.0 * s, len * 0.56, hw * 0.34, BLACK);
        }

        // Luminous syringe tip & spine accent
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        var startL = skeleton ? (len * 0.58) : (len * 0.18);
        dc.drawLine((cx + ca * startL).toNumber(), (cy + sa * startL).toNumber(),
                    (cx + ca * (len * 0.88)).toNumber(), (cy + sa * (len * 0.88)).toNumber());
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

    // Expedition sweep seconds needle with glowing compass-arrow pointer tip & hollow counterweight
    private function drawCompassSecondHand(dc as Dc, cx as Number, cy as Number, ang as Float,
                                           len as Float, tail as Float, s as Float) as Void {
        var ca = Math.cos(ang).toFloat();
        var sa = Math.sin(ang).toFloat();
        var px = -sa;
        var py = ca;
        var tx = (cx + ca * len).toNumber();
        var ty = (cy + sa * len).toNumber();
        var bx = (cx - ca * tail).toNumber();
        var by = (cy - sa * tail).toNumber();
        var ringX = (cx - ca * (tail * 0.72)).toNumber();
        var ringY = (cy - sa * (tail * 0.72)).toNumber();

        // Dark backing under needle shaft for readability
        dc.setPenWidth((4 * s).toNumber() < 3 ? 3 : (4 * s).toNumber());
        dc.setColor(BLACK, CLEAR);
        dc.drawLine(bx, by, tx, ty);

        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        dc.setColor(_effAcc, CLEAR);
        dc.drawLine(bx, by, tx, ty);

        // Luminous compass-arrow triangle pointer near tip
        var tipBase = len - 14.0 * s;
        var t0 = _triPts[0]; t0[0] = cx + ca * (len + 2.0 * s);                      t0[1] = cy + sa * (len + 2.0 * s);
        var t1 = _triPts[1]; t1[0] = cx + ca * tipBase + px * (4.6 * s);             t1[1] = cy + sa * tipBase + py * (4.6 * s);
        var t2 = _triPts[2]; t2[0] = cx + ca * tipBase - px * (4.6 * s);             t2[1] = cy + sa * tipBase - py * (4.6 * s);
        dc.setColor(_effAcc, CLEAR);
        dc.fillPolygon(_triPts as Array<Point2D>);
        dc.setColor(WHITE, CLEAR);
        dc.fillCircle((cx + ca * (len - 5.0 * s)).toNumber(), (cy + sa * (len - 5.0 * s)).toNumber(), (1.8 * s).toNumber() < 1 ? 1 : (1.8 * s).toNumber());

        // Hollow expedition counterweight ring
        var cwR = (4.0 * s).toNumber();
        if (cwR < 3) { cwR = 3; }
        dc.setColor(_effAcc, CLEAR);
        dc.fillCircle(ringX, ringY, cwR);
        dc.setColor(BLACK, CLEAR);
        dc.fillCircle(ringX, ringY, (cwR > 2) ? (cwR - 2) : 1);
    }

    private function drawCenterPinion(dc as Dc, cx as Number, cy as Number, capR as Number, s as Float) as Void {
        if (capR < 5) { capR = 5; }
        dc.setColor(_pureBlack ? _effSec : _bezelRim, CLEAR);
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
            var rDial = 142.0 * s;
            // Subtle dimmed 12-hour & cardinal N/E/S/W compass ticks
            for (var i = 0; i < 12; i++) {
                var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
                var ca = Math.cos(a).toFloat();
                var sa = Math.sin(a).toFloat();
                var isCard = (i % 3 == 0);
                if (i == 0) {
                    var t0 = _triPts[0]; t0[0] = ax.toFloat();       t0[1] = ay - rDial - 3.0 * s;
                    var t1 = _triPts[1]; t1[0] = ax - 6.0 * s;       t1[1] = ay - rDial + 9.0 * s;
                    var t2 = _triPts[2]; t2[0] = ax + 6.0 * s;       t2[1] = ay - rDial + 9.0 * s;
                    dc.setColor(_accDim55, CLEAR);
                    dc.fillPolygon(_triPts as Array<Point2D>);
                } else {
                    var len = isCard ? 12.0 * s : 6.0 * s;
                    dc.setPenWidth(isCard ? 2 : 1);
                    dc.setColor(isCard ? _secDim40 : _mutedDim44, CLEAR);
                    dc.drawLine((ax + ca * (rDial - len)).toNumber(), (ay + sa * (rDial - len)).toNumber(),
                                (ax + ca * rDial).toNumber(), (ay + sa * rDial).toNumber());
                }
            }

            var minFrac = ct.min.toFloat() / 60.0;
            var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
            drawFacetedHand(dc, ax, ay, hrFrac * TWO_PI - HALF_PI, rDial * 0.56, 12.0 * s, 5.4 * s, _dataDim55, _dataDim34);
            drawFacetedHand(dc, ax, ay, minFrac * TWO_PI - HALF_PI, rDial * 0.84, 14.0 * s, 3.8 * s, _accDim55, _secDim22);
            dc.setColor(_accDim55, CLEAR);
            dc.fillCircle(ax, ay, (5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
            dc.setColor(BLACK, CLEAR);
            dc.fillCircle(ax, ay, (2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());

            if (_aodContent == 0) {
                var batt = System.getSystemStats().battery.toNumber();
                var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
                dc.setColor(_mutedDim44, CLEAR);
                dc.drawText(ax, ay + (168 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
            }
        } else {
            var tf = pick(_aodTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
            dc.setColor(_dataDim55, CLEAR);
            dc.drawText(ax, ay - (14 * s).toNumber(), tf, _timeStr, JUST);

            // Delicate dimmed alpine horizon ridge hairline below digital clock
            var ry = ay + (44 * s).toNumber();
            dc.setPenWidth(1);
            dc.setColor(_accDim55, CLEAR);
            dc.drawLine(ax - (58 * s).toNumber(), ry, ax - (24 * s).toNumber(), ry);
            dc.drawLine(ax - (24 * s).toNumber(), ry, ax - (8 * s).toNumber(), ry - (10 * s).toNumber());
            dc.drawLine(ax - (8 * s).toNumber(), ry - (10 * s).toNumber(), ax + (6 * s).toNumber(), ry - (3 * s).toNumber());
            dc.drawLine(ax + (6 * s).toNumber(), ry - (3 * s).toNumber(), ax + (18 * s).toNumber(), ry - (12 * s).toNumber());
            dc.drawLine(ax + (18 * s).toNumber(), ry - (12 * s).toNumber(), ax + (32 * s).toNumber(), ry);
            dc.drawLine(ax + (32 * s).toNumber(), ry, ax + (58 * s).toNumber(), ry);

            if (_aodContent == 0) {
                var batt = System.getSystemStats().battery.toNumber();
                var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
                dc.setColor(_mutedDim44, CLEAR);
                dc.drawText(ax, ay + (74 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
            }
        }
    }
}
