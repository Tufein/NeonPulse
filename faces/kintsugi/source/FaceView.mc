import Toybox.Application;
import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Kintsugi: urushi lacquer and golden seams watch face for Garmin fenix 8 AMOLED (454x454).
// One large plate, four shards and a vermilion seal (allowAny) joined by golden seams,
// WatchFaceConfig API 5.1.0 editor support, Hold-to-Launch, a slow seam spark at
// 12.5 fps and a static black Always-On Display.
class FaceView extends WatchUi.WatchFace {
    private const ANIM_INTERVAL_MS = 80;      // ~15 fps (above Garmin's 50 ms minimum)
    private const BAR_ANIM_MS = 700;
    private const TWO_PI = 6.283185307179586;
    private const SEAM_ROW = [[40, 250], [120, 262], [190, 248], [260, 268], [330, 252], [414, 240]];
    private const SEAM_STACK = [[40, 198], [120, 208], [190, 196], [260, 212], [330, 200], [414, 194]];
    private const SEAM_MENDED = [[40, 262], [120, 274], [190, 260], [260, 278], [330, 264], [414, 252]];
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
    private var _dataDim55 as Number = 0;
    private var _lblCol as Number = 0;
    private var _mutedDim65 as Number = 0;
    private var _lowDim25 as Number = 0;

    // Kintsugi surface cache (painted only when !_pureBlack)
    private var _accBright as Number = 0;
    private var _plateCol as Number = 0;
    private var _shardCol as Number = 0;
    private var _seamCol as Number = 0;
    private var _sealLblCol as Number = 0;
    private var _spkA as Number = 0;
    private var _spkB as Number = 0;
    private var _blackTileBorder as Number = 0;
    private var _diamondPts as Array<Array<Numeric>>;
    private var _shardPts as Array<Array<Numeric>>;
    private var _handPts as Array<Array<Numeric>>;
    private var _speckPts as Array<Number>;
    private var _pulseMs as Array<Number>;

