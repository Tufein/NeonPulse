import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;

// Configuration constants, palettes, property readers and color math for Deck (hi-fi instrument rack).
module Cfg {
    const STYLE_RACK = 1;        // Rack Digital (counter band, default)
    const STYLE_SLIDE = 2;       // Slide-Rule Analog (linear scales)
    const STYLE_REEL = 3;        // Reel-to-Reel (reels + counter)
    const STYLE_MINIMAL = 4;     // Studio Minimal
    const STYLE_BLACK_RACK = 5;  // Full AMOLED Black (#000000) Rack

    const SLOT_COUNT = 6;

    const THEME_ON_WATCH = 0;
    const THEME_VFD_AMBER = 1;
    const THEME_PHOSPHOR = 2;
    const THEME_REDLINE = 3;
    const THEME_ALUMINIUM = 4;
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

    const DEFAULT_STYLE = STYLE_RACK;
    const DEFAULT_ACCENT = 0xFFB02E;
    const DEFAULT_DATA = 0xF5F1E8;
    const CANVAS = 0x141416;
    const PANEL = 0x1C1D21;
    const BRUSH = 0x2A2C31;
    const TILE_BG = 0x1C1D21;
    const TILE_BG_ALT = 0x232529;
    const LOW_BATT_RED = 0xFF4557;
    const MUTED_LABEL = 0xA9AEB8;
    const REDLINE = 0xFF4A3D;

    // Typography sizes (454x454 baseline)
    const FONT_HERO_TIME = 76.0;
    const FONT_MIN_TIME = 44.0;
    const FONT_INSET_TIME = 31.0;
    const FONT_SEC = 36.0;
    const FONT_DATE = 18.0;
    const FONT_TILE_VAL = 26.0;
    const FONT_TILE_VAL_COMPACT = 22.0;
    const FONT_TILE_LBL = 16.0;
    const FONT_AOD_TIME = 76.0;

    const ACCENT_PALETTE = [
        0xFFB02E, 0xFF7A3D, 0xFF4A3D, 0x5BE37A, 0x2FE0D8, 0x4D9BFF, 0xA77BFF, 0xFF5CB8,
        0xF5F1E8, 0xC8CCD2, 0xD9A441, 0xD98A4E, 0xFF8FA3, 0xC8F53B, 0x8FE4FF, 0x9AA3AE
    ];
    const SECONDARY_PALETTE = [
        0xFF7A3D, 0xFFB02E, 0xFFB02E, 0x2FE0D8, 0x4D9BFF, 0xA77BFF, 0xFF5CB8, 0xFF8FA3,
        0xC8CCD2, 0xF5F1E8, 0xFFB02E, 0xFFB02E, 0xFF5CB8, 0x5BE37A, 0x4D9BFF, 0xC8CCD2
    ];

    const DEFAULT_COMP_TYPES = [
        Complications.COMPLICATION_TYPE_BATTERY,
        Complications.COMPLICATION_TYPE_HEART_RATE,
        Complications.COMPLICATION_TYPE_STEPS,
        Complications.COMPLICATION_TYPE_BODY_BATTERY,
        Complications.COMPLICATION_TYPE_CALORIES,
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE
    ];

    function clampStyle(styleId as Number?) as Number {
        if (styleId == null) { return DEFAULT_STYLE; }
        if (styleId < STYLE_RACK || styleId > STYLE_BLACK_RACK) { return DEFAULT_STYLE; }
        return styleId;
    }

    function isPureBlackStyle(styleId as Number) as Boolean {
        return styleId == STYLE_BLACK_RACK;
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

    // Returns [accent, secondary, dataColor] for presets 1..4, else null.
    function themeColors(themeId as Number) as Array<Number>? {
        if (themeId == THEME_VFD_AMBER) { return [0xFFB02E, 0xFF7A3D, 0xF5F1E8]; }
        if (themeId == THEME_PHOSPHOR) { return [0x5BE37A, 0x2FE0D8, 0xF5F1E8]; }
        if (themeId == THEME_REDLINE) { return [0xFF4A3D, 0xFFB02E, 0xF5F1E8]; }
        if (themeId == THEME_ALUMINIUM) { return [0xC8CCD2, 0xF5F1E8, 0xF5F1E8]; }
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
