import Toybox.Graphics;
import Toybox.Lang;

// Trace pad geometry (454x454 logical pixels, all corners within r <= 210 px).
// Variant 0 = standard pad (value + label + bottom bar).
module TraceLayout {
    // Slot order: 1 N (allowAny), 2 E, 3 S, 4 W, 5 NE, 6 SW.
    const RECTS = [
        [189, 26, 76, 76, 8, 0],
        [352, 189, 76, 76, 8, 0],
        [189, 352, 76, 76, 8, 0],
        [26, 189, 76, 76, 8, 0],
        [299, 79, 76, 76, 8, 0],
        [79, 299, 76, 76, 8, 0]
    ];

    // Chip rects per style group: [x, y, w, h, chamfer]
    const CHIP_SMALL = [127, 127, 200, 200, 40];
    const CHIP_BIG = [119, 119, 216, 216, 44];

    function chipRect(styleId as Number) as Array<Number> {
        if (styleId == Cfg.STYLE_BOARD || styleId == Cfg.STYLE_SIGNAL) {
            return CHIP_SMALL;
        }
        return CHIP_BIG;
    }

    function rawTable(styleId as Number) as Array<Array<Number>> {
        return RECTS;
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
