import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;

// Configuration constants, palettes, property readers and color math for Focal (optics & aperture).
module Cfg {
    const STYLE_PRIME = 1;    // Prime Hybrid (default)
    const STYLE_RANGE = 2;    // Rangefinder Digital
    const STYLE_STOPPED = 3;  // Stopped-Down Analog
    const STYLE_WIDE = 4;     // Wide-Open Digital
    const STYLE_BLACK_IRIS = 5; // Full AMOLED Black (#000000) Iris

    const SLOT_COUNT = 5;

    const THEME_ON_WATCH = 0;
    const THEME_LENS = 1;
    const THEME_COATING = 2;
    const THEME_ANODIZED = 3;
    const THEME_TITANIUM = 4;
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

    const DEFAULT_STYLE = STYLE_PRIME;
    const DEFAULT_ACCENT = 0xFF6A2B;
    const DEFAULT_DATA = 0xF2F4F7;
    const CANVAS = 0x0B0D10;
    const PLATE = 0x12151A;
    const IRIS = 0x1B2028;
    const TILE_BG = 0x12151A;
    const TILE_BG_ALT = 0x12151A;
    const LOW_BATT_RED = 0xFF4557;
    const MUTED_LABEL = 0xAEB7C2;

    const FONT_HERO_TIME = 92.0;
    const FONT_MIN_TIME = 104.0;
    const FONT_INSET_TIME = 31.0;
    const FONT_DATE = 18.0;
    const FONT_TILE_VAL = 26.0;
    const FONT_TILE_VAL_COMPACT = 21.0;
    const FONT_TILE_LBL = 16.0;
    const FONT_AOD_TIME = 86.0;

    const ACCENT_PALETTE = [
        0xFF6A2B, 0xFF4438, 0x9B7BFF, 0xE055C8, 0xFFD23F, 0xF2F4F7, 0x3D8BFF, 0x2FE3E0,
        0x2FD67B, 0xC6F03C, 0xFFAA2B, 0xFF7A9C, 0xE07A4B, 0x7CE8FF, 0x9AA7B8, 0xD5DBE3
    ];
    const SECONDARY_PALETTE = [
        0x9B7BFF, 0xFF8A3D, 0xE055C8, 0x9B7BFF, 0xFF8A3D, 0x9AA7B8, 0x7CE8FF, 0x3D8BFF,
        0xC6F03C, 0x2FD67B, 0xFF6A2B, 0xFFB86C, 0xFFD23F, 0x3D8BFF, 0xD5DBE3, 0x9AA7B8
    ];

    const DEFAULT_COMP_TYPES = [
        Complications.COMPLICATION_TYPE_BATTERY,
        Complications.COMPLICATION_TYPE_STEPS,
        Complications.COMPLICATION_TYPE_HEART_RATE,
        Complications.COMPLICATION_TYPE_BODY_BATTERY,
        Complications.COMPLICATION_TYPE_CALORIES
    ];

    function clampStyle(styleId as Number?) as Number {
        if (styleId == null) { return DEFAULT_STYLE; }
        if (styleId < STYLE_PRIME || styleId > STYLE_BLACK_IRIS) { return DEFAULT_STYLE; }
        return styleId;
    }

    function isPureBlackStyle(styleId as Number) as Boolean {
        return styleId == STYLE_BLACK_IRIS;
    }

    function baseLayoutStyle(styleId as Number) as Number {
        return clampStyle(styleId);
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

    function themeColors(themeId as Number) as Array<Number>? {
        if (themeId == THEME_LENS) { return [0xFF6A2B, 0x9B7BFF, 0xF2F4F7]; }
        if (themeId == THEME_COATING) { return [0x9B7BFF, 0xE055C8, 0xF2F4F7]; }
        if (themeId == THEME_ANODIZED) { return [0x3D8BFF, 0x7CE8FF, 0xDCEBFF]; }
        if (themeId == THEME_TITANIUM) { return [0xD5DBE3, 0x9AA7B8, 0xF2F4F7]; }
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
