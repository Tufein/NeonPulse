import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;

// Configuration constants, palettes, property readers and color math for Vesper (flagship edition).
module Cfg {
    const STYLE_HYBRID = 1;      // Hybrid Analog (default): analog dial + digital inset + 6 tiles
    const STYLE_DIGITAL = 2;     // Digital: hero clock + 6 tiles
    const STYLE_DRESS = 3;       // Analog Dress: full analog + 12-spoke detail + 6 subdial tiles
    const STYLE_MINIMAL = 4;     // Minimal: editorial digital + 6 slim tiles
    const STYLE_BLACK = 5;       // Full AMOLED Black (#000000) Hybrid

    const SLOT_COUNT = 6;

    const THEME_ON_WATCH = 0;
    const THEME_NEON = 1;
    const THEME_SUNSET = 2;
    const THEME_ARCTIC = 3;
    const THEME_MONO = 4;
    const THEME_PURE_BLACK = 5;

    const ICON_NONE = 0;
    const ICON_BATT = 1;
    const ICON_STEPS = 2;
    const ICON_HR = 3;
    const ICON_TEMP = 4;
    const ICON_BODY = 5;
    const ICON_CAL = 6;
    const ICON_WEATHER = 7;
    const ICON_TIME = 8;
    const ICON_TREND = 9;
    const ICON_MSG = 10;

    const DEFAULT_STYLE = STYLE_HYBRID;
    const DEFAULT_ACCENT = 0x00E5FF;
    const DEFAULT_DATA = 0xF2F4F7;
    const TILE_BG = 0x0E1116;
    const TILE_BG_ALT = 0x12161D;
    const LOW_BATT_RED = 0xFF4557;
    const MUTED_LABEL = 0xC8CCD2;

    const FONT_HERO_TIME = 96.0;
    const FONT_MIN_TIME = 104.0;
    const FONT_INSET_TIME = 31.0;
    const FONT_SEC = 23.0;
    const FONT_DATE = 19.0;
    const FONT_TILE_VAL = 26.0;
    const FONT_TILE_VAL_COMPACT = 22.0;
    const FONT_TILE_LBL = 16.0;
    const FONT_AOD_TIME = 86.0;

    // Curated 16-color accent table (must match watchface.xml accentColors)
    // and paired harmonic secondary accent for dual-tone depth.
    const ACCENT_PALETTE = [
        0x00E5FF, 0x00E5A0, 0x3BE38A, 0x2FE0D8, 0x2FA8FF, 0x4D7CFF, 0x9B6BFF, 0xFF4FA3,
        0xFF3B5C, 0xFF7A1A, 0xFFB000, 0xFFE000, 0xC8F53B, 0xF5C842, 0xC9D1D6, 0xE6E9ED
    ];
    const SECONDARY_PALETTE = [
        0xFF00AA, 0xB070FF, 0xC9D1D6, 0x2FA8FF, 0x00E5A0, 0x9B6BFF, 0xFF4FA3, 0xFFB000,
        0xFFB000, 0xFF3B5C, 0xFF7A1A, 0x00E5A0, 0x3BE38A, 0xFF7A1A, 0x8FE3FF, 0x98A2B0
    ];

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
        if (styleId < STYLE_HYBRID || styleId > STYLE_BLACK) { return DEFAULT_STYLE; }
        return styleId;
    }

    function isPureBlackStyle(styleId as Number) as Boolean {
        return styleId == STYLE_BLACK;
    }

    function baseLayoutStyle(styleId as Number) as Number {
        if (styleId == STYLE_BLACK) { return STYLE_HYBRID; }
        return clampStyle(styleId);
    }

    function isAnalogStyle(styleId as Number) as Boolean {
        var b = baseLayoutStyle(styleId);
        return (b == STYLE_HYBRID || b == STYLE_DRESS);
    }

    function harmonicSecondary(acc as Number) as Number {
        var clean = acc & 0xFFFFFF;
        var n = ACCENT_PALETTE.size();
        for (var i = 0; i < n; i++) {
            if ((ACCENT_PALETTE[i] as Number) == clean) {
                return SECONDARY_PALETTE[i] as Number;
            }
        }
        var r = (clean >> 16) & 0xFF;
        var g = (clean >> 8) & 0xFF;
        var b = clean & 0xFF;
        var nr = ((r * 75 + b * 25) / 100);
        var ng = ((g * 78 + r * 22) / 100);
        var nb = ((b * 75 + g * 25) / 100);
        var shifted = (nr << 16) | (ng << 8) | nb;
        return lerp(shifted, 0xFFFFFF, 0.18);
    }

    // Returns [accent, secondary, dataColor] for presets 1..4, else null.
    function themeColors(themeId as Number) as Array<Number>? {
        if (themeId == THEME_NEON) { return [0x00E5FF, 0xFF00AA, 0xFFFFFF]; }
        if (themeId == THEME_SUNSET) { return [0xFF7A1A, 0xFF3B5C, 0xFFE000]; }
        if (themeId == THEME_ARCTIC) { return [0x7FDBFF, 0x4FA3FF, 0xE8FBFF]; }
        if (themeId == THEME_MONO) { return [0xFFFFFF, 0xC0C6CE, 0xFFFFFF]; }
        return null;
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
