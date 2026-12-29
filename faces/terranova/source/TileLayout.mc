import Toybox.Graphics;
import Toybox.Lang;

// Deterministic scaled chamfered bay geometry for all 5 Terranova styles x 5 complication slots.
// All base coordinates are authored in 454x454 logical pixels and verified so every corner
// lies strictly inside the circular compass bezel (r <= 212 px) with zero overlap and clear center.
module TileLayout {
    // Variant flags for chamfered expedition instrument bays:
    // 0 = standard chamfered expedition card (value + icon/label + bottom micro-bar)
    // 1 = horizontal crown telemetry bay (icon + label left, value right + thin progress bar)
    // 2 = rugged mid-flank instrument pod (icon top + bold value + label)
    // 3 = compact compass-rose navigator bay (balanced octagonal field pod)

    // Each style entry holds 5 tuples: [x, y, w, h, chamfer, variant]

    // Styles 1 (Alpine Expedition) & 5 (AMOLED Black Field)
    const RECTS_ALPINE = [
        [153,  52, 148, 38, 9, 1], // Slot 1: Arched Top Compass/Battery Bay
        [ 44, 174,  88, 72, 9, 2], // Slot 2: Mid-Left Altitude Pod
        [322, 174,  88, 72, 9, 2], // Slot 3: Mid-Right Temperature Pod
        [ 84, 286, 134, 62, 9, 0], // Slot 4: Lower-Left Steps Pod
        [236, 286, 134, 62, 9, 0]  // Slot 5: Lower-Right Heart Rate Pod
    ];

    // Style 2: Topo Digital (sliding heading tape top, hero clock, animated terrain wave mid, 1+2+2 bays)
    const RECTS_TOPO_DIGITAL = [
        [147,  70, 160, 36, 9, 1], // Slot 1: Upper Telemetry Crown Bay
        [ 52, 248, 168, 56, 9, 0], // Slot 2: Mid-Left Altitude Bay
        [234, 248, 168, 56, 9, 0], // Slot 3: Mid-Right Temperature Bay
        [ 88, 316, 132, 58, 9, 0], // Slot 4: Bottom-Left Steps Bay
        [234, 316, 132, 58, 9, 0]  // Slot 5: Bottom-Right HR Bay
    ];

    // Style 3: Compass Rose Hybrid (central 8-point compass rose, 6 o'clock digital aperture, 5 orbital bays)
    const RECTS_COMPASS = [
        [155,  56, 144, 38, 9, 1], // Slot 1: 12 o'clock Compass Bay
        [ 50, 128,  92, 62, 9, 3], // Slot 2: Upper-Left Navigator Pod
        [312, 128,  92, 62, 9, 3], // Slot 3: Upper-Right Navigator Pod
        [ 50, 264,  92, 62, 9, 3], // Slot 4: Lower-Left Navigator Pod
        [312, 264,  92, 62, 9, 3]  // Slot 5: Lower-Right Navigator Pod
    ];

    // Style 4: Summit Horizon (upper golden-hour solar arc, summit time, parallax mountain ridge, 1+2+2 bays)
    const RECTS_SUMMIT = [
        [151,  96, 152, 36, 9, 1], // Slot 1: Horizon Crown Battery Bay
        [ 58, 280, 162, 52, 9, 0], // Slot 2: Mid-Left Altitude Bay
        [234, 280, 162, 52, 9, 0], // Slot 3: Mid-Right Temperature Bay
        [108, 340, 112, 50, 8, 0], // Slot 4: Bottom-Left Steps Bay
        [234, 340, 112, 50, 8, 0]  // Slot 5: Bottom-Right HR Bay
    ];

    function rawTable(styleId as Number) as Array<Array<Number>> {
        var base = Cfg.baseLayoutStyle(styleId);
        if (base == Cfg.STYLE_TOPO_DIGITAL) { return RECTS_TOPO_DIGITAL; }
        if (base == Cfg.STYLE_COMPASS) { return RECTS_COMPASS; }
        if (base == Cfg.STYLE_SUMMIT) { return RECTS_SUMMIT; }
        return RECTS_ALPINE;
    }

    // Populates pre-allocated out[5][6] with scaled integer rects [x, y, w, h, chamfer, variant]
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
            var ch = (src[4] * s).toNumber();
            if (ch < 4) { ch = 4; }
            dst[4] = ch;
            dst[5] = src[5];
        }
    }

    // Hit-test screen coordinates (px, py) against scaled rects.
    // Returns 1-based complication uniqueIdentifier (1..5) or null if outside all bays.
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
