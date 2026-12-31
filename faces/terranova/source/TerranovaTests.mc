import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Test;
import Toybox.Weather;

// Run No Evil unit test suite for Terranova (stripped automatically from release builds).
(:test)
function testAllStyleLayoutsInsideBezelAndNonOverlapping(logger as Test.Logger) as Boolean {
    var styles = [
        Cfg.STYLE_ALPINE,
        Cfg.STYLE_TOPO_DIGITAL,
        Cfg.STYLE_COMPASS,
        Cfg.STYLE_SUMMIT,
        Cfg.STYLE_BLACK_FIELD
    ];
    var rects = [
        [0, 0, 0, 0, 0, 0],
        [0, 0, 0, 0, 0, 0],
        [0, 0, 0, 0, 0, 0],
        [0, 0, 0, 0, 0, 0],
        [0, 0, 0, 0, 0, 0]
    ];
    var maxR2 = 212 * 212;

    for (var s = 0; s < styles.size(); s++) {
        TileLayout.fillScaled(styles[s], 454, rects);
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var r = rects[i];
            var x0 = r[0];
            var y0 = r[1];
            var x1 = x0 + r[2];
            var y1 = y0 + r[3];

            // Verify all 4 corners lie strictly inside safe circular bezel radius (r <= 212 px)
            var corners = [[x0, y0], [x1, y0], [x0, y1], [x1, y1]];
            for (var c = 0; c < 4; c++) {
                var dx = (corners[c][0] as Number) - 227;
                var dy = (corners[c][1] as Number) - 227;
                var d2 = dx * dx + dy * dy;
                if (d2 > maxR2) {
                    logger.error("Style " + styles[s] + " slot " + (i + 1) + " exceeds bezel radius");
                    return false;
                }
            }

            // Verify center of bay hit-tests to exact slot id (1..5)
            var hit = TileLayout.hitTest(rects, x0 + r[2] / 2, y0 + r[3] / 2);
            if (hit != (i + 1)) {
                logger.error("Hit-test mismatch style " + styles[s] + " slot " + (i + 1));
                return false;
            }

            // Verify zero overlap with every other bay
            for (var j = i + 1; j < Cfg.SLOT_COUNT; j++) {
                var o = rects[j];
                var ox0 = o[0];
                var oy0 = o[1];
                var ox1 = ox0 + o[2];
                var oy1 = oy0 + o[3];
                var overlaps = (x0 < ox1 && x1 > ox0 && y0 < oy1 && y1 > oy0);
                if (overlaps) {
                    logger.error("Overlap in style " + styles[s] + " between " + (i + 1) + " and " + (j + 1));
                    return false;
                }
            }
        }
        // Center point (227, 227) must stay strictly outside all complication bays
        if (TileLayout.hitTest(rects, 227, 227) != null) {
            logger.error("Center point hit a bay in style " + styles[s]);
            return false;
        }
    }
    return true;
}

(:test)
function testStyleClassificationAndColorGuards(logger as Test.Logger) as Boolean {
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(null));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(0));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(-2));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(99));
    Test.assertEqual(Cfg.STYLE_ALPINE, Cfg.clampStyle(1));
    Test.assertEqual(Cfg.STYLE_TOPO_DIGITAL, Cfg.clampStyle(2));
    Test.assertEqual(Cfg.STYLE_COMPASS, Cfg.clampStyle(3));
    Test.assertEqual(Cfg.STYLE_SUMMIT, Cfg.clampStyle(4));
    Test.assertEqual(Cfg.STYLE_BLACK_FIELD, Cfg.clampStyle(5));

    // Verify dedicated Full AMOLED Black classification and base layout mapping
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_ALPINE));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_TOPO_DIGITAL));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_COMPASS));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_SUMMIT));
    Test.assertEqual(true, Cfg.isPureBlackStyle(Cfg.STYLE_BLACK_FIELD));

    Test.assertEqual(Cfg.STYLE_ALPINE, Cfg.baseLayoutStyle(Cfg.STYLE_BLACK_FIELD));
    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_ALPINE));
    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_COMPASS));
    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_BLACK_FIELD));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_TOPO_DIGITAL));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_SUMMIT));

    Test.assertEqual(Cfg.DEFAULT_ACCENT, Cfg.safeColor(null, Cfg.DEFAULT_ACCENT));
    Test.assertEqual(0x112233, Cfg.safeColor(0xFF112233, Cfg.DEFAULT_ACCENT));
    return true;
}

