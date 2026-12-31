import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Test;
import Toybox.Weather;

// Run No Evil unit test suite for Mosaic (stripped automatically from release builds).
(:test)
function testAllStyleLayoutsInsideBezelAndNonOverlapping(logger as Test.Logger) as Boolean {
    var styles = [
        Cfg.STYLE_STUDIO,
        Cfg.STYLE_GRID,
        Cfg.STYLE_CHRONO,
        Cfg.STYLE_MINIMAL,
        Cfg.STYLE_BLACK_STUDIO,
        Cfg.STYLE_BLACK_GRID,
        Cfg.STYLE_BLACK_CHRONO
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

            // Verify all 4 corners lie inside safe circular bezel radius (212 px)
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
        // Center point (227, 227) must not collide with any tile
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
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(-5));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(99));
    Test.assertEqual(Cfg.STYLE_STUDIO, Cfg.clampStyle(1));
    Test.assertEqual(Cfg.STYLE_GRID, Cfg.clampStyle(2));
    Test.assertEqual(Cfg.STYLE_CHRONO, Cfg.clampStyle(3));
    Test.assertEqual(Cfg.STYLE_MINIMAL, Cfg.clampStyle(4));
    Test.assertEqual(Cfg.STYLE_BLACK_STUDIO, Cfg.clampStyle(5));
    Test.assertEqual(Cfg.STYLE_BLACK_GRID, Cfg.clampStyle(6));
    Test.assertEqual(Cfg.STYLE_BLACK_CHRONO, Cfg.clampStyle(7));

    // Verify dedicated Full AMOLED Black classification and base layout mapping
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_STUDIO));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_GRID));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_CHRONO));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_MINIMAL));
    Test.assertEqual(true, Cfg.isPureBlackStyle(Cfg.STYLE_BLACK_STUDIO));
    Test.assertEqual(true, Cfg.isPureBlackStyle(Cfg.STYLE_BLACK_GRID));
    Test.assertEqual(true, Cfg.isPureBlackStyle(Cfg.STYLE_BLACK_CHRONO));

    Test.assertEqual(Cfg.STYLE_STUDIO, Cfg.baseLayoutStyle(Cfg.STYLE_BLACK_STUDIO));
    Test.assertEqual(Cfg.STYLE_GRID, Cfg.baseLayoutStyle(Cfg.STYLE_BLACK_GRID));
    Test.assertEqual(Cfg.STYLE_CHRONO, Cfg.baseLayoutStyle(Cfg.STYLE_BLACK_CHRONO));

    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_STUDIO));
    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_CHRONO));
    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_BLACK_STUDIO));
    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_BLACK_CHRONO));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_GRID));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_MINIMAL));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_BLACK_GRID));

    Test.assertEqual(Cfg.DEFAULT_ACCENT, Cfg.safeColor(null, Cfg.DEFAULT_ACCENT));
    Test.assertEqual(0x112233, Cfg.safeColor(0xFF112233, Cfg.DEFAULT_ACCENT));
    return true;
}

(:test)
function testHarmonicPalettesAndThemes(logger as Test.Logger) as Boolean {
    // All 18 curated accent colors have paired distinct secondary colors
    Test.assertEqual(18, Cfg.ACCENT_PALETTE.size());
    Test.assertEqual(18, Cfg.SECONDARY_PALETTE.size());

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

    // Fallback harmonic shift for arbitrary custom color stays within 24-bit RGB
    var customSec = Cfg.harmonicSecondary(0x336699);
    if (customSec < 0 || customSec > 0xFFFFFF) {
        logger.error("Fallback harmonic color out of 24-bit RGB bounds");
        return false;
    }

    // Companion themes: On-watch (0) and Pure AMOLED Black (8) defer colors to on-watch selection
    if (Cfg.themeColors(Cfg.THEME_ON_WATCH) != null) {
        logger.error("Expected null themeColors for THEME_ON_WATCH");
        return false;
    }
    if (Cfg.themeColors(Cfg.THEME_PURE_BLACK) != null) {
        logger.error("Expected null themeColors for THEME_PURE_BLACK");
        return false;
    }
    for (var t = Cfg.THEME_AURORA_TEAL; t <= Cfg.THEME_TITANIUM_MONO; t++) {
        var pal = Cfg.themeColors(t);
        if (pal == null || pal.size() != 3) {
            logger.error("Missing companion color theme " + t);
            return false;
        }
    }
    return true;
}

