import Toybox.Graphics;
import Toybox.Lang;

// Deterministic scaled tile geometry for all 4 Mosaic styles x 6 complication slots.
// All base coordinates are designed in 454x454 logical pixels and verified to stay
// well inside the circular bezel (r <= 208 px on a 227 px radius screen) with zero overlap.
module TileLayout {
    // Variant flags for tile visual presentation:
    // 0 = standard vertical card (value + label + bottom micro-bar)
    // 1 = horizontal crown capsule (label left, value right + thin progress track)
    // 2 = tall side wing card (larger value + label + progress bar)
    // 3 = compact subdial module (Chrono architectural style)
    // 4 = slim perimeter pill (Minimal editorial style)

    // Each style entry holds 6 tuples: [x, y, w, h, radius, variant]
    const RECTS_STUDIO = [
        [147,  36, 160, 42, 21, 1], // Slot 1: Top Crown capsule
        [ 32, 156,  90, 96, 18, 2], // Slot 2: Left Wing card
        [332, 156,  90, 96, 18, 2], // Slot 3: Right Wing card
        [ 75, 298,  96, 64, 16, 0], // Slot 4: Bottom-Left tile
        [179, 310,  96, 64, 16, 0], // Slot 5: Bottom-Center tile
        [283, 298,  96, 64, 16, 0]  // Slot 6: Bottom-Right tile
    ];

    const RECTS_GRID = [
        [147,  64, 160, 40, 20, 1], // Slot 1: Header status capsule
        [ 42, 232, 116, 62, 14, 0], // Slot 2: Row 1 Left
        [169, 232, 116, 62, 14, 0], // Slot 3: Row 1 Center
        [296, 232, 116, 62, 14, 0], // Slot 4: Row 1 Right
        [ 86, 306, 134, 64, 15, 0], // Slot 5: Row 2 Left
        [234, 306, 134, 64, 15, 0]  // Slot 6: Row 2 Right
    ];

    const RECTS_CHRONO = [
        [179,  54,  96, 58, 22, 3], // Slot 1: 12 o'clock subdial
        [ 50, 132,  92, 64, 22, 3], // Slot 2: Upper-Left subdial
        [312, 132,  92, 64, 22, 3], // Slot 3: Upper-Right subdial
        [ 50, 258,  92, 64, 22, 3], // Slot 4: Lower-Left subdial
        [179, 342,  96, 58, 22, 3], // Slot 5: 6 o'clock subdial
        [312, 258,  92, 64, 22, 3]  // Slot 6: Lower-Right subdial
    ];

    const RECTS_MINIMAL = [
        [104,  60, 116, 48, 16, 4], // Slot 1: Top-Left slim pill
        [234,  60, 116, 48, 16, 4], // Slot 2: Top-Right slim pill
        [ 26, 180,  72, 82, 18, 2], // Slot 3: Left Edge pill
        [356, 180,  72, 82, 18, 2], // Slot 4: Right Edge pill
        [ 96, 318, 124, 52, 16, 4], // Slot 5: Bottom-Left slim pill
        [234, 318, 124, 52, 16, 4]  // Slot 6: Bottom-Right slim pill
    ];

    function rawTable(styleId as Number) as Array<Array<Number>> {
        var base = Cfg.baseLayoutStyle(styleId);
        if (base == Cfg.STYLE_GRID) { return RECTS_GRID; }
        if (base == Cfg.STYLE_CHRONO) { return RECTS_CHRONO; }
        if (base == Cfg.STYLE_MINIMAL) { return RECTS_MINIMAL; }
        return RECTS_STUDIO;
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
    // Returns 1-based complication uniqueIdentifier (1..6) or null if outside all tiles.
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
