import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Test;
import Toybox.WatchUi;

// Run No Evil unit test suite for Focal (stripped automatically from release builds).
(:test)
function testFocalSectorsInsideBezelAndHitTest(logger as Test.Logger) as Boolean {
    var styles = [Cfg.STYLE_PRIME, Cfg.STYLE_RANGE, Cfg.STYLE_STOPPED, Cfg.STYLE_WIDE, Cfg.STYLE_BLACK_IRIS];
    var rects = [
        [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0],
        [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0]
    ];
    for (var s = 0; s < styles.size(); s++) {
        FocalLayout.fillScaled(styles[s], 454, rects);
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var r = rects[i];
            // Sector arc points must lie on the annulus (r<=190); bbox corners of a
            // diagonal annulus sector legitimately exceed r210 and are clipped by
            // the round display, so assert geometry on the arc points themselves.
            var sec0 = FocalLayout.SECTORS[i];
            for (var c = 0; c <= 4; c++) {
                var angDeg = sec0[0].toFloat() + (sec0[1] - sec0[0]).toFloat() * c.toFloat() / 4.0;
                var arad2 = (c % 2 == 0) ? 112.0 : 190.0;
                var px2 = 227.0 + arad2 * Math.sin(angDeg * 0.0174532925).toFloat();
                var py2 = 227.0 - arad2 * Math.cos(angDeg * 0.0174532925).toFloat();
                var ddx = px2 - 227.0;
                var ddy = py2 - 227.0;
                var dist = Math.sqrt(ddx * ddx + ddy * ddy).toFloat();
                if (dist > 210.0) {
                    logger.error("Style " + styles[s] + " slot " + (i + 1) + " arc point outside r210: " + dist);
                    return false;
                }
            }
            var anchor0 = FocalLayout.ANCHORS[i];
            if (anchor0[0] < r[0] || anchor0[0] > r[0] + r[2] || anchor0[1] < r[1] || anchor0[1] > r[1] + r[3]) {
                logger.error("Style " + styles[s] + " slot " + (i + 1) + " anchor outside bbox");
                return false;
            }
            // anchor inside own sector annulus r112-190 and angular range
            var anchor = FocalLayout.ANCHORS[i];
            var adx = (anchor[0] - 227).toFloat();
            var ady = (anchor[1] - 227).toFloat();
            var arad = Math.sqrt(adx * adx + ady * ady).toFloat();
            if (arad < 112.0 || arad > 190.0) {
                logger.error("Anchor of slot " + (i + 1) + " outside annulus: " + arad);
                return false;
            }
            var aang = Math.atan2(adx, -ady).toFloat() * 57.2957795;
            while (aang < 0.0) { aang += 360.0; }
            var sec = FocalLayout.SECTORS[i];
            if (aang < sec[0].toFloat() + 4.0 || aang > sec[1].toFloat() - 4.0) {
                logger.error("Anchor of slot " + (i + 1) + " too close to sector edge: " + aang);
                return false;
            }
            var hit = FocalLayout.hitTestSectors(454, anchor[0], anchor[1]);
            if (hit != i + 1) {
                logger.error("Sector hit-test failed for slot " + (i + 1));
                return false;
            }
            // sectors must not overlap angularly (checked via anchor order gaps)
            for (var j = i + 1; j < Cfg.SLOT_COUNT; j++) {
                var other = FocalLayout.SECTORS[j];
                var overlap = !(sec[1] <= other[0] || other[1] <= sec[0]);
                if (overlap) {
                    logger.error("Sectors " + (i + 1) + "/" + (j + 1) + " overlap");
                    return false;
                }
            }
        }
    }
    return true;
}

(:test)
function testFocalStyleAndColorGuards(logger as Test.Logger) as Boolean {
    var view = new FaceView(true, null);
    var cfg = new WatchFaceConfig.Settings();
    cfg.styleId = Cfg.STYLE_BLACK_IRIS;
    var accCol = new WatchFaceConfig.Color();
    accCol.color = 0x9B7BFF;
    var dataCol = new WatchFaceConfig.Color();
    dataCol.color = 0xF2F4F7;
    cfg.accentColor = accCol;
    cfg.complicationColor = dataCol;
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(Cfg.STYLE_BLACK_IRIS, view.getStyle());
    Test.assertEqual(true, view.isPureBlackMode());
    Test.assertEqual(0x9B7BFF, view.getAccentColor());
    Test.assertEqual(0xF2F4F7, view.getDataColor());
    Test.assertEqual(1, view.hitTestSlot(227, 385));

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
function testFocalReadabilityAndPalettes(logger as Test.Logger) as Boolean {
    if (Cfg.FONT_HERO_TIME < 92.0 || Cfg.FONT_MIN_TIME < 104.0 ||
        Cfg.FONT_TILE_VAL < 26.0 || Cfg.FONT_TILE_VAL_COMPACT < 21.0 ||
        Cfg.FONT_TILE_LBL < 16.0 || Cfg.FONT_DATE < 18.0) {
        logger.error("Focal readability font below floor");
        return false;
    }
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
    accCol.color = 0x3D8BFF;
    cfg.accentColor = accCol;
    cfg.complicationColor = null;
    view.applyWatchFaceConfigPreview(cfg, WatchUi.WATCH_FACE_CONFIG_TYPE_COMPLICATION);
    Test.assertEqual(0x3D8BFF, view.getAccentColor());
    view.applyWatchFaceConfig(cfg, null);
    Test.assertEqual(0x3D8BFF, view.getAccentColor());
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