    // Phone-side Connect IQ settings cache
    private var _colorTheme as Number = Cfg.THEME_ON_WATCH;
    private var _seamShimmer as Boolean = true;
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
    private var _minTimeFont as VectorFont? = null;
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
    private var _highlightDrawable as KintsugiHighlight;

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
        _shardPts = [
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0],
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]
        ];
        _handPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _pulseMs = [-1, -1, -1, -1, -1, -1];
        _speckPts = [] as Array<Number>;
        var seed = 1234567;
        for (var si2 = 0; si2 < 56; si2++) {
            seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
            _speckPts.add(24 + (seed % 406));
            seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
            _speckPts.add(24 + (seed % 406));
        }
        _diamondPts = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]];
        _highlightDrawable = new KintsugiHighlight();

        initDefaultComplications();
        refreshAppSettings();
        rebuildPaletteCache();
        KintsugiLayout.fillScaled(_style, _screenW, _slotRects);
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

        _accBright = Cfg.lerp(_effAcc, 0xFFFFFF, 0.35);
        _accDim48 = Cfg.dim(_effAcc, 0.62);
        _accDim28 = Cfg.dim(_effAcc, 0.40);
        _dataDim55 = Cfg.dim(_effData, 0.62);
        _lblCol = Cfg.lerp(Cfg.MUTED_LABEL, _effSec, 0.12);
        _mutedDim65 = Cfg.dim(_lblCol, 0.82);
        _lowDim25 = Cfg.dim(Cfg.LOW_BATT_RED, 0.35);

        _plateCol = _pureBlack ? 0x000000 : Cfg.lerp(Cfg.PLATE, _effSec, 0.04);
        _shardCol = _pureBlack ? 0x000000 : Cfg.lerp(Cfg.SHARD, _effAcc, 0.04);
        _seamCol = _effAcc;
        _sealLblCol = Cfg.lerp(Cfg.SEAL_TEXT, Cfg.SEAL_FILL, 0.32);
        _spkA = Cfg.lerp(Cfg.PLATE, _effAcc, 0.16);
        _spkB = Cfg.lerp(Cfg.PLATE, _effSec, 0.10);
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
        var nSeamShimmer = Cfg.flag("SeamShimmer", true);
        var nCalGoal = Cfg.num("CalGoal", 2400);
        var nHrMax = Cfg.num("HrMax", 190);
        var nAodContent = Cfg.num("AodContent", 0);
        var nBurnInShift = Cfg.flag("BurnInShift", true);
        var changed = !_appSettingsLoaded
            || nColorTheme != _colorTheme || nTimeFormat != _timeFormat
            || nShowSeconds != _showSeconds || nShowDate != _showDate
            || nDateFormat != _dateFormat || nSeamShimmer != _seamShimmer
            || nCalGoal != _calGoal || nHrMax != _hrMax
            || nAodContent != _aodContent || nBurnInShift != _burnInShift;
        _colorTheme = nColorTheme;
        _timeFormat = nTimeFormat;
        _showSeconds = nShowSeconds;
        _showDate = nShowDate;
        _dateFormat = nDateFormat;
        _seamShimmer = nSeamShimmer;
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
                KintsugiLayout.fillScaled(_style, _screenW, _slotRects);
                refreshAllComplications(false);
            }
        } else {
            KintsugiLayout.fillScaled(_style, _screenW, _slotRects);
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
            KintsugiLayout.fillScaled(_style, _screenW, _slotRects);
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
        return KintsugiLayout.hitTest(_slotRects, x, y);
    }

    // Returns active Complications.Id at screen coordinates (x, y), or null.
    public function getComplicationIdAt(x as Number, y as Number) as Complications.Id? {
        var slotId = KintsugiLayout.hitTest(_slotRects, x, y);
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
        _minTimeFont = vfont(true, Cfg.FONT_MIN_TIME, w);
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
            KintsugiLayout.fillScaled(_style, _screenW, _slotRects);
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

        drawKintsugi(dc, cx, cy, s, ct, smoothSec, nowMs);
    }

    // ==================== KINTSUGI (lacquer plate, golden seams, shards, seal) ====================
    private function seamTable() as Array<Array<Number>> {
        if (_style == Cfg.STYLE_SHARD) { return SEAM_STACK; }
        if (_style == Cfg.STYLE_MENDED) { return SEAM_MENDED; }
        return SEAM_ROW;
    }

    private function drawKintsugi(dc as Dc, cx as Number, cy as Number, s as Float,
                                  ct as System.ClockTime, smoothSec as Float, nowMs as Number) as Void {
        if (!_pureBlack) {
            dc.setColor(Cfg.CANVAS, CLEAR);
            dc.fillRectangle(0, 0, (454 * s).toNumber(), (454 * s).toNumber());
            // lacquer speckle dust
            dc.setPenWidth(1);
            for (var sp = 0; sp + 1 < _speckPts.size(); sp += 2) {
                dc.setColor((sp % 4 == 0) ? _spkA : _spkB, CLEAR);
                dc.fillCircle((_speckPts[sp] * s).toNumber(), (_speckPts[sp + 1] * s).toNumber(), 1);
            }
            // plate
            dc.setColor(_plateCol, CLEAR);
            if (_style == Cfg.STYLE_SHARD) {
                dc.fillRoundedRectangle((52 * s).toNumber(), (52 * s).toNumber(), (350 * s).toNumber(), (160 * s).toNumber(), (10 * s).toNumber());
            } else {
                dc.fillRoundedRectangle((40 * s).toNumber(), (56 * s).toNumber(), (374 * s).toNumber(), (196 * s).toNumber(), (10 * s).toNumber());
            }
        }

        drawSeams(dc, s, nowMs, smoothSec);
        drawPlateTime(dc, cx, cy, s, ct);
        drawAllShards(dc, s, nowMs);
    }

    private function drawSeams(dc as Dc, s as Float, nowMs as Number, smoothSec as Float) as Void {
        var seam = seamTable();
        dc.setPenWidth((_pureBlack ? 1 : 2) * s < 1 ? 1 : (_pureBlack ? 1 : (2 * s).toNumber()));
        dc.setColor(_pureBlack ? _accDim48 : _seamCol, CLEAR);
        for (var i = 0; i + 1 < seam.size(); i++) {
            dc.drawLine((seam[i][0] * s).toNumber(), (seam[i][1] * s).toNumber(),
                        (seam[i + 1][0] * s).toNumber(), (seam[i + 1][1] * s).toNumber());
        }
        // vertical seams into the shard field (row styles) / cross seam (stack)
        dc.setPenWidth(1);
        dc.setColor(_pureBlack ? _accDim48 : _accDim48, CLEAR);
        if (_style == Cfg.STYLE_SHARD) {
            dc.drawLine((227 * s).toNumber(), (205 * s).toNumber(), (227 * s).toNumber(), (296 * s).toNumber());
            dc.drawLine((91 * s).toNumber(), (296 * s).toNumber(), (363 * s).toNumber(), (296 * s).toNumber());
        } else {
            var seamBaseY = (_style == Cfg.STYLE_MENDED) ? 264 : 252;
            dc.drawLine((135 * s).toNumber(), (seamBaseY * s).toNumber(), (133 * s).toNumber(), (300 * s).toNumber());
            dc.drawLine((227 * s).toNumber(), (seamBaseY * s).toNumber(), (229 * s).toNumber(), (300 * s).toNumber());
            dc.drawLine((319 * s).toNumber(), (seamBaseY * s).toNumber(), (317 * s).toNumber(), (300 * s).toNumber());
        }
        // travelling second-spark along the main seam (frozen in edit mode)
        if (_seamShimmer && !_editMode) {
            var total = 0.0;
            for (var j = 0; j + 1 < seam.size(); j++) {
                var dxj = (seam[j + 1][0] - seam[j][0]).toFloat();
                var dyj = (seam[j + 1][1] - seam[j][1]).toFloat();
                total += Math.sqrt(dxj * dxj + dyj * dyj).toFloat();
            }
            var target = (smoothSec / 60.0) * total;
            var acc2 = 0.0;
            for (var k2 = 0; k2 + 1 < seam.size(); k2++) {
                var dx2 = (seam[k2 + 1][0] - seam[k2][0]).toFloat();
                var dy2 = (seam[k2 + 1][1] - seam[k2][1]).toFloat();
                var segLen = Math.sqrt(dx2 * dx2 + dy2 * dy2).toFloat();
                if (acc2 + segLen >= target) {
                    var f2 = (target - acc2) / segLen;
                    var sxp = seam[k2][0].toFloat() + dx2 * f2;
                    var syp = seam[k2][1].toFloat() + dy2 * f2;
                    dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                    dc.setColor(_accBright, CLEAR);
                    dc.fillCircle((sxp * s).toNumber(), (syp * s).toNumber(), (3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
                    break;
                }
                acc2 += segLen;
            }
        }
    }

    private function drawKintsugiHand(dc as Dc, cx as Number, cy as Number, ang as Float, len as Float, hw as Float, col as Number) as Void {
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

    private function drawPlateTime(dc as Dc, cx as Number, cy as Number, s as Float, ct as System.ClockTime) as Void {
        if (_style == Cfg.STYLE_KINTSUGI_DIG || _style == Cfg.STYLE_SHARD) {
            var hf = pick(_style == Cfg.STYLE_SHARD ? _minTimeFont : _heroTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
            var timeWs = timeTextWidths(dc, hf, 0);
            var hhW = timeWs[0];
            var mmW = timeWs[1];
            var colonGap = (18 * s).toNumber();
            var totalW = hhW + colonGap + mmW;
            var heroX = (_style == Cfg.STYLE_SHARD) ? (262 * s).toNumber() : (258 * s).toNumber();
            var heroY = (_style == Cfg.STYLE_SHARD) ? (160 * s).toNumber() : (178 * s).toNumber();
            var startX = heroX - totalW / 2;
            dc.setColor(_effData, CLEAR);
            dc.drawText(startX + hhW / 2, heroY, hf, _hhStr, JUST);
            dc.setColor(_effAcc, CLEAR);
            dc.drawText(startX + hhW + colonGap + mmW / 2, heroY, hf, _mmStr, JUST);
            // gold underline under the hero
            dc.setPenWidth((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber());
            dc.setColor(_effAcc, CLEAR);
            var uHalf = (totalW / 2) + (6 * s).toNumber();
            dc.drawLine(heroX - uHalf, heroY + (52 * s).toNumber(), heroX + uHalf, heroY + (52 * s).toNumber());
            if (_showDate) {
                dc.setColor(_lblCol, CLEAR);
                dc.drawText(heroX, (_style == Cfg.STYLE_SHARD ? 96 : 108) * s.toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
            }
            return;
        }
        // analog styles 1/4/5: gold staple hour markers + hands
        var pcx = (_style == Cfg.STYLE_MENDED) ? (240 * s).toNumber() : (240 * s).toNumber();
        var pcy = (_style == Cfg.STYLE_MENDED) ? (152 * s).toNumber() : (160 * s).toNumber();
        var rStaple = (_style == Cfg.STYLE_MENDED) ? 80.0 * s : 78.0 * s;
        dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
        for (var i = 0; i < 12; i++) {
            var a = (i.toFloat() / 12.0) * TWO_PI - HALF_PI;
            var ca = Math.cos(a).toFloat();
            var sa = Math.sin(a).toFloat();
            var major = (i % 3 == 0);
            var lenS = (major ? 14.0 : 9.0) * s;
            dc.setColor(major ? _effAcc : _accDim48, CLEAR);
            dc.setPenWidth(major ? ((3 * s).toNumber() < 2 ? 2 : (3 * s).toNumber()) : 1);
            dc.drawLine((pcx.toFloat() + ca * (rStaple - lenS)).toNumber(), (pcy.toFloat() + sa * (rStaple - lenS)).toNumber(),
                        (pcx.toFloat() + ca * rStaple).toNumber(), (pcy.toFloat() + sa * rStaple).toNumber());
        }
        var minFrac = ct.min.toFloat() / 60.0;
        var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
        var hrLen = (_style == Cfg.STYLE_MENDED) ? 56.0 * s : 54.0 * s;
        var minLen = (_style == Cfg.STYLE_MENDED) ? 76.0 * s : 74.0 * s;
        drawKintsugiHand(dc, pcx, pcy, hrFrac * TWO_PI - HALF_PI, hrLen, 4.6 * s, _effData);
        drawKintsugiHand(dc, pcx, pcy, minFrac * TWO_PI - HALF_PI, minLen, 3.4 * s, _effAcc);
        dc.setColor(_effData, CLEAR);
        dc.fillCircle(pcx, pcy, (5 * s).toNumber() < 3 ? 3 : (5 * s).toNumber());
        if (_showDate && _style != Cfg.STYLE_MENDED) {
            dc.setColor(_lblCol, CLEAR);
            dc.drawText((330 * s).toNumber(), (96 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), _dateText, JUST);
        }
        if (_style == Cfg.STYLE_MENDED) {
            dc.setColor(_effData, CLEAR);
            dc.drawText((240 * s).toNumber(), (246 * s).toNumber(), pick(_insetTimeFont, Graphics.FONT_SMALL), _timeStr, JUST);
        }
    }

    private function fillShardPts(idx as Number, s as Float) as Void {
        var r = _slotRects[idx];
        var x = r[0].toFloat();
        var y = r[1].toFloat();
        var w = r[2].toFloat();
        var h = r[3].toFloat();
        var inset = 4.0 * s;
        var j1 = (((idx * 3) % 5) - 2).toFloat() * s;
        var j2 = (((idx * 5 + 1) % 5) - 2).toFloat() * s;
        var j3 = (((idx * 7 + 2) % 5) - 2).toFloat() * s;
        var j4 = (((idx * 11 + 3) % 5) - 2).toFloat() * s;
        var p0 = _shardPts[0]; p0[0] = x + inset; p0[1] = y + j1;
        var p1 = _shardPts[1]; p1[0] = x + w / 2.0 + j2; p1[1] = y + inset * 0.4;
        var p2 = _shardPts[2]; p2[0] = x + w - inset; p2[1] = y + j3;
        var p3 = _shardPts[3]; p3[0] = x + w - inset * 0.4; p3[1] = y + h / 2.0 + j4;
        var p4 = _shardPts[4]; p4[0] = x + w - inset; p4[1] = y + h - j2;
        var p5 = _shardPts[5]; p5[0] = x + w / 2.0 + j3; p5[1] = y + h - inset * 0.4;
        var p6 = _shardPts[6]; p6[0] = x + inset; p6[1] = y + h - j4;
        var p7 = _shardPts[7]; p7[0] = x + inset * 0.4; p7[1] = y + h / 2.0 + j1;
    }

    private function drawAllShards(dc as Dc, s as Float, nowMs as Number) as Void {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            if (_editingComplication && _selectedSlotId == (i + 1)) {
                continue;
            }
            if (i == 0) {
                drawSeal(dc, s);
            } else {
                drawShard(dc, i, s, nowMs);
            }
        }
    }

    private function drawSeal(dc as Dc, s as Float) as Void {
        var r = _slotRects[0];
        var x = r[0];
        var y = r[1];
        var w = r[2];
        var h = r[3];
        var rad = r[4];
        if (_pureBlack) {
            dc.setColor(BLACK, CLEAR);
            dc.fillRoundedRectangle(x, y, w, h, rad);
            dc.setPenWidth(2);
            dc.setColor(Cfg.SEAL_FILL, CLEAR);
            dc.drawRoundedRectangle(x, y, w, h, rad);
        } else {
            dc.setColor(Cfg.SEAL_FILL, CLEAR);
            dc.fillRoundedRectangle(x, y, w, h, rad);
        }
        var val = _slotVals[0];
        var fonts = chooseTileFonts(val, w, 7);
        dc.setColor(Cfg.SEAL_TEXT, CLEAR);
        dc.drawText(x + w / 2, y + (h * 40) / 100, fonts[0], val, JUST);
        dc.setColor(_pureBlack ? _lblCol : _sealLblCol, CLEAR);
        dc.drawText(x + w / 2, y + (h * 68) / 100, fonts[1], _slotLbls[0], JUST);
    }

    private function drawShard(dc as Dc, idx as Number, s as Float, nowMs as Number) as Void {
        var r = _slotRects[idx];
        var x = r[0];
        var y = r[1];
        var w = r[2];
        var h = r[3];
        var val = _slotVals[idx];
        var lbl = _slotLbls[idx];
        var isLow = _slotLowBatt[idx];

        fillShardPts(idx, s);
        if (!_pureBlack) {
            dc.setColor(_shardCol, CLEAR);
            dc.fillPolygon(_shardPts as Array<Point2D>);
        }
        dc.setPenWidth(1);
        dc.setColor(isLow ? Cfg.LOW_BATT_RED : (_pureBlack ? _blackTileBorder : _accDim48), CLEAR);
        for (var e = 0; e < 8; e++) {
            var a = _shardPts[e];
            var b = _shardPts[(e + 1) % 8];
            dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                        (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
        }
        // heal glint on the shard top edge for 900 ms after its value changed
        if (_seamShimmer && !_editMode && _pulseMs[idx] >= 0) {
            var el = nowMs - _pulseMs[idx];
            if (el >= 0 && el < 900) {
                dc.setPenWidth((2 * s).toNumber() < 1 ? 1 : (2 * s).toNumber());
                dc.setColor(_accBright, CLEAR);
                var pA = _shardPts[0];
                var pB = _shardPts[2];
                dc.drawLine((pA[0] as Float).toNumber(), (pA[1] as Float).toNumber(),
                            (pB[0] as Float).toNumber(), (pB[1] as Float).toNumber());
            }
        }

        var fonts = chooseTileFonts(val, w, 0);
        var vf = fonts[0];
        if (!tileUseCompact(val, w, 0) && textWidthCached(dc, idx, 0, val, vf) > (w - (14 * s).toNumber())) {
            vf = pick(_tileValCompactFont, Graphics.FONT_XTINY);
        }
        var mcx = x + w / 2;
        var hasBar = (_slotFracs[idx] >= 0.0);
        dc.setColor(isLow ? Cfg.LOW_BATT_RED : _effData, CLEAR);
        dc.drawText(mcx, hasBar ? (y + (h * 40) / 100) : (y + (h * 44) / 100), vf, val, JUST);
        dc.setColor(_lblCol, CLEAR);
        dc.drawText(mcx, hasBar ? (y + (h * 66) / 100) : (y + (h * 70) / 100), fonts[1], lbl, JUST);

        if (hasBar) {
            var pad = (w * 16) / 100;
            var barW = w - pad * 2;
            var barY = y + h - (9 * s).toNumber();
            if (barW > 8) {
                dc.setColor(isLow ? _lowDim25 : _accDim28, CLEAR);
                dc.fillRoundedRectangle(x + pad, barY, barW, 2, 1);
                var fillW = (barW.toFloat() * Cfg.clamp01(_dispFracs[idx])).toNumber();
                if (fillW > 2) {
                    dc.setColor(isLow ? Cfg.LOW_BATT_RED : _effAcc, CLEAR);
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

        if (_style == Cfg.STYLE_URUSHI || _style == Cfg.STYLE_MENDED || _style == Cfg.STYLE_BLACK_LACQUER) {
            var pcx = ax + (13 * s).toNumber();
            var pcy = ay + ((_style == Cfg.STYLE_MENDED) ? (152 - 227) * s : (160 - 227) * s).toNumber();
            var seam = seamTable();
            dc.setPenWidth(1);
            dc.setColor(_accDim48, CLEAR);
            for (var i = 0; i + 1 < seam.size(); i++) {
                dc.drawLine(((seam[i][0] - 227).toFloat() * s).toNumber() + ax, ((seam[i][1] - 227).toFloat() * s).toNumber() + ay,
                            ((seam[i + 1][0] - 227).toFloat() * s).toNumber() + ax, ((seam[i + 1][1] - 227).toFloat() * s).toNumber() + ay);
            }
            var minFrac = ct.min.toFloat() / 60.0;
            var hrFrac = ((ct.hour % 12).toFloat() + minFrac) / 12.0;
            drawKintsugiHand(dc, pcx, pcy, hrFrac * TWO_PI - HALF_PI, 54.0 * s, 4.6 * s, _dataDim55);
            drawKintsugiHand(dc, pcx, pcy, minFrac * TWO_PI - HALF_PI, 74.0 * s, 3.4 * s, _accDim48);
        } else {
            var hf = (_style == Cfg.STYLE_SHARD) ? pick(_minTimeFont, Graphics.FONT_NUMBER_THAI_HOT) : pick(_aodTimeFont, Graphics.FONT_NUMBER_THAI_HOT);
            dc.setColor(_dataDim55, CLEAR);
            dc.drawText(ax, ay - (20 * s).toNumber(), hf, _timeStr, JUST);
        }

        if (_aodContent == 0) {
            var batt = System.getSystemStats().battery.toNumber();
            var sub = _showDate ? (_dateText + "  ·  " + batt + "%") : (batt + "%");
            dc.setColor(_mutedDim65, CLEAR);
            dc.drawText(ax, ay + (96 * s).toNumber(), pick(_dateFont, Graphics.FONT_XTINY), sub, JUST);
        }
    }
}
