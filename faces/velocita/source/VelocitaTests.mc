import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Test;
import Toybox.Weather;

// Run No Evil unit test suite for Velocita (automatically stripped from release builds).
(:test)
function testAllStyleLayoutsInsideBezelAndNonOverlapping(logger as Test.Logger) as Boolean {
    var styles = [
        Cfg.STYLE_APEX,
        Cfg.STYLE_PITWALL,
        Cfg.STYLE_AVIONICS,
        Cfg.STYLE_CHRONO_GT,
        Cfg.STYLE_BLACK_PITWALL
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

            // Verify all 4 corners lie strictly inside circular bezel safety radius (r <= 212)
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

            // Center of pod hit-tests to exact slot id (1..6)
            var hit = TileLayout.hitTest(rects, x0 + r[2] / 2, y0 + r[3] / 2);
            if (hit != (i + 1)) {
                logger.error("Hit-test mismatch style " + styles[s] + " slot " + (i + 1));
                return false;
            }

            // Zero overlap with every other pod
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

        // Center point (227, 227) must sit outside all pods
        if (TileLayout.hitTest(rects, 227, 227) != null) {
            logger.error("Center point hit a pod in style " + styles[s]);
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
    Test.assertEqual(Cfg.STYLE_APEX, Cfg.clampStyle(1));
    Test.assertEqual(Cfg.STYLE_PITWALL, Cfg.clampStyle(2));
    Test.assertEqual(Cfg.STYLE_AVIONICS, Cfg.clampStyle(3));
    Test.assertEqual(Cfg.STYLE_CHRONO_GT, Cfg.clampStyle(4));
    Test.assertEqual(Cfg.STYLE_BLACK_PITWALL, Cfg.clampStyle(5));

    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_APEX));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_PITWALL));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_AVIONICS));
    Test.assertEqual(false, Cfg.isPureBlackStyle(Cfg.STYLE_CHRONO_GT));
    Test.assertEqual(true, Cfg.isPureBlackStyle(Cfg.STYLE_BLACK_PITWALL));

    Test.assertEqual(Cfg.STYLE_PITWALL, Cfg.baseLayoutStyle(Cfg.STYLE_BLACK_PITWALL));

    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_APEX));
    Test.assertEqual(true, Cfg.isAnalogStyle(Cfg.STYLE_CHRONO_GT));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_PITWALL));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_AVIONICS));
    Test.assertEqual(false, Cfg.isAnalogStyle(Cfg.STYLE_BLACK_PITWALL));

    Test.assertEqual(Cfg.DEFAULT_ACCENT, Cfg.safeColor(null, Cfg.DEFAULT_ACCENT));
    Test.assertEqual(0x112233, Cfg.safeColor(0xFF112233, Cfg.DEFAULT_ACCENT));
    return true;
}

