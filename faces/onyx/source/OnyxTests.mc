import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Test;
import Toybox.Weather;

// Run No Evil unit test suite for Onyx (automatically stripped from release builds).
(:test)
function testAllStyleLayoutsInsideBezelAndNonOverlapping(logger as Test.Logger) as Boolean {
    var styles = [
        Cfg.STYLE_TOURBILLON,
        Cfg.STYLE_CERAMIC,
        Cfg.STYLE_GRAND_DIGITAL,
        Cfg.STYLE_SKELETON,
        Cfg.STYLE_BLACK_TOURBILLON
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
                    logger.error("Onyx style " + styles[s] + " slot " + (i + 1) + " exceeds bezel radius");
                    return false;
                }
            }

            // Verify center of register hit-tests to exact 1-based slot id (1..5)
            var hit = TileLayout.hitTest(rects, x0 + r[2] / 2, y0 + r[3] / 2);
            if (hit != (i + 1)) {
                logger.error("Hit-test mismatch style " + styles[s] + " slot " + (i + 1));
                return false;
            }

            // Verify zero overlap with every other register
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
        // Center point (227, 227) must lie outside all 5 registers
        if (TileLayout.hitTest(rects, 227, 227) != null) {
            logger.error("Center point hit a register in style " + styles[s]);
            return false;
        }
    }
    return true;
}

(:test)
function testStylePureBlackAndColorGuards(logger as Test.Logger) as Boolean {
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(null));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(0));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(-2));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(99));
    Test.assertEqual(Cfg.STYLE_TOURBILLON, Cfg.clampStyle(1));
    Test.assertEqual(Cfg.STYLE_CERAMIC, Cfg.clampStyle(2));
    Test.assertEqual(Cfg.STYLE_GRAND_DIGITAL, Cfg.clampStyle(3));
    Test.assertEqual(Cfg.STYLE_SKELETON, Cfg.clampStyle(4));
    Test.assertEqual(Cfg.STYLE_BLACK_TOURBILLON, Cfg.clampStyle(5));

    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_TOURBILLON));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_CERAMIC));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_GRAND_DIGITAL));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_SKELETON));
    Test.assertEqual(true, Cfg.isPureBlackStyle(Cfg.STYLE_BLACK_TOURBILLON));

    Test.assertEqual(Cfg.STYLE_TOURBILLON, Cfg.baseLayoutStyle(Cfg.STYLE_BLACK_TOURBILLON));

    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_TOURBILLON));
    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_CERAMIC));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_GRAND_DIGITAL));
    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_SKELETON));
    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_BLACK_TOURBILLON));

    Test.assertEqual(Cfg.DEFAULT_ACCENT, Cfg.safeColor(null, Cfg.DEFAULT_ACCENT));
    Test.assertEqual(0xE6C173, Cfg.safeColor(0xFFE6C173, Cfg.DEFAULT_ACCENT));
    return true;
}

