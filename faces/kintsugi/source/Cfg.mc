import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;

// Configuration constants, palettes, property readers and color math for Kintsugi (urushi lacquer & gold seams).
module Cfg {
    const STYLE_URUSHI = 1;        // Urushi Analog (default)
    const STYLE_KINTSUGI_DIG = 2;  // Kintsugi Digital
    const STYLE_SHARD = 3;         // Shard Stack
    const STYLE_MENDED = 4;        // Mended Hybrid
    const STYLE_BLACK_LACQUER = 5; // Full AMOLED Black (#000000) Lacquer

    const SLOT_COUNT = 5;

    const THEME_ON_WATCH = 0;
    const THEME_KINTSUGI_GOLD = 1;
    const THEME_SHU = 2;
    const THEME_CELADON = 3;
    const THEME_SUMI = 4;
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

    const DEFAULT_STYLE = STYLE_URUSHI;
    const DEFAULT_ACCENT = 0xE8C27A;
    const DEFAULT_DATA = 0xF4EFE6;
    const CANVAS = 0x080706;
    const PLATE = 0x0D0B09;
    const SHARD = 0x12100D;
    const SEAL_FILL = 0xC6362A;
    const SEAL_TEXT = 0xFFF4EC;
    const TILE_BG = 0x12100D;
    const TILE_BG_ALT = 0x171410;
    const LOW_BATT_RED = 0xFF4557;
    const MUTED_LABEL = 0xC8BEAE;

    const FONT_HERO_TIME = 92.0;
    const FONT_MIN_TIME = 84.0;
    const FONT_INSET_TIME = 31.0;
    const FONT_DATE = 18.0;
    const FONT_TILE_VAL = 26.0;
    const FONT_TILE_VAL_COMPACT = 22.0;
    const FONT_TILE_LBL = 16.0;
    const FONT_AOD_TIME = 84.0;

    const ACCENT_PALETTE = [
        0xE8C27A, 0xE0483A, 0xF0D9A8, 0xD9814A, 0xFF7A3D, 0x6A87F5, 0x3FB8AF, 0x8FBF4A,
        0xF4EFE6, 0xA9A297, 0xD5DBE3, 0x9B7BFF, 0xFF9DB8, 0xC99A3E, 0x7FCFA8, 0x7CA8FF
    ];
    const SECONDARY_PALETTE = [
        0xF5DDA8, 0xE8C27A, 0xE8C27A, 0xF0D9A8, 0xFFC24A, 0x7CA8FF, 0x7FCFA8, 0xC6F03C,
        0xC8BEAE, 0xD5DBE3, 0xA9A297, 0xFF9DB8, 0xFFD3DE, 0xE8C27A, 0x3FB8AF, 0xA9C8F5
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
        if (styleId < STYLE_URUSHI || styleId > STYLE_BLACK_LACQUER) { return DEFAULT_STYLE; }
        return styleId;
    }

    function isPureBlackStyle(styleId as Number) as Boolean {
        return styleId == STYLE_BLACK_LACQUER;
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
        if (themeId == THEME_KINTSUGI_GOLD) { return [0xE8C27A, 0xF5DDA8, 0xF4EFE6]; }
        if (themeId == THEME_SHU) { return [0xE0483A, 0xE8C27A, 0xF4EFE6]; }
        if (themeId == THEME_CELADON) { return [0x7FCFA8, 0x3FB8AF, 0xF4EFE6]; }
        if (themeId == THEME_SUMI) { return [0xD5DBE3, 0xA9A297, 0xF4EFE6]; }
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