(:test)
function testHarmonicPalettesAndThemes(logger as Test.Logger) as Boolean {
    // All 16 curated earthy/alpine accent colors have distinct paired secondary colors
    Test.assertEqual(16, Cfg.ACCENT_PALETTE.size());
    Test.assertEqual(16, Cfg.SECONDARY_PALETTE.size());

    for (var i = 0; i < Cfg.ACCENT_PALETTE.size(); i++) {
        var acc = Cfg.ACCENT_PALETTE[i] as Number;
        var expected = Cfg.SECONDARY_PALETTE[i] as Number;
        var sec = Cfg.harmonicSecondary(acc);
        Test.assertEqual(expected, sec);
        if (sec == acc) {
            logger.error("Accent color index " + i + " matched its own harmonic secondary");
            return false;
        }
    }

    var customSec = Cfg.harmonicSecondary(0x447755);
    if (customSec < 0 || customSec > 0xFFFFFF) {
        logger.error("Fallback harmonic color out of 24-bit RGB bounds");
        return false;
    }

    // On-watch (0) and Pure AMOLED Black (7) defer colors to on-watch selection
    if (Cfg.themeColors(Cfg.THEME_ON_WATCH) != null) {
        logger.error("Expected null themeColors for THEME_ON_WATCH");
        return false;
    }
    if (Cfg.themeColors(Cfg.THEME_PURE_BLACK) != null) {
        logger.error("Expected null themeColors for THEME_PURE_BLACK");
        return false;
    }
    for (var t = Cfg.THEME_COPPER; t <= Cfg.THEME_NIGHT_RED; t++) {
        var pal = Cfg.themeColors(t);
        if (pal == null || pal.size() != 3) {
            logger.error("Missing companion expedition theme " + t);
            return false;
        }
    }
    return true;
}

(:test)
function testBlackFieldConfigAndEditorHighlight(logger as Test.Logger) as Boolean {
    var view = new FaceView(true, null);

    var cfg = new WatchFaceConfig.Settings();
    cfg.styleId = Cfg.STYLE_BLACK_FIELD;
    var accCol = new WatchFaceConfig.Color();
    accCol.color = 0x5BD97A; // Alpine Moss
    var dataCol = new WatchFaceConfig.Color();
    dataCol.color = 0xF4EFE6; // Parchment Cream
    cfg.accentColor = accCol;
    cfg.complicationColor = dataCol;
    view.applyWatchFaceConfig(cfg, null);

    Test.assertEqual(Cfg.STYLE_BLACK_FIELD, view.getStyle());
    Test.assertEqual(true, view.isPureBlackMode());
    Test.assertEqual(0x5BD97A, view.getAccentColor());
    Test.assertEqual(0xDFC18D, view.getSecondaryColor());
    Test.assertEqual(0xF4EFE6, view.getDataColor());

    // Hit-test Slot 2 (Mid-Left Altitude Pod in Alpine/Black Field: x=44..132, y=174..246)
    Test.assertEqual(2, view.hitTestSlot(88, 210));

    // Verify highlight drawable ref for Compass Rose Hybrid Slot 1
    cfg.styleId = Cfg.STYLE_COMPASS;
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(false, view.isPureBlackMode());
    Test.assertEqual(1, view.hitTestSlot(227, 75));

    var cref = new WatchFaceConfig.ComplicationRef();
    cref.uniqueIdentifier = 1;
    cref.complicationId = new Complications.Id(Complications.COMPLICATION_TYPE_BATTERY);
    var href = view.getHighlightDrawableRef(cref);
    if (href == null) {
        logger.error("Highlight drawable ref was null for Compass Rose Hybrid slot 1");
        return false;
    }

    view.cleanup();
    return true;
}

(:test)
function testClockAndExpeditionComplicationFormatting(logger as Test.Logger) as Boolean {
    Test.assertEqual("23:59", ComplicationStore.fmtClock(23, 59, true));
    Test.assertEqual("11:59", ComplicationStore.fmtClock(23, 59, false));
    Test.assertEqual("00:00", ComplicationStore.fmtClock(0, 0, true));
    Test.assertEqual("12:00", ComplicationStore.fmtClock(0, 0, false));
    Test.assertEqual("--", ComplicationStore.fmtSecondsOfDay(-1, true));

    // Altitude metric vs statute
    var altM = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_ALTITUDE, 1842.0, Complications.UNIT_ELEVATION, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("1842m", altM[0]);
    Test.assertEqual("ALT", altM[1]);
    Test.assertEqual(Cfg.ICON_ALT, altM[4]);

    var altFt = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_ALTITUDE, 1000.0, Complications.UNIT_ELEVATION, null, null, null,
        true, false, true, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("3280ft", altFt[0]);

    // Battery low alert vs charging
    var bLow = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_BATTERY, 18, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("18%", bLow[0]);
    Test.assertEqual(true, bLow[3]);

    var bChg = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_BATTERY, 18, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, true
    );
    Test.assertEqual("CHG", bChg[1]);
    Test.assertEqual(false, bChg[3]);

    // Steps, Temperature C/F, Weather
    var st = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_STEPS, 9240, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("9.2K", st[0]);
    Test.assertEqual(Cfg.ICON_STEPS, st[4]);

    var tF = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE, 15.0, Complications.UNIT_TEMPERATURE, null, null, null,
        true, false, false, true, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("59°", tF[0]);

    var wStorm = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_CURRENT_WEATHER, Weather.CONDITION_THUNDERSTORMS, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("STORM", wStorm[0]);
    Test.assertEqual(Cfg.ICON_WEATHER, wStorm[4]);
    return true;
}

