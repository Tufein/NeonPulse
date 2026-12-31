import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Test;
import Toybox.Weather;

// Run No Evil unit test suite for Prisma (stripped automatically from release builds).
(:test)
function testAllStyleLayoutsInsideBezelAndNonOverlapping(logger as Test.Logger) as Boolean {
    var styles = [
        Cfg.STYLE_EDITORIAL,
        Cfg.STYLE_STAINED,
        Cfg.STYLE_WAVE,
        Cfg.STYLE_FACET,
        Cfg.STYLE_BLACK_PRISM
    ];
    var rects = [
        [0, 0, 0, 0, 0, 0],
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

            // Verify all 4 corners lie strictly inside safe circular bezel radius (212 px)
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

            // Verify center of tile hit-tests to exact slot id (1..6)
            var hit = TileLayout.hitTest(rects, x0 + r[2] / 2, y0 + r[3] / 2);
            if (hit != (i + 1)) {
                logger.error("Hit-test mismatch style " + styles[s] + " slot " + (i + 1));
                return false;
            }

            // Verify zero overlap with every other tile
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
        // Center point (227, 227) must lie outside all tiles
        if (TileLayout.hitTest(rects, 227, 227) != null) {
            logger.error("Center point hit a tile in style " + styles[s]);
            return false;
        }
    }
    return true;
}

(:test)
function testStylePureBlackAndColorGuards(logger as Test.Logger) as Boolean {
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(null));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(0));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(-3));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(99));
    Test.assertEqual(Cfg.STYLE_EDITORIAL, Cfg.clampStyle(1));
    Test.assertEqual(Cfg.STYLE_STAINED, Cfg.clampStyle(2));
    Test.assertEqual(Cfg.STYLE_WAVE, Cfg.clampStyle(3));
    Test.assertEqual(Cfg.STYLE_FACET, Cfg.clampStyle(4));
    Test.assertEqual(Cfg.STYLE_BLACK_PRISM, Cfg.clampStyle(5));

    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_EDITORIAL));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_STAINED));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_WAVE));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_FACET));
    Test.assertEqual(true, Cfg.isPureBlackStyle(Cfg.STYLE_BLACK_PRISM));

    Test.assertEqual(Cfg.STYLE_EDITORIAL, Cfg.baseLayoutStyle(Cfg.STYLE_BLACK_PRISM));
    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_FACET));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_EDITORIAL));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_STAINED));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_WAVE));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_BLACK_PRISM));

    Test.assertEqual(Cfg.DEFAULT_ACCENT, Cfg.safeColor(null, Cfg.DEFAULT_ACCENT));
    Test.assertEqual(0x00F0FF, Cfg.safeColor(0xFF00F0FF, Cfg.DEFAULT_ACCENT));
    return true;
}

(:test)
function testTriSpectralPalettesAndThemes(logger as Test.Logger) as Boolean {
    Test.assertEqual(16, Cfg.ACCENT_PALETTE.size());
    Test.assertEqual(16, Cfg.SECONDARY_PALETTE.size());
    Test.assertEqual(16, Cfg.TERTIARY_PALETTE.size());

    for (var i = 0; i < Cfg.ACCENT_PALETTE.size(); i++) {
        var acc = Cfg.ACCENT_PALETTE[i] as Number;
        var sec = Cfg.harmonicSecondary(acc);
        var tert = Cfg.harmonicTertiary(acc);
        Test.assertEqual(Cfg.SECONDARY_PALETTE[i], sec);
        Test.assertEqual(Cfg.TERTIARY_PALETTE[i], tert);
        if (sec == acc || tert == acc || sec == tert) {
            logger.error("Tri-spectral collision at accent index " + i);
            return false;
        }
    }

    var customSec = Cfg.harmonicSecondary(0x226688);
    var customTert = Cfg.harmonicTertiary(0x226688);
    if (customSec < 0 || customSec > 0xFFFFFF || customTert < 0 || customTert > 0xFFFFFF) {
        logger.error("Fallback spectral color out of 24-bit RGB bounds");
        return false;
    }

    if (Cfg.themeColors(Cfg.THEME_ON_WATCH) != null) {
        logger.error("Expected null themeColors for THEME_ON_WATCH");
        return false;
    }
    if (Cfg.themeColors(Cfg.THEME_PURE_BLACK) != null) {
        logger.error("Expected null themeColors for THEME_PURE_BLACK");
        return false;
    }
    for (var t = Cfg.THEME_PRISM_CYAN; t <= Cfg.THEME_LASER_CORAL; t++) {
        var pal = Cfg.themeColors(t);
        if (pal == null || pal.size() != 4) {
            logger.error("Missing companion tri-spectral theme " + t);
            return false;
        }
    }
    return true;
}

