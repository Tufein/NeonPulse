import Toybox.Graphics;
import Toybox.Lang;

// Folio geometry (454x454 logical pixels).
// Variant 5 = ledger row (label left, value right), 0 = margin pod (value + label stacked).
module FolioLayout {
    // Tall-card styles 2/4/5 ledger rows (y 214/276/338).
    const RECTS_TALL = [
        [119, 214, 216, 54, 6, 5],
        [119, 276, 216, 54, 6, 5],
        [119, 338, 216, 54, 6, 5],
        [20, 192, 76, 70, 10, 0],
        [358, 192, 76, 70, 10, 0]
    ];

    // Style 1 ledger rows sit 2 px lower (y 216/278/340).
    const RECTS_ALMANAC = [
        [119, 216, 216, 54, 6, 5],
        [119, 278, 216, 54, 6, 5],
        [119, 340, 216, 54, 6, 5],
        [20, 192, 76, 70, 10, 0],
        [358, 192, 76, 70, 10, 0]
    ];

    // Style 3: ledger becomes 3 pods under the short card.
    const RECTS_BROADSIDE = [
        [91, 276, 84, 70, 10, 0],
        [185, 276, 84, 70, 10, 0],
        [279, 276, 84, 70, 10, 0],
        [20, 192, 76, 70, 10, 0],
        [358, 192, 76, 70, 10, 0]
    ];

    // Card rects [x, y, w, h, radius] per style group.
    const CARD_ALMANAC = [109, 56, 236, 342, 8];
    const CARD_TALL = [109, 56, 236, 342, 14];
    const CARD_SHORT = [109, 70, 236, 190, 14];

    function cardRect(styleId as Number) as Array<Number> {
        if (styleId == Cfg.STYLE_BROADSIDE) { return CARD_SHORT; }
        if (styleId == Cfg.STYLE_ALMANAC) { return CARD_ALMANAC; }
        return CARD_TALL;
    }

    function rawTable(styleId as Number) as Array<Array<Number>> {
        if (styleId == Cfg.STYLE_BROADSIDE) { return RECTS_BROADSIDE; }
        if (styleId == Cfg.STYLE_ALMANAC) { return RECTS_ALMANAC; }
        return RECTS_TALL;
    }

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