(:test)
function testMissingAndInvalidComplicationsSafe(logger as Test.Logger) as Boolean {
    var rNull = ComplicationStore.readLive(null, true, 2400, 190);
    Test.assertEqual("--", rNull[0]);
    Test.assertEqual("EMPTY", rNull[1]);

    var invalidId = new Complications.Id(Complications.COMPLICATION_TYPE_INVALID);
    var rInv = ComplicationStore.readLive(invalidId, true, 2400, 190);
    Test.assertEqual("--", rInv[0]);

    var view = new FaceView(false, null);
    var del = new FaceDelegate(view, false);
    Test.assertEqual(false, del.launchComplication(invalidId));

    var cfg = new WatchFaceConfig.Settings();
    cfg.styleId = 999;
    cfg.accentColor = null;
    cfg.complicationColor = null;
    cfg.complicationSettings = null;
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(Cfg.DEFAULT_STYLE, view.getStyle());
    Test.assertEqual(Cfg.DEFAULT_ACCENT, view.getAccentColor());
    Test.assertEqual(Cfg.DEFAULT_DATA, view.getDataColor());
    view.cleanup();
    return true;
}

(:test)
function testReadabilityConstantsAndLabelContrast(logger as Test.Logger) as Boolean {
    if (Cfg.FONT_BAY_LBL < 16.0 || Cfg.FONT_BAY_VAL < 26.0 || Cfg.FONT_BAY_VAL_COMPACT < 22.0) {
        logger.error("Bay readability fonts below AMOLED target minimums");
        return false;
    }
    if (Cfg.FONT_DEG < 15.0 || Cfg.FONT_CARDINAL < 17.5 || Cfg.FONT_DATE < 18.5 ||
        Cfg.FONT_SEC < 21.5 || Cfg.FONT_INSET_TIME < 29.0) {
        logger.error("Compass/date/time readability fonts below AMOLED target minimums");
        return false;
    }
    // Verify MUTED_LABEL brightness stays well above legacy dim slate (0x9BA6AE)
    var r = (Cfg.MUTED_LABEL >> 16) & 0xFF;
    var g = (Cfg.MUTED_LABEL >> 8) & 0xFF;
    var b = Cfg.MUTED_LABEL & 0xFF;
    if ((r + g + b) < 540) {
        logger.error("MUTED_LABEL contrast too dim for 454x454 AMOLED");
        return false;
    }
    return true;
}

(:test)
function testBeginRefreshContextAndFormatCache(logger as Test.Logger) as Boolean {
    // RC-4: beginRefresh captures the platform context once per cycle and is
    // idempotent within the same second; repeated reads return identical parts.
    ComplicationStore.beginRefresh();
    ComplicationStore.beginRefresh();
    var cid = new Complications.Id(Complications.COMPLICATION_TYPE_BATTERY);
    var a = ComplicationStore.readLive(cid, true, 2400, 190);
    var b = ComplicationStore.readLive(cid, true, 2400, 190);
    Test.assertEqual(a[0], b[0]);
    Test.assertEqual(a[1], b[1]);
    Test.assertEqual(a[2], b[2]);
    return true;
}

(:test)
function testSyncSubscriptionsAndPreviewApply(logger as Test.Logger) as Boolean {
    // RC-2/RC-3: subscription sync is signature-based (second call is a no-op)
    // and the uncommitted preview path applies style/accent/data colors.
    var view = new FaceView(true, null);
    view.syncComplicationSubscriptions();
    view.syncComplicationSubscriptions();

    var cfg = new WatchFaceConfig.Settings();
    cfg.styleId = Cfg.DEFAULT_STYLE;
    var accCol = new WatchFaceConfig.Color();
    accCol.color = 0x00F0FF;
    cfg.accentColor = accCol;
    cfg.complicationColor = null;
    view.applyWatchFaceConfigPreview(cfg, $.Toybox.WatchUi.WATCH_FACE_CONFIG_TYPE_COMPLICATION);
    Test.assertEqual(0x00F0FF, view.getAccentColor());

    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(0x00F0FF, view.getAccentColor());
    view.cleanup();
    return true;
}

(:test)
function testHighlightRefCache(logger as Test.Logger) as Boolean {
    // RC-1: repeated highlight requests for the same slot/rect return the
    // cached ComplicationDrawableRef; invalid slots return null.
    var view = new FaceView(true, null);
    var cref = new WatchFaceConfig.ComplicationRef();
    cref.uniqueIdentifier = 1;
    cref.complicationId = new Complications.Id(Complications.COMPLICATION_TYPE_BATTERY);
    var r1 = view.getHighlightDrawableRef(cref);
    var r2 = view.getHighlightDrawableRef(cref);
    if (r1 == null || r2 == null) {
        logger.error("Highlight ref cache returned null");
        return false;
    }
    Test.assertEqual(true, r1.equals(r2));
    var bad = new WatchFaceConfig.ComplicationRef();
    bad.uniqueIdentifier = 99;
    bad.complicationId = null;
    if (view.getHighlightDrawableRef(bad) != null) {
        logger.error("Invalid highlight slot should return null");
        return false;
    }
    view.cleanup();
    return true;
}
