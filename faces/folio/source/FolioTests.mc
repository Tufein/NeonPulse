import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Test;
import Toybox.WatchUi;

// Run No Evil unit test suite for Deck (stripped automatically from release builds).
(:test)
function testFolioLayoutInsideBezelAndNonOverlapping(logger as Test.Logger) as Boolean {
    var styles = [Cfg.STYLE_ALMANAC, Cfg.STYLE_LETTERPRESS, Cfg.STYLE_BROADSIDE, Cfg.STYLE_RUBRIC, Cfg.STYLE_BLACK_FOLIO];
    var rects = [
        [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0],
        [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0]
    ];
    for (var s = 0; s < styles.size(); s++) {
        FolioLayout.fillScaled(styles[s], 454, rects);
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
            var hit = FolioLayout.hitTest(rects, cx, cy);
            if (hit != i + 1) {
                logger.error("Hit-test centre failed for slot " + (i + 1));
                return false;
            }
        }
    }
    return true;
}

(:test)
function testFolioStyleAndColorGuards(logger as Test.Logger) as Boolean {
    var view = new FaceView(true, null);
    var cfg = new WatchFaceConfig.Settings();
    cfg.styleId = Cfg.STYLE_BLACK_FOLIO;
    var accCol = new WatchFaceConfig.Color();
    accCol.color = 0x7FB2FF;
    var dataCol = new WatchFaceConfig.Color();
    dataCol.color = 0xF5F1E8;
    cfg.accentColor = accCol;
    cfg.complicationColor = dataCol;
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(Cfg.STYLE_BLACK_FOLIO, view.getStyle());
    Test.assertEqual(true, view.isPureBlackMode());
    Test.assertEqual(0x7FB2FF, view.getAccentColor());
    Test.assertEqual(0xF5F1E8, view.getDataColor());
    Test.assertEqual(1, view.hitTestSlot(227, 243));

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
function testFolioReadabilityAndPalettes(logger as Test.Logger) as Boolean {
    if (Cfg.FONT_HERO_TIME < 88.0 || Cfg.FONT_TILE_VAL < 26.0 ||
        Cfg.FONT_TILE_VAL_COMPACT < 22.0 || Cfg.FONT_TILE_LBL < 16.0 ||
        Cfg.FONT_DATE < 18.0) {
        logger.error("Folio readability font below floor");
        return false;
    }
    // ACCENT_PALETTE and SECONDARY_PALETTE unique, 16 entries each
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
    }
    // Label ink is dark on paper (6.35:1 vs #EFE9DC) and light on black (8.30:1)
    var lr = (Cfg.MUTED_LABEL >> 16) & 0xFF;
    var lg = (Cfg.MUTED_LABEL >> 8) & 0xFF;
    var lb = Cfg.MUTED_LABEL & 0xFF;
    if ((lr + lg + lb) / 3 > 120) {
        logger.error("MUTED_LABEL ink too light for paper");
        return false;
    }
    var br = (Cfg.MUTED_LABEL_BLACK >> 16) & 0xFF;
    var bg2 = (Cfg.MUTED_LABEL_BLACK >> 8) & 0xFF;
    var bb = Cfg.MUTED_LABEL_BLACK & 0xFF;
    if ((br + bg2 + bb) / 3 < 150) {
        logger.error("MUTED_LABEL_BLACK too dim for black styles");
        return false;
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
    accCol.color = 0xB3371F;
    cfg.accentColor = accCol;
    cfg.complicationColor = null;
    view.applyWatchFaceConfigPreview(cfg, WatchUi.WATCH_FACE_CONFIG_TYPE_COMPLICATION);
    Test.assertEqual(0xB3371F, view.getAccentColor());
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(0xB3371F, view.getAccentColor());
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
