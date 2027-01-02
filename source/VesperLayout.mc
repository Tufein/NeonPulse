import Toybox.Graphics;
import Toybox.Lang;

// Deterministic scaled slot geometry for all 5 Vesper flagship styles.
// All base coordinates are in 454x454 logical pixels, every corner within
// r <= 210 px of the centre with >= 8 px gutters between slots (unit-tested).
// Variant flags: 0 = standard card, 1 = horizontal capsule, 2 = wing card,
// 3 = dress subdial, 4 = slim perimeter pill.
module VesperLayout {
    // Hybrid/Black: top pills + wings + bottom pair; analog dial centre.
    const RECTS_HYBRID = [
        [96, 64, 124, 48, 16, 1],   // Slot 1: top-left pill (allowAny)
        [234, 64, 124, 48, 16, 1],  // Slot 2: top-right pill
        [32, 156, 90, 64, 16, 2],   // Slot 3: left wing
        [332, 156, 90, 64, 16, 2],  // Slot 4: right wing
        [96, 322, 124, 56, 16, 0],  // Slot 5: bottom-left card
        [234, 322, 124, 56, 16, 0]  // Slot 6: bottom-right card
    ];

    // Digital: hero time above, 3+3 tile grid below.
    const RECTS_DIGITAL = [
        [46, 172, 110, 54, 14, 0],
        [172, 172, 110, 54, 14, 0],
        [298, 172, 110, 54, 14, 0],
        [46, 276, 110, 54, 14, 0],
        [172, 276, 110, 54, 14, 0],
        [298, 276, 110, 54, 14, 0]
    ];

    // Dress: 12 and 6 o'clock subdials, wings, staggered bottom trio.
    const RECTS_DRESS = [
        [181, 44, 92, 58, 20, 3],   // Slot 1: 12 o'clock subdial (allowAny)
        [330, 150, 90, 70, 18, 2],  // Slot 2: right wing
        [34, 150, 90, 70, 18, 2],   // Slot 3: left wing
        [70, 310, 124, 48, 16, 0],  // Slot 4: bottom-left
        [260, 310, 124, 48, 16, 0], // Slot 5: bottom-right
        [182, 366, 90, 38, 14, 3]   // Slot 6: 6 o'clock subdial
    ];

    // Minimal: slim perimeter pills (same proven geometry as Mosaic Minimal).
    const RECTS_MINIMAL = [
        [104, 60, 116, 48, 16, 4],
        [234, 60, 116, 48, 16, 4],
        [26, 180, 72, 82, 18, 2],
        [356, 180, 72, 82, 18, 2],
        [96, 318, 124, 52, 16, 4],
        [234, 318, 124, 52, 16, 4]
    ];

    function rawTable(styleId as Number) as Array<Array<Number>> {
        var base = Cfg.baseLayoutStyle(styleId);
        if (base == Cfg.STYLE_DIGITAL) { return RECTS_DIGITAL; }
        if (base == Cfg.STYLE_DRESS) { return RECTS_DRESS; }
        if (base == Cfg.STYLE_MINIMAL) { return RECTS_MINIMAL; }
        return RECTS_HYBRID;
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
    // Returns 1-based complication uniqueIdentifier (1..6) or null if outside all slots.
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