(:test)
function testBlackStyleConfigAndEditorHighlight(logger as Test.Logger) as Boolean {
    var view = new FaceView(true, null);

    // Switch to AMOLED Black Studio with Royal Violet accent & Warm Sand data color
    var cfg = new WatchFaceConfig.Settings();
    cfg.styleId = Cfg.STYLE_BLACK_STUDIO;
    var accCol = new WatchFaceConfig.Color();
    accCol.color = 0x9B6BFF;
    var dataCol = new WatchFaceConfig.Color();
    dataCol.color = 0xF5E4C3;
    cfg.accentColor = accCol;
    cfg.complicationColor = dataCol;
    view.applyWatchFaceConfig(cfg, null);

    Test.assertEqual(Cfg.STYLE_BLACK_STUDIO, view.getStyle());
    Test.assertEqual(true, view.isPureBlackMode());
    Test.assertEqual(0x9B6BFF, view.getAccentColor());
    Test.assertEqual(0xE066FF, view.getSecondaryColor());
    Test.assertEqual(0xF5E4C3, view.getDataColor());

    // Hit-test Slot 3 (Right Wing in Studio/AMOLED Black Studio: x=332..422, y=156..252)
    Test.assertEqual(3, view.hitTestSlot(376, 204));

    // Verify editor highlight drawable builds cleanly for AMOLED Black Chrono as well
    cfg.styleId = Cfg.STYLE_BLACK_CHRONO;
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(true, view.isPureBlackMode());
    Test.assertEqual(1, view.hitTestSlot(227, 83));

    var cref = new WatchFaceConfig.ComplicationRef();
    cref.uniqueIdentifier = 1;
    cref.complicationId = new Complications.Id(Complications.COMPLICATION_TYPE_BATTERY);
    var href = view.getHighlightDrawableRef(cref);
    if (href == null) {
        logger.error("Highlight drawable ref was null for AMOLED Black Chrono slot 1");
        return false;
    }

    // Switch back to Rich Studio Hybrid -> pure black turns off
    cfg.styleId = Cfg.STYLE_STUDIO;
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(false, view.isPureBlackMode());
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

    // Sunrise/sunset seconds-of-day & invalid/negative fallback
    Test.assertEqual("06:30", ComplicationStore.fmtSecondsOfDay(6 * 3600 + 30 * 60, true));
    Test.assertEqual("6:30", ComplicationStore.fmtSecondsOfDay(6 * 3600 + 30 * 60, false));
    Test.assertEqual("23:59", ComplicationStore.fmtSecondsOfDay(23 * 3600 + 59 * 60, true));
    Test.assertEqual("--", ComplicationStore.fmtSecondsOfDay(-1, true));
    return true;
}

