import Toybox.Graphics;
import Toybox.Lang;

// Deck slot geometry (454x454 logical pixels, verified inside r <= 210 px with >= 8 px gutters).
// Variant flags: 0 = standard pod (value + label + bar), 6 = VU window (needle + value + label).
module DeckLayout {
    const BAND_RECT = [96, 66, 262, 94];

    // Identical in all styles: [x, y, w, h, radius, variant] per slot 1..6.
    const RECTS = [
        [76, 170, 144, 104, 12, 6],  // Slot 1: VU left (allowAny)
        [234, 170, 144, 104, 12, 6], // Slot 2: VU right
        [59, 282, 78, 70, 10, 0],    // Slot 3: Pod 1
        [145, 282, 78, 70, 10, 0],   // Slot 4: Pod 2
        [231, 282, 78, 70, 10, 0],   // Slot 5: Pod 3
        [317, 282, 78, 70, 10, 0]    // Slot 6: Pod 4
    ];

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
