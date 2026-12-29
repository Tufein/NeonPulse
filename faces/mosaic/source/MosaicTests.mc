import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Test;
import Toybox.Weather;

// Run No Evil unit test suite for Mosaic (stripped automatically from release builds).
(:test)
function testAllStyleLayoutsInsideBezelAndNonOverlapping(logger as Test.Logger) as Boolean {
    var styles = [Cfg.STYLE_STUDIO, Cfg.STYLE_GRID, Cfg.STYLE_CHRONO, Cfg.STYLE_MINIMAL];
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
function testStyleAndColorGuards(logger as Test.Logger) as Boolean {
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(null));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(0));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(-5));
    Test.assertEqual(Cfg.DEFAULT_STYLE, Cfg.clampStyle(99));
    Test.assertEqual(Cfg.STYLE_STUDIO, Cfg.clampStyle(1));
    Test.assertEqual(Cfg.STYLE_GRID, Cfg.clampStyle(2));
    Test.assertEqual(Cfg.STYLE_CHRONO, Cfg.clampStyle(3));
    Test.assertEqual(Cfg.STYLE_MINIMAL, Cfg.clampStyle(4));

    Test.assertEqual(Cfg.DEFAULT_ACCENT, Cfg.safeColor(null, Cfg.DEFAULT_ACCENT));
    Test.assertEqual(0x112233, Cfg.safeColor(0xFF112233, Cfg.DEFAULT_ACCENT));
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
    // 100% battery + 20% low battery warning + charging override
    var b100 = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_BATTERY, 100, null, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("100%", b100[0]);
    Test.assertEqual("BAT", b100[1]);
    Test.assertEqual(false, b100[3]);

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

    // Temperature C vs F + Weather enum formatting
    var tC = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE, 20.0, Complications.UNIT_TEMPERATURE, null, null, null,
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("20°", tC[0]);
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

    // Third-party Connect IQ complication with custom shortLabel, UNIT_DISTANCE, and ranges
    var custom = ComplicationStore.formatParts(
        Complications.COMPLICATION_TYPE_INVALID, 5000.0, Complications.UNIT_DISTANCE, "Trail", "Trail Distance", [0.0, 10000.0],
        true, false, false, false, 2400, 190, 10000, 10, false
    );
    Test.assertEqual("5.0k", custom[0]);
    Test.assertEqual("TRAIL", custom[1]);
    return true;
}

(:test)
function testMissingAndInvalidComplicationsSafe(logger as Test.Logger) as Boolean {
    // Null complication ID
    var rNull = ComplicationStore.readLive(null, true, 2400, 190);
    Test.assertEqual("--", rNull[0]);
    Test.assertEqual("EMPTY", rNull[1]);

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
