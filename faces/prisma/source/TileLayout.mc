import Toybox.Graphics;
import Toybox.Lang;

// Deterministic scaled tile geometry for all 5 Prisma styles x 6 complication slots.
// Every corner across all styles stays strictly inside r <= 207 px (safe inside 212 px bezel limit)
// on 454x454 logical pixels, with zero overlap and center (227, 227) clear of every tile.
module TileLayout {
    // Variant flags controlling crystal card presentation:
    // 0 = cut-crystal vertical card (value + icon/label + dual-spectrum bar)
    // 1 = wide horizontal crown/base prism capsule (icon + label left, value right + bar)
    // 2 = tall flank crystal bay (icon top, bold value center, label + bar below)
    // 4 = compact floating glass pill (Spectral Wave upper & lower twin pods)
    // 5 = wide floating glass pod (Spectral Wave mid-lower twin pods)

    // Style 1 (Prism Editorial) & Style 5 (AMOLED Black Prism): 1 Crown + 3 Triptych + 2 Lower Twin
    const RECTS_EDITORIAL = [
        [145,  60, 164, 42, 21, 1], // Slot 1: Top Crown prism capsule
        [ 44, 232, 114, 62, 14, 0], // Slot 2: Mid-Lower Left crystal card
        [170, 232, 114, 62, 14, 0], // Slot 3: Mid-Lower Center crystal card
        [296, 232, 114, 62, 14, 0], // Slot 4: Mid-Lower Right crystal card
        [ 88, 306, 132, 64, 15, 0], // Slot 5: Bottom-Left crystal card
        [234, 306, 132, 64, 15, 0]  // Slot 6: Bottom-Right crystal card
    ];

    // Style 2 (Stained Glass Stack): Crown Transom + 4 Symmetrical Flank Bays + Base Transom
    const RECTS_STAINED = [
        [147,  42, 160, 40, 10, 1], // Slot 1: Upper Crown stained-glass transom
        [ 46, 132,  86, 84, 10, 2], // Slot 2: Upper-Left lancet flank bay
        [322, 132,  86, 84, 10, 2], // Slot 3: Upper-Right lancet flank bay
        [ 46, 238,  86, 84, 10, 2], // Slot 4: Lower-Left lancet flank bay
        [322, 238,  86, 84, 10, 2], // Slot 5: Lower-Right lancet flank bay
        [147, 368, 160, 40, 10, 1]  // Slot 6: Lower Base stained-glass transom
    ];

    // Style 3 (Spectral Wave): 2 Upper Glass Pods + Wave Horizon + 2 Wide Mid Pods + 2 Lower Pods
    const RECTS_WAVE = [
        [108,  60, 112, 44, 18, 4], // Slot 1: Top-Left floating glass pod
        [234,  60, 112, 44, 18, 4], // Slot 2: Top-Right floating glass pod
        [ 66, 272, 154, 52, 18, 5], // Slot 3: Mid-Lower Left wide glass pod
        [234, 272, 154, 52, 18, 5], // Slot 4: Mid-Lower Right wide glass pod
        [ 98, 336, 122, 52, 18, 4], // Slot 5: Bottom-Left floating glass pod
        [234, 336, 122, 52, 18, 4]  // Slot 6: Bottom-Right floating glass pod
    ];

    // Style 4 (Facet Chrono): Top Crown + Left/Right Wing Facets + 3 Lower Chamfered Crystal Cards
    const RECTS_FACET = [
        [149,  38, 156, 40, 10, 1], // Slot 1: 12 o'clock chamfered crown capsule
        [ 34, 154,  88, 92, 10, 2], // Slot 2: 9 o'clock chamfered wing crystal
        [332, 154,  88, 92, 10, 2], // Slot 3: 3 o'clock chamfered wing crystal
        [ 75, 296,  96, 62, 10, 0], // Slot 4: 7 o'clock chamfered crystal card
        [179, 308,  96, 62, 10, 0], // Slot 5: 6 o'clock chamfered crystal card
        [283, 296,  96, 62, 10, 0]  // Slot 6: 5 o'clock chamfered crystal card
    ];

    function rawTable(styleId as Number) as Array<Array<Number>> {
        var base = Cfg.baseLayoutStyle(styleId);
        if (base == Cfg.STYLE_STAINED) { return RECTS_STAINED; }
        if (base == Cfg.STYLE_WAVE)    { return RECTS_WAVE; }
        if (base == Cfg.STYLE_FACET)   { return RECTS_FACET; }
        return RECTS_EDITORIAL;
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
