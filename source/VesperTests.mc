import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Test;
import Toybox.WatchUi;

// Run No Evil unit test suite for Vesper flagship (stripped automatically from release builds).
(:test)
function testAllStyleLayoutsInsideBezelAndNonOverlapping(logger as Test.Logger) as Boolean {
    var styles = [
        Cfg.STYLE_HYBRID, Cfg.STYLE_DIGITAL, Cfg.STYLE_DRESS,
        Cfg.STYLE_MINIMAL, Cfg.STYLE_BLACK
    ];
    var rects = [
        [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0],
        [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0]
    ];
    for (var s = 0; s < styles.size(); s++) {
        VesperLayout.fillScaled(styles[s], 454, rects);
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var r = rects[i];
            var corners = [
                [r[0], r[1]], [r[0] + r[2], r[1]], [r[0], r[1] + r[3]], [r[0] + r[2], r[1] + r[3]]
            ];
            for (var c = 0; c < 4; c++) {
                var dx = (corners[c][0] - 227).toFloat();
                var dy = (corners[c][1] - 227).toFloat();
                var dist = Math.sqrt(dx * dx + dy * dy).toFloat();
                if (dist > 210.0) {
                    logger.error("Style " + styles[s] + " slot " + (i + 1) + " corner outside r210: " + dist);
                    return false;
                }
            }
            for (var j = i + 1; j < Cfg.SLOT_COUNT; j++) {
                var o = rects[j];
                var sepXa = r[0] - (o[0] + o[2]);
                var sepXb = o[0] - (r[0] + r[2]);
                var sepX = (sepXa > sepXb) ? sepXa : sepXb;
                var sepY1 = r[1] - (o[1] + o[3]);
                var sepY2 = o[1] - (r[1] + r[3]);
                var sepY = (sepY1 > sepY2) ? sepY1 : sepY2;
                if (sepX < 8 && sepY < 8) {
                    logger.error("Style " + styles[s] + " slots " + (i + 1) + "/" + (j + 1) + " closer than 8px gutter");
                    return false;
                }
            }
            var cx = r[0] + r[2] / 2;
            var cy = r[1] + r[3] / 2;
            var hit = VesperLayout.hitTest(rects, cx, cy);
            if (hit != i + 1) {
                logger.error("Hit-test centre failed for slot " + (i + 1) + " in style " + styles[s]);
                return false;
            }
        }
    }
    return true;
}

(:test)
function testStylePureBlackAndColorGuards(logger as Test.Logger) as Boolean {
    var view = new FaceView(true, null);
    var cfg = new WatchFaceConfig.Settings();
    cfg.styleId = Cfg.STYLE_BLACK;
    var accCol = new WatchFaceConfig.Color();
    accCol.color = 0xFFB000;
    var dataCol = new WatchFaceConfig.Color();
    dataCol.color = 0xFFFFFF;
    cfg.accentColor = accCol;
    cfg.complicationColor = dataCol;
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(Cfg.STYLE_BLACK, view.getStyle());
    Test.assertEqual(true, view.isPureBlackMode());
    Test.assertEqual(0xFFB000, view.getAccentColor());
    Test.assertEqual(0xFF7A1A, view.getSecondaryColor());
    Test.assertEqual(0xFFFFFF, view.getDataColor());
    // Slot 1 centre in Hybrid layout (96..220, 64..112)
    Test.assertEqual(1, view.hitTestSlot(158, 88));

    var cref = new WatchFaceConfig.ComplicationRef();
    cref.uniqueIdentifier = 1;
    cref.complicationId = new Complications.Id(Complications.COMPLICATION_TYPE_BATTERY);
    var href = view.getHighlightDrawableRef(cref);
    if (href == null) {
        logger.error("Highlight drawable ref was null for slot 1");
        return false;
    }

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
function testPalettesAndThemes(logger as Test.Logger) as Boolean {
    if (Cfg.ACCENT_PALETTE.size() != 16 || Cfg.SECONDARY_PALETTE.size() != 16) {
        logger.error("Palette sizes wrong");
        return false;
    }
    for (var i = 0; i < 16; i++) {
        for (var j = i + 1; j < 16; j++) {
            if (Cfg.ACCENT_PALETTE[i] == Cfg.ACCENT_PALETTE[j]) {
                logger.error("Duplicate accent color at " + i);
                return false;
            }
        }
        var sec = Cfg.harmonicSecondary(Cfg.ACCENT_PALETTE[i]);
        if (sec != Cfg.SECONDARY_PALETTE[i]) {
            logger.error("Harmonic secondary mismatch at index " + i);
            return false;
        }
    }
    var neon = Cfg.themeColors(Cfg.THEME_NEON);
    if (neon == null || neon[0] != 0x00E5FF || neon[2] != 0xFFFFFF) {
        logger.error("Neon theme preset wrong");
        return false;
    }
    if (Cfg.themeColors(Cfg.THEME_ON_WATCH) != null) {
        logger.error("On-watch theme must return null");
        return false;
    }
    if (Cfg.themeColors(Cfg.THEME_PURE_BLACK) != null) {
        logger.error("Pure black theme must return null");
        return false;
    }
    return true;
}

(:test)
function testFormattingEdgeCases(logger as Test.Logger) as Boolean {
    Test.assertEqual("23:59", ComplicationStore.fmtClock(23, 59, true));
    Test.assertEqual("11:59", ComplicationStore.fmtClock(23, 59, false));
    Test.assertEqual("00:00", ComplicationStore.fmtClock(0, 0, true));
    Test.assertEqual("06:30", ComplicationStore.fmtSecondsOfDay(6 * 3600 + 30 * 60, true));
    Test.assertEqual("--", ComplicationStore.fmtSecondsOfDay(-1, true));
    // 100% battery + low-battery warning state via formatParts
    var b100 = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_BATTERY, 100, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false);
    Test.assertEqual("100%", b100[0]);
    Test.assertEqual(false, b100[3]);
    var low = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_BATTERY, 15, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false);
    Test.assertEqual(true, low[3]);
    return true;
}