(:test)
function testComplicationFormattingEdgeCases(logger as Test.Logger) as Boolean {
    // 100% battery + 20% low battery warning + charging override + icon checks
    var b100 = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_BATTERY, 100, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("100%", b100[0]);
    Test.assertEqual("BAT", b100[1]);
    Test.assertEqual(false, b100[3]);
    Test.assertEqual(Cfg.ICON_BATT, b100[4]);

    var bLow = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_BATTERY, 20, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("20%", bLow[0]);
    Test.assertEqual(true, bLow[3]);

    var bChg = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_BATTERY, 15, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, true
    );
    Test.assertEqual("CHG", bChg[1]);
    Test.assertEqual(false, bChg[3]);

    // 99999 steps & 0 steps
    var s99 = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_STEPS, 99999, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("99K", s99[0]);
    Test.assertEqual("STEPS", s99[1]);
    Test.assertEqual(Cfg.ICON_STEPS, s99[4]);

    var s0 = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_STEPS, 0, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("0", s0[0]);

    // Unknown sunrise (null value)
    var srNull = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_SUNRISE, null, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("--", srNull[0]);
    Test.assertEqual("RISE", srNull[1]);
    Test.assertEqual(Cfg.ICON_TIME, srNull[4]);

    // Temperature C vs F + Weather enum formatting
    var tC = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE, 20.0, Complications.UNIT_TEMPERATURE, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("20°", tC[0]);
    Test.assertEqual(Cfg.ICON_TEMP, tC[4]);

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
    Test.assertEqual(Cfg.ICON_WEATHER, wStorm[4]);

    // Third-party Connect IQ complication with custom shortLabel, UNIT_DISTANCE, and ranges
    var custom = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_INVALID, 5000.0, Complications.UNIT_DISTANCE, "Trail", "Trail Distance", [0.0, 10000.0],
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("5.0k", custom[0]);
    Test.assertEqual("TRAIL", custom[1]);
    Test.assertEqual(Cfg.ICON_TREND, custom[4]);
    return true;
}

(:test)
function testMissingAndInvalidComplicationsSafe(logger as Test.Logger) as Boolean {
    // Null complication ID
    var rNull = ComplicationStore.readLive(null, true, 2400, 190);
    Test.assertEqual("--", rNull[0]);
    Test.assertEqual("EMPTY", rNull[1]);
    Test.assertEqual(Cfg.ICON_NONE, rNull[4]);

    // Invalid complication ID triggers ComplicationNotFoundException internally and falls back safely
    var invalidId = new Complications.Id(Complications.COMPLICATION_TYPE_INVALID);
    var rInv = ComplicationStore.readLive(invalidId, true, 2400, 190);
    Test.assertEqual("--", rInv[0]);

    // Launching invalid complication must fail gracefully and return false without throwing
    var view = new FaceView(false, null);
    var del = new FaceDelegate(view, false);
    var launched = del.launchComplication(invalidId);
    Test.assertEqual(false, launched);

    // WatchFaceConfig.Settings with all null / out-of-range values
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
function testReadabilityFontsContrastAndTileClearance(logger as Test.Logger) as Boolean {
    // Verify readability font floor for 454x454 AMOLED wrist legibility
    if (Cfg.FONT_TILE_LBL < 16.0 || Cfg.FONT_TILE_VAL < 26.0 ||
        Cfg.FONT_TILE_VAL_COMPACT < 22.0 || Cfg.FONT_DATE < 19.0 ||
        Cfg.FONT_SEC < 23.0 || Cfg.FONT_INSET_TIME < 31.0) {
        logger.error("Readability font size fell below 454x454 AMOLED floor");
        return false;
    }

    // Verify MUTED_LABEL brightness stays crisp against both #000000 and rich tile fill
    var mr = (Cfg.MUTED_LABEL >> 16) & 0xFF;
    var mg = (Cfg.MUTED_LABEL >> 8) & 0xFF;
    var mb = Cfg.MUTED_LABEL & 0xFF;
    var avg = (mr + mg + mb) / 3;
    if (avg < 175) {
        logger.error("MUTED_LABEL average channel brightness too low: " + avg);
        return false;
    }

    // Verify every tile in all 7 styles has sufficient height for font + bar clearance
    var styles = [
        Cfg.STYLE_STUDIO, Cfg.STYLE_GRID, Cfg.STYLE_CHRONO, Cfg.STYLE_MINIMAL,
        Cfg.STYLE_BLACK_STUDIO, Cfg.STYLE_BLACK_GRID, Cfg.STYLE_BLACK_CHRONO
    ];
    var rects = [
        [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0],
        [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0]
    ];
    for (var s = 0; s < styles.size(); s++) {
        TileLayout.fillScaled(styles[s], 454, rects);
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var r = rects[i];
            var h = r[3];
            var variant = r[5];
            var minH = (variant == 1) ? 38 : ((variant == 4) ? 46 : 56);
            if (h < minH) {
                logger.error("Style " + styles[s] + " slot " + (i + 1) + " height too cramped: " + h);
                return false;
            }
        }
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