(:test)
function testBlackPrismConfigAndEditorHighlight(logger as Test.Logger) as Boolean {
    var view = new FaceView(true, null);

    var cfg = new WatchFaceConfig.Settings();
    cfg.styleId = Cfg.STYLE_BLACK_PRISM;
    var accCol = new WatchFaceConfig.Color();
    accCol.color = 0x00F0FF;
    var dataCol = new WatchFaceConfig.Color();
    dataCol.color = 0xFFFFFF;
    cfg.accentColor = accCol;
    cfg.complicationColor = dataCol;
    view.applyWatchFaceConfig(cfg, null);

    Test.assertEqual(Cfg.STYLE_BLACK_PRISM, view.getStyle());
    Test.assertEqual(true, view.isPureBlackMode());
    Test.assertEqual(0x00F0FF, view.getAccentColor());
    Test.assertEqual(0x8A5CFF, view.getSecondaryColor());
    Test.assertEqual(0xFF3DA6, view.getTertiaryColor());
    Test.assertEqual(0xFFFFFF, view.getDataColor());

    // Hit-test Slot 1 Crown Capsule (x=145..309, y=60..102)
    Test.assertEqual(1, view.hitTestSlot(227, 81));

    // Switch to Facet Chrono and verify chamfered highlight drawable
    cfg.styleId = Cfg.STYLE_FACET;
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(false, view.isPureBlackMode());
    Test.assertEqual(2, view.hitTestSlot(78, 200));

    var cref = new WatchFaceConfig.ComplicationRef();
    cref.uniqueIdentifier = 2;
    cref.complicationId = new Complications.Id(Complications.COMPLICATION_TYPE_STEPS);
    var href = view.getHighlightDrawableRef(cref);
    if (href == null) {
        logger.error("Highlight drawable ref was null for Facet Chrono slot 2");
        return false;
    }

    view.cleanup();
    return true;
}

(:test)
function testClockBoundaryFormatting(logger as Test.Logger) as Boolean {
    Test.assertEqual("23:59", ComplicationStore.fmtClock(23, 59, true));
    Test.assertEqual("11:59", ComplicationStore.fmtClock(23, 59, false));
    Test.assertEqual("00:00", ComplicationStore.fmtClock(0, 0, true));
    Test.assertEqual("12:00", ComplicationStore.fmtClock(0, 0, false));
    Test.assertEqual("12:00", ComplicationStore.fmtClock(12, 0, true));
    Test.assertEqual("12:00", ComplicationStore.fmtClock(12, 0, false));

    Test.assertEqual("06:30", ComplicationStore.fmtSecondsOfDay(6 * 3600 + 30 * 60, true));
    Test.assertEqual("6:30", ComplicationStore.fmtSecondsOfDay(6 * 3600 + 30 * 60, false));
    Test.assertEqual("--", ComplicationStore.fmtSecondsOfDay(-1, true));
    return true;
}

(:test)
function testComplicationFormattingEdgeCases(logger as Test.Logger) as Boolean {
    var b100 = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_BATTERY, 100, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("100%", b100[0]);
    Test.assertEqual("BAT", b100[1]);
    Test.assertEqual(false, b100[3]);
    Test.assertEqual(Cfg.ICON_BATT, b100[4]);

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

    var s99 = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_STEPS, 99999, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("99K", s99[0]);
    Test.assertEqual("STEPS", s99[1]);

    var tF = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE, 20.0, Complications.UNIT_TEMPERATURE, null, null, null,
        true, false, false, true, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("68°", tF[0]);

    var wStorm = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_CURRENT_WEATHER, Weather.CONDITION_THUNDERSTORMS, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("STORM", wStorm[0]);

    var custom = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_INVALID, 5000.0, Complications.UNIT_DISTANCE, "Prism", "Prism Dist", [0.0, 10000.0],
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("5.0k", custom[0]);
    Test.assertEqual("PRISM", custom[1]);
    return true;
}

(:test)
function testMissingAndInvalidComplicationsSafe(logger as Test.Logger) as Boolean {
    var rNull = ComplicationStore.readLive(null, true, 2400, 190);
    Test.assertEqual("--", rNull[0]);
    Test.assertEqual("EMPTY", rNull[1]);
    Test.assertEqual(Cfg.ICON_NONE, rNull[4]);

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
    if (Cfg.FONT_TILE_LBL < 16.0 || Cfg.FONT_TILE_VAL < 26.0 || Cfg.FONT_TILE_VAL_COMPACT < 22.0 ||
        Cfg.FONT_DATE < 18.5 || Cfg.FONT_SEC < 23.0 || Cfg.FONT_INSET_TIME < 29.0) {
        logger.error("Readability font constant below AMOLED threshold");
        return false;
    }

    var mr = (Cfg.MUTED_LABEL >> 16) & 0xFF;
    var mg = (Cfg.MUTED_LABEL >> 8) & 0xFF;
    var mb = Cfg.MUTED_LABEL & 0xFF;
    if ((mr + mg + mb) / 3 < 0xC0) {
        logger.error("MUTED_LABEL contrast too dim for AMOLED legibility");
        return false;
    }

    var view = new FaceView(true, null);
    var cfg = new WatchFaceConfig.Settings();
    var accCol = new WatchFaceConfig.Color();
    accCol.color = 0x00F0FF;
    var dataCol = new WatchFaceConfig.Color();
    dataCol.color = 0xFFFFFF;
    cfg.accentColor = accCol;
    cfg.complicationColor = dataCol;

    cfg.styleId = Cfg.STYLE_EDITORIAL;
    view.applyWatchFaceConfig(cfg, null);
    var richLbl = view.getLabelColor();
    var richSum = ((richLbl >> 16) & 0xFF) + ((richLbl >> 8) & 0xFF) + (richLbl & 0xFF);
    if (richSum <= 0 || view.getMutedDim65() <= 0) {
        logger.error("Rich style label/muted colors invalid");
        return false;
    }

    cfg.styleId = Cfg.STYLE_BLACK_PRISM;
    view.applyWatchFaceConfig(cfg, null);
    var blkLbl = view.getLabelColor();
    var blkSum = ((blkLbl >> 16) & 0xFF) + ((blkLbl >> 8) & 0xFF) + (blkLbl & 0xFF);
    if (blkSum < richSum) {
        logger.error("Pure black mode label color should stay at least as bright as rich mode");
        return false;
    }

    view.cleanup();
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
