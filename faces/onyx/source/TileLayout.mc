import Toybox.Graphics;
import Toybox.Lang;

// Deterministic scaled register geometry for all 5 Onyx styles x 5 complication slots.
// All base coordinates are designed in 454x454 logical pixels and verified to stay
// strictly inside the circular bezel (r <= 212 px on a 227 px radius screen) with zero overlap.
module TileLayout {
    // Visual presentation variants for Onyx registers:
    // 0 = bevelled ceramic register plaque (value + micro-icon/label + hairline bar)
    // 1 = arched horizontal top crown capsule (icon + label left, value right + thin bar)
    // 2 = tall sculpted side wing plaque (Ceramic Hybrid left/right flanks)
    // 3 = lower reserve plaque with subtle double-bevel frame flanking 6 o'clock tourbillon
    // 4 = floating sapphire-edged register (Skeleton Noir openworked dial)

    // Each style table holds 5 tuples: [x, y, w, h, radius, variant]
    const RECTS_TOURBILLON = [
        [157,  64, 140, 38, 19, 1], // Slot 1: Top Crown capsule inside rehaut
        [ 52, 168,  92, 62, 16, 0], // Slot 2: Mid-Left ceramic register
        [310, 168,  92, 62, 16, 0], // Slot 3: Mid-Right ceramic register
        [ 76, 274,  92, 60, 18, 3], // Slot 4: Lower-Left reserve plaque flanking tourbillon
        [286, 274,  92, 60, 18, 3]  // Slot 5: Lower-Right reserve plaque flanking tourbillon
    ];

    const RECTS_CERAMIC = [
        [152,  34, 150, 36, 18, 1], // Slot 1: Top Crown capsule
        [ 34, 148,  96, 98, 18, 2], // Slot 2: Left Wing ceramic card
        [324, 148,  96, 98, 18, 2], // Slot 3: Right Wing ceramic card
        [ 92, 322, 128, 60, 16, 0], // Slot 4: Bottom-Left ceramic plaque
        [234, 322, 128, 60, 16, 0]  // Slot 5: Bottom-Right ceramic plaque
    ];

    const RECTS_GRAND_DIGITAL = [
        [152,  40, 150, 38, 19, 1], // Slot 1: Top Crown header capsule
        [ 56, 238, 162, 62, 16, 0], // Slot 2: Upper-Left recessed ceramic register
        [236, 238, 162, 62, 16, 0], // Slot 3: Upper-Right recessed ceramic register
        [ 86, 314, 132, 62, 16, 0], // Slot 4: Lower-Left recessed ceramic register
        [236, 314, 132, 62, 16, 0]  // Slot 5: Lower-Right recessed ceramic register
    ];

    const RECTS_SKELETON = [
        [162,  62, 130, 38, 19, 1], // Slot 1: Top sapphire-edged crown under 12
        [ 58, 166,  86, 62, 16, 4], // Slot 2: Mid-Left floating sapphire register
        [310, 166,  86, 62, 16, 4], // Slot 3: Mid-Right floating sapphire register
        [ 78, 272,  92, 58, 16, 4], // Slot 4: Lower-Left floating sapphire register
        [284, 272,  92, 58, 16, 4]  // Slot 5: Lower-Right floating sapphire register
    ];

    function rawTable(styleId as Number) as Array<Array<Number>> {
        var base = Cfg.baseLayoutStyle(styleId);
        if (base == Cfg.STYLE_CERAMIC) { return RECTS_CERAMIC; }
        if (base == Cfg.STYLE_GRAND_DIGITAL) { return RECTS_GRAND_DIGITAL; }
        if (base == Cfg.STYLE_SKELETON) { return RECTS_SKELETON; }
        return RECTS_TOURBILLON;
    }

    // Populates pre-allocated out[5][6] with scaled integer rects [x, y, w, h, rad, variant]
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
    // Returns 1-based complication uniqueIdentifier (1..5) or null if outside all registers.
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