(:test)
function testReadabilityFontsContrastAndTileClearance(logger as Test.Logger) as Boolean {
    if (Cfg.FONT_TILE_LBL < 16.0 || Cfg.FONT_TILE_VAL < 26.0 ||
        Cfg.FONT_TILE_VAL_COMPACT < 22.0 || Cfg.FONT_DATE < 19.0 ||
        Cfg.FONT_SEC < 23.0 || Cfg.FONT_HERO_TIME < 96.0) {
        logger.error("Readability font size fell below 454x454 AMOLED floor");
        return false;
    }
    var lr = (Cfg.MUTED_LABEL >> 16) & 0xFF;
    var lg = (Cfg.MUTED_LABEL >> 8) & 0xFF;
    var lb = Cfg.MUTED_LABEL & 0xFF;
    if ((lr + lg + lb) / 3 < 180) {
        logger.error("MUTED_LABEL average channel brightness too low: " + (lr + lg + lb) / 3);
        return false;
    }
    // every slot in every style holds value+label with at least 38 px height
    var styles = [Cfg.STYLE_HYBRID, Cfg.STYLE_DIGITAL, Cfg.STYLE_DRESS, Cfg.STYLE_MINIMAL, Cfg.STYLE_BLACK];
    var rects = [
        [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0],
        [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0]
    ];
    for (var s = 0; s < styles.size(); s++) {
        VesperLayout.fillScaled(styles[s], 454, rects);
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            if (rects[i][3] < 38) {
                logger.error("Style " + styles[s] + " slot " + (i + 1) + " height too cramped: " + rects[i][3]);
                return false;
            }
        }
    }
    return true;
}

(:test)
function testBeginRefreshContextAndFormatCache(logger as Test.Logger) as Boolean {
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
    var view = new FaceView(true, null);
    view.syncComplicationSubscriptions();
    view.syncComplicationSubscriptions();
    var cfg = new WatchFaceConfig.Settings();
    cfg.styleId = Cfg.DEFAULT_STYLE;
    var accCol = new WatchFaceConfig.Color();
    accCol.color = 0xFF4FA3;
    cfg.accentColor = accCol;
    cfg.complicationColor = null;
    view.applyWatchFaceConfigPreview(cfg, WatchUi.WATCH_FACE_CONFIG_TYPE_COMPLICATION);
    Test.assertEqual(0xFF4FA3, view.getAccentColor());
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(0xFF4FA3, view.getAccentColor());
    view.cleanup();
    return true;
}

(:test)
function testHighlightRefCache(logger as Test.Logger) as Boolean {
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