(:test)
function testHarmonicPalettesAndThemes(logger as Test.Logger) as Boolean {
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

    var customSec = Cfg.harmonicSecondary(0x446688);
    if (customSec < 0 || customSec > 0xFFFFFF) {
        logger.error("Fallback harmonic color out of 24-bit RGB bounds");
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
    for (var t = Cfg.THEME_CHAMPAGNE; t <= Cfg.THEME_RUBY; t++) {
        var pal = Cfg.themeColors(t);
        if (pal == null || pal.size() != 3) {
            logger.error("Missing companion color theme " + t);
            return false;
        }
    }
    return true;
}

(:test)
function testBlackTourbillonConfigAndEditorHighlight(logger as Test.Logger) as Boolean {
    var view = new FaceView(true, null);

    var cfg = new WatchFaceConfig.Settings();
    cfg.styleId = Cfg.STYLE_BLACK_TOURBILLON;
    var accCol = new WatchFaceConfig.Color();
    accCol.color = 0xE6C173;
    var dataCol = new WatchFaceConfig.Color();
    dataCol.color = 0xF6F2E9;
    cfg.accentColor = accCol;
    cfg.complicationColor = dataCol;
    view.applyWatchFaceConfig(cfg, null);

    Test.assertEqual(Cfg.STYLE_BLACK_TOURBILLON, view.getStyle());
    Test.assertEqual(true, view.isPureBlackMode());
    Test.assertEqual(0xE6C173, view.getAccentColor());
    Test.assertEqual(0xC7D4E6, view.getSecondaryColor());
    Test.assertEqual(0xF6F2E9, view.getDataColor());

    // Hit-test Slot 1 (Top Crown: 157..297, 64..102) and Slot 4 (Lower-Left: 76..168, 274..334)
    Test.assertEqual(1, view.hitTestSlot(227, 82));
    Test.assertEqual(4, view.hitTestSlot(120, 304));

    var cref = new WatchFaceConfig.ComplicationRef();
    cref.uniqueIdentifier = 1;
    cref.complicationId = new Complications.Id(Complications.COMPLICATION_TYPE_BATTERY);
    var href = view.getHighlightDrawableRef(cref);
    if (href == null) {
        logger.error("Highlight drawable ref was null for AMOLED Black Tourbillon slot 1");
        return false;
    }

    // Switch back to Rich Tourbillon -> pure black turns off
    cfg.styleId = Cfg.STYLE_TOURBILLON;
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(false, view.isPureBlackMode());
    view.cleanup();
    return true;
}

(:test)
function testClockAndComplicationFormatting(logger as Test.Logger) as Boolean {
    Test.assertEqual("23:59", ComplicationStore.fmtClock(23, 59, true));
    Test.assertEqual("11:59", ComplicationStore.fmtClock(23, 59, false));
    Test.assertEqual("00:00", ComplicationStore.fmtClock(0, 0, true));
    Test.assertEqual("12:00", ComplicationStore.fmtClock(0, 0, false));
    Test.assertEqual("--", ComplicationStore.fmtSecondsOfDay(-1, true));

    var b86 = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_BATTERY, 86, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("86%", b86[0]);
    Test.assertEqual("PWR", b86[1]);
    Test.assertEqual(false, b86[3]);
    Test.assertEqual(Cfg.ICON_BATT, b86[4]);

    var bLow = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_BATTERY, 18, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual(true, bLow[3]);

    var s8k = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_STEPS, 8420, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("8.4K", s8k[0]);
    Test.assertEqual("STEPS", s8k[1]);

    var tF = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE, 20.0, Complications.UNIT_TEMPERATURE, null, null, null,
        true, false, false, true, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("68°", tF[0]);

    var wClr = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_CURRENT_WEATHER, Weather.CONDITION_CLEAR, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("CLEAR", wClr[0]);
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
function testReadabilityContrastAcrossAllStylesAndPalettes(logger as Test.Logger) as Boolean {
    // Verify raised label base stays bright enough for 454x454 AMOLED legibility
    var mr = (Cfg.MUTED_LABEL >> 16) & 0xFF;
    var mg = (Cfg.MUTED_LABEL >> 8) & 0xFF;
    var mb = Cfg.MUTED_LABEL & 0xFF;
    var mAvg = (mr + mg + mb) / 3;
    if (mAvg < 175) {
        logger.error("MUTED_LABEL too dim for AMOLED legibility: avg=" + mAvg);
        return false;
    }

    var styles = [
        Cfg.STYLE_TOURBILLON,
        Cfg.STYLE_CERAMIC,
        Cfg.STYLE_GRAND_DIGITAL,
        Cfg.STYLE_SKELETON,
        Cfg.STYLE_BLACK_TOURBILLON
    ];
    var view = new FaceView(true, null);
    var cfg = new WatchFaceConfig.Settings();
    var dataCol = new WatchFaceConfig.Color();
    dataCol.color = Cfg.DEFAULT_DATA;
    cfg.complicationColor = dataCol;

    for (var s = 0; s < styles.size(); s++) {
        cfg.styleId = styles[s];
        for (var i = 0; i < Cfg.ACCENT_PALETTE.size(); i++) {
            var accCol = new WatchFaceConfig.Color();
            accCol.color = Cfg.ACCENT_PALETTE[i] as Number;
            cfg.accentColor = accCol;
            view.applyWatchFaceConfig(cfg, null);
            var lbl = view.getLabelColor();
            var lr = (lbl >> 16) & 0xFF;
            var lg = (lbl >> 8) & 0xFF;
            var lb = lbl & 0xFF;
            var lAvg = (lr + lg + lb) / 3;
            if (lAvg < 170) {
                logger.error("Label color too dim for style " + styles[s] + " accent idx " + i + ": avg=" + lAvg);
                view.cleanup();
                return false;
            }
        }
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