(:test)
function testHarmonicPalettesAndThemes(logger as Test.Logger) as Boolean {
    // Exact 16 curated motorsport accent colors paired with distinct harmonic secondaries
    Test.assertEqual(16, Cfg.ACCENT_PALETTE.size());
    Test.assertEqual(16, Cfg.SECONDARY_PALETTE.size());

    for (var i = 0; i < Cfg.ACCENT_PALETTE.size(); i++) {
        var acc = Cfg.ACCENT_PALETTE[i] as Number;
        var expected = Cfg.SECONDARY_PALETTE[i] as Number;
        var sec = Cfg.harmonicSecondary(acc);
        Test.assertEqual(expected, sec);
        if (sec == acc) {
            logger.error("Accent index " + i + " matched its own harmonic secondary");
            return false;
        }
    }

    var customSec = Cfg.harmonicSecondary(0x336699);
    if (customSec < 0 || customSec > 0xFFFFFF) {
        logger.error("Fallback harmonic color out of 24-bit RGB bounds");
        return false;
    }

    // Companion themes: On-watch (0) and Pure AMOLED Black (7) defer colors to on-watch config
    if (Cfg.themeColors(Cfg.THEME_ON_WATCH) != null) {
        logger.error("Expected null themeColors for THEME_ON_WATCH");
        return false;
    }
    if (Cfg.themeColors(Cfg.THEME_PURE_BLACK) != null) {
        logger.error("Expected null themeColors for THEME_PURE_BLACK");
        return false;
    }
    for (var t = Cfg.THEME_SCUDERIA; t <= Cfg.THEME_GOLD; t++) {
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

    // Switch to AMOLED Black Pitwall with Telemetry Cyan accent & Pure White data
    var cfg = new WatchFaceConfig.Settings();
    cfg.styleId = Cfg.STYLE_BLACK_PITWALL;
    var accCol = new WatchFaceConfig.Color();
    accCol.color = 0x00E5FF;
    var dataCol = new WatchFaceConfig.Color();
    dataCol.color = 0xFFFFFF;
    cfg.accentColor = accCol;
    cfg.complicationColor = dataCol;
    view.applyWatchFaceConfig(cfg, null);

    Test.assertEqual(Cfg.STYLE_BLACK_PITWALL, view.getStyle());
    Test.assertEqual(true, view.isPureBlackMode());
    Test.assertEqual(0x00E5FF, view.getAccentColor());
    Test.assertEqual(0x389BFF, view.getSecondaryColor());
    Test.assertEqual(0xFFFFFF, view.getDataColor());

    // Hit-test Slot 3 (Pitwall Row 1 Center: x=170..284, y=234..294)
    Test.assertEqual(3, view.hitTestSlot(227, 264));

    // Verify highlight drawable ref builds cleanly for Chrono GT slot 1
    cfg.styleId = Cfg.STYLE_CHRONO_GT;
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(false, view.isPureBlackMode());
    Test.assertEqual(1, view.hitTestSlot(227, 80));

    var cref = new WatchFaceConfig.ComplicationRef();
    cref.uniqueIdentifier = 1;
    cref.complicationId = new Complications.Id(Complications.COMPLICATION_TYPE_BATTERY);
    var href = view.getHighlightDrawableRef(cref);
    if (href == null) {
        logger.error("Highlight drawable ref was null for Chrono GT slot 1");
        return false;
    }

    // Verify Avionics HUD highlight drawable ref as well
    cfg.styleId = Cfg.STYLE_AVIONICS;
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(3, view.hitTestSlot(69, 220));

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

    var hr = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_HEART_RATE, 145, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("145", hr[0]);
    Test.assertEqual("HR", hr[1]);
    Test.assertEqual(Cfg.ICON_HR, hr[4]);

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
        Complications.COMPLICATION_TYPE_INVALID, 5000.0, Complications.UNIT_DISTANCE, "Lap", "Lap Dist", [0.0, 10000.0],
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("5.0k", custom[0]);
    Test.assertEqual("LAP", custom[1]);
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
function testAmoledReadabilityLabelContrast(logger as Test.Logger) as Boolean {
    var base = Cfg.MUTED_LABEL;
    var baseLum = ((base >> 16) & 0xFF) * 0.299 + ((base >> 8) & 0xFF) * 0.587 + (base & 0xFF) * 0.114;
    if (baseLum < 180.0) {
        logger.error("MUTED_LABEL luminance too low for 454x454 AMOLED: " + baseLum);
        return false;
    }

    for (var i = 0; i < Cfg.ACCENT_PALETTE.size(); i++) {
        var acc = Cfg.ACCENT_PALETTE[i] as Number;
        var sec = Cfg.harmonicSecondary(acc);

        var lblCarbon = Cfg.lerp(base, sec, 0.18);
        var lumC = ((lblCarbon >> 16) & 0xFF) * 0.299 + ((lblCarbon >> 8) & 0xFF) * 0.587 + (lblCarbon & 0xFF) * 0.114;
        if (lumC < 150.0) {
            logger.error("Carbon label luminance too low for palette " + i + ": " + lumC);
            return false;
        }

        var lblBlack = Cfg.lerp(Cfg.lerp(base, 0xFFFFFF, 0.16), sec, 0.14);
        var lumB = ((lblBlack >> 16) & 0xFF) * 0.299 + ((lblBlack >> 8) & 0xFF) * 0.587 + (lblBlack & 0xFF) * 0.114;
        if (lumB < 165.0) {
            logger.error("Pure-black label luminance too low for palette " + i + ": " + lumB);
            return false;
        }

        var muted68 = Cfg.dim(lblBlack, 0.80);
        var lumM = ((muted68 >> 16) & 0xFF) * 0.299 + ((muted68 >> 8) & 0xFF) * 0.587 + (muted68 & 0xFF) * 0.114;
        if (lumM < 130.0) {
            logger.error("Secondary micro-label luminance too low for palette " + i + ": " + lumM);
            return false;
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
