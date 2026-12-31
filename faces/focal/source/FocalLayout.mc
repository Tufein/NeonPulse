import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// Focal annulaire sector geometry (454x454 logical pixels, compass degrees: 0 = 12 o'clock, CW).
// Sectors span r 112-190 with 36 deg of arc and 4 deg gutters; text anchors verified
// inside the sectors with >= 8 px clearance (design appendix D).
module FocalLayout {
    // Per slot 1..5: [startDeg, endDeg]
    const SECTORS = [
        [162, 198],
        [202, 238],
        [122, 158],
        [242, 278],
        [82, 118]
    ];

    // Text anchor (x, y) per slot 1..5 (value above anchor, label below).
    const ANCHORS = [
        [227, 385],
        [136, 351],
        [318, 351],
        [76, 239],
        [378, 239]
    ];

    // Editor bounding boxes per slot 1..5 (all corners within r <= 192 px).
    const BBOXES = [
        [168, 334, 117, 83, 0, 8],
        [66, 286, 119, 117, 0, 8],
        [269, 286, 119, 117, 0, 8],
        [37, 201, 91, 116, 0, 8],
        [326, 201, 91, 116, 0, 8]
    ];

    function rawTable(styleId as Number) as Array<Array<Number>> {
        return BBOXES;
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
            dst[4] = src[4];
            dst[5] = src[5];
        }
    }

    // Sector hit-test: compass angle + radius against the annulus r 112-190.
    function hitTestSectors(screenW as Number, px as Number, py as Number) as Number? {
        var s = screenW.toFloat() / 454.0;
        var dx = (px.toFloat() / s) - 227.0;
        var dy = (py.toFloat() / s) - 227.0;
        var r = Math.sqrt(dx * dx + dy * dy).toFloat();
        if (r < 112.0 || r > 190.0) { return null; }
        var ang = Math.atan2(dx, -dy).toFloat() * 57.2957795;
        while (ang < 0.0) { ang += 360.0; }
        while (ang >= 360.0) { ang -= 360.0; }
        for (var i = 0; i < Cfg.SLOT_COUNT; i++) {
            var sec = SECTORS[i];
            if (ang >= sec[0].toFloat() && ang <= sec[1].toFloat()) {
                return i + 1;
            }
        }
        return null;
    }

    function hitTest(rects as Array<Array<Number>>, px as Number, py as Number) as Number? {
        return hitTestSectors(454, px, py);
    }

    function boundingBoxFor(rect as Array<Number>) as Graphics.BoundingBox {
        var box = new Graphics.BoundingBox();
        box.addRectangle(rect[0], rect[1], rect[2], rect[3]);
        return box;
    }
}
