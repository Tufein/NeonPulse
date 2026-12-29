import Toybox.Graphics;
import Toybox.Lang;

// Deterministic scaled cockpit telemetry pod geometry for all 5 Velocita styles x 6 complication slots.
// Every base coordinate is designed in 454x454 logical pixels and verified to keep all 4 corners
// strictly inside r <= 205 px from (227, 227), with zero overlap and (227, 227) outside all pods.
module TileLayout {
    // Variant flags for cockpit pod presentation:
    // 0 = chamfered motorsport telemetry bay (value + micro-icon/label + segmented LED bar)
    // 1 = chamfered horizontal crown telemetry capsule (icon + label left, value right + LED bar)
    // 2 = tall chamfered side gauge bay (icon top + large value + label + LED bar)
    // 3 = circular-beveled GT orbital subdial gauge (Chrono GT)
    // 4 = angular fighter avionics HUD box with corner brackets (Avionics HUD)

    // Each style entry holds 6 tuples: [x, y, w, h, chamferOrRadius, variant]
    const RECTS_APEX = [
        [157,  54, 140, 36, 10, 1], // Slot 1: Upper telemetry capsule beneath 10-LED shift brow
        [ 38, 158,  88, 92, 10, 2], // Slot 2: Left gauge bay
        [328, 158,  88, 92, 10, 2], // Slot 3: Right gauge bay
        [ 76, 296,  94, 62,  9, 0], // Slot 4: Lower-Left telemetry bay
        [180, 308,  94, 62,  9, 0], // Slot 5: Lower-Center telemetry bay
        [284, 296,  94, 62,  9, 0]  // Slot 6: Lower-Right telemetry bay
    ];

    const RECTS_PITWALL = [
        [149,  68, 156, 36, 10, 1], // Slot 1: Top crown telemetry capsule
        [ 44, 234, 114, 60,  9, 0], // Slot 2: Deck Row 1 Left
        [170, 234, 114, 60,  9, 0], // Slot 3: Deck Row 1 Center
        [296, 234, 114, 60,  9, 0], // Slot 4: Deck Row 1 Right
        [ 88, 306, 132, 62, 10, 0], // Slot 5: Deck Row 2 Left
        [234, 306, 132, 62, 10, 0]  // Slot 6: Deck Row 2 Right
    ];

    const RECTS_AVIONICS = [
        [108,  62, 112, 48,  6, 4], // Slot 1: Upper-Left HUD instrument box
        [234,  62, 112, 48,  6, 4], // Slot 2: Upper-Right HUD instrument box
        [ 30, 174,  78, 92,  7, 2], // Slot 3: Left Wing HUD telemetry strip
        [346, 174,  78, 92,  7, 2], // Slot 4: Right Wing HUD telemetry strip
        [100, 316, 118, 52,  6, 4], // Slot 5: Lower-Left HUD instrument box
        [236, 316, 118, 52,  6, 4]  // Slot 6: Lower-Right HUD instrument box
    ];

    const RECTS_CHRONO_GT = [
        [180,  58,  94, 54, 22, 3], // Slot 1: 12 o'clock GT gauge subdial
        [ 60, 138,  86, 58, 22, 3], // Slot 2: 10 o'clock GT gauge subdial
        [308, 138,  86, 58, 22, 3], // Slot 3: 2 o'clock GT gauge subdial
        [ 60, 258,  86, 58, 22, 3], // Slot 4: 8 o'clock GT gauge subdial
        [180, 342,  94, 54, 22, 3], // Slot 5: 6 o'clock GT gauge subdial
        [308, 258,  86, 58, 22, 3]  // Slot 6: 4 o'clock GT gauge subdial
    ];

    function rawTable(styleId as Number) as Array<Array<Number>> {
        var base = Cfg.baseLayoutStyle(styleId);
        if (base == Cfg.STYLE_PITWALL) { return RECTS_PITWALL; }
        if (base == Cfg.STYLE_AVIONICS) { return RECTS_AVIONICS; }
        if (base == Cfg.STYLE_CHRONO_GT) { return RECTS_CHRONO_GT; }
        return RECTS_APEX;
    }

    // Populates pre-allocated out[6][6] with scaled integer rects [x, y, w, h, rad, variant]
    function fillScaled(styleId as Number, screenW as Number, out as Array<Array<Number>>) as Void {
        var table = rawTable(styleId);
        var s = screenW.toFloat() / 454.0;
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var src = table[i];
            var dst = out[i];
            dst[0] = (src[0] * s).toNumber();
            dst[1] = (src[1] * s).toNumber();
            dst[2] = (src[2] * s).toNumber();
            dst[3] = (src[3] * s).toNumber();
            var r = (src[4] * s).toNumber();
            if (r < 4) { r = 4; }
            dst[4] = r;
            dst[5] = src[5];
        }
    }

    // Hit-test screen coordinates (px, py) against scaled rects.
    // Returns 1-based complication uniqueIdentifier (1..6) or null if outside all pods.
    function hitTest(rects as Array<Array<Number>>, px as Number, py as Number) as Number? {
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var r = rects[i];
            var x = r[0];
            var y = r[1];
            var w = r[2];
            var h = r[3];
            if (px >= x && px <= (x + w) && py >= y && py <= (y + h)) {
                return i + 1;
            }
        }
        return null;
    }

    function boundingBoxFor(rect as Array<Number>) as Graphics.BoundingBox {
        var box = new Graphics.BoundingBox();
        box.addRectangle(rect[0], rect[1], rect[2], rect[3]);
        return box;
    }
}
