import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;

// Configuration constants, property readers, and color math for Mosaic.
module Cfg {
    // WatchFaceConfig style identifiers (must match resources/configs/watchface.xml)
    const STYLE_STUDIO = 1;   // Flagship hybrid: analog dial + digital inset + 6 mosaic tiles
    const STYLE_GRID = 2;     // Bold modular digital dashboard + 1+3+2 tile grid
    const STYLE_CHRONO = 3;   // Full-diameter architectural analog + 6 orbital subdials
    const STYLE_MINIMAL = 4;  // Editorial minimal digital + 6 slim perimeter tiles

    const SLOT_COUNT = 6;

    // Flagship defaults when native WatchFaceConfig values are null/unset
    const DEFAULT_STYLE = STYLE_STUDIO;
    const DEFAULT_ACCENT = 0x00E5D4;
    const DEFAULT_DATA = 0xF2F6FA;
    const TILE_BG = 0x0E1520;
    const TILE_BG_ALT = 0x111A28;
    const LOW_BATT_RED = 0xFF4557;
    const MUTED_LABEL = 0x8A98AC;

    // Default native complications for slots 1..6 (0-indexed array)
    const DEFAULT_COMP_TYPES = [
        Complications.COMPLICATION_TYPE_BATTERY,
        Complications.COMPLICATION_TYPE_STEPS,
        Complications.COMPLICATION_TYPE_HEART_RATE,
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE,
        Complications.COMPLICATION_TYPE_BODY_BATTERY,
        Complications.COMPLICATION_TYPE_CALORIES
    ];

    function clampStyle(styleId as Number?) as Number {
        if (styleId == null) { return DEFAULT_STYLE; }
        if (styleId < STYLE_STUDIO || styleId > STYLE_MINIMAL) {
            return DEFAULT_STYLE;
        }
        return styleId;
    }

    function safeColor(col as Number?, fallback as Number) as Number {
        if (col == null) { return fallback; }
        return col & 0xFFFFFF;
    }

    function value(key as String) as Application.Properties.ValueType? {
        try {
            return Application.Properties.getValue(key);
        } catch (e) {
            return null;
        }
    }

    function num(key as String, def as Number) as Number {
        var v = value(key);
        return (v instanceof Number) ? v : def;
    }

    function flag(key as String, def as Boolean) as Boolean {
        var v = value(key);
        return (v instanceof Boolean) ? v : def;
    }

    function clamp01(v as Float) as Float {
        if (v < 0.0) { return 0.0; }
        if (v > 1.0) { return 1.0; }
        return v;
    }

    function dim(c as Number, f as Float) as Number {
        if (f < 0.0) { f = 0.0; }
        if (f > 1.0) { f = 1.0; }
        var r = (((c >> 16) & 0xFF) * f).toNumber();
        var g = (((c >> 8) & 0xFF) * f).toNumber();
        var b = ((c & 0xFF) * f).toNumber();
        return (r << 16) | (g << 8) | b;
    }

    function lerp(c1 as Number, c2 as Number, t as Float) as Number {
        if (t <= 0.0) { return c1; }
        if (t >= 1.0) { return c2; }
        var r1 = (c1 >> 16) & 0xFF;
        var g1 = (c1 >> 8) & 0xFF;
        var b1 = c1 & 0xFF;
        var r = (r1 + (((c2 >> 16) & 0xFF) - r1) * t).toNumber();
        var g = (g1 + (((c2 >> 8) & 0xFF) - g1) * t).toNumber();
        var b = (b1 + ((c2 & 0xFF) - b1) * t).toNumber();
        return (r << 16) | (g << 8) | b;
    }
}
