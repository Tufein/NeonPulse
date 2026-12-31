import Toybox.Graphics;
import Toybox.Lang;

// Kintsugi geometry (454x454 logical pixels, all corners within r <= 210 px).
// Variant 7 = vermilion seal (slot 1), 0 = shard (value + label + bar).
// The rect is the text block + hit-rect inside the irregular shard polygon.
module KintsugiLayout {
    // Styles 1/2/4/5: seal top-left, 4 shards in one row.
    const RECTS_ROW = [
        [68, 92, 80, 80, 10, 7],
        [55, 268, 76, 70, 6, 0],
        [139, 274, 84, 70, 6, 0],
        [231, 274, 84, 70, 6, 0],
        [323, 268, 76, 70, 6, 0]
    ];

    // Style 3 Shard Stack: smaller seal, 2x2 shards.
    const RECTS_STACK = [
        [70, 90, 76, 76, 10, 7],
        [83, 212, 140, 82, 8, 0],
        [231, 212, 140, 82, 8, 0],
        [98, 302, 122, 80, 8, 0],
        [230, 302, 122, 80, 8, 0]
    ];

    function rawTable(styleId as Number) as Array<Array<Number>> {
        if (styleId == Cfg.STYLE_SHARD) { return RECTS_STACK; }
        return RECTS_ROW;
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
