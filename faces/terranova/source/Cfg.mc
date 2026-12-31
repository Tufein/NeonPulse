import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;

// Configuration constants, earthy alpine harmonic palettes, property readers, and color math for Terranova.
module Cfg {
    // WatchFaceConfig style identifiers (must match resources/configs/watchface.xml)
    const STYLE_ALPINE = 1;        // Alpine Expedition: engraved topo dial + 360 compass bezel + broad-arrow hands + 5 bays
    const STYLE_TOPO_DIGITAL = 2;  // Topo Digital: sliding heading tape + hero digital + animated terrain waves + 5 bays
    const STYLE_COMPASS = 3;       // Compass Rose Hybrid: etched 8-point rose + skeleton hands + 6h digital + 5 bays
    const STYLE_SUMMIT = 4;        // Summit Horizon: golden-hour daylight arc + bold summit time + parallax ridge + 5 bays
    const STYLE_BLACK_FIELD = 5;   // AMOLED Black Field: pure #000000 canvas + #000000 bay interiors + stealth compass analog

    const SLOT_COUNT = 5;

    // Companion ColorTheme preset indices (must match properties.xml / settings.xml)
    const THEME_ON_WATCH = 0;
    const THEME_COPPER = 1;
    const THEME_MOSS = 2;
    const THEME_GOLD = 3;
    const THEME_GLACIER = 4;
    const THEME_TERRACOTTA = 5;
    const THEME_NIGHT_RED = 6;
    const THEME_PURE_BLACK = 7;

    // Micro-icon identifiers for expedition complication bays
    const ICON_NONE = 0;
    const ICON_BATT = 1;
    const ICON_ALT = 2;
    const ICON_TEMP = 3;
    const ICON_STEPS = 4;
    const ICON_HR = 5;
    const ICON_BODY = 6;
    const ICON_CAL = 7;
    const ICON_WEATHER = 8;
    const ICON_TIME = 9;
    const ICON_BARO = 10;
    const ICON_MSG = 11;
    const ICON_TREND = 12;

    // Flagship defaults when native WatchFaceConfig values are null/unset
    const DEFAULT_STYLE = STYLE_ALPINE;
    const DEFAULT_ACCENT = 0xE88B48; // Expedition Copper
    const DEFAULT_DATA = 0xF4EFE6;   // Parchment Cream
    const BAY_BG = 0x10161B;
    const BAY_BG_TOP = 0x182128;
    const BAY_BG_ALT = 0x151E24;
    const LOW_BATT_RED = 0xF04A4A;
    const MUTED_LABEL = 0xB4C0C8; // Brightened expedition silver-slate for 454x454 AMOLED legibility

    // Readability-calibrated vector font sizes at 454x454 logical pixels
    const FONT_BAY_LBL = 16.0;
    const FONT_BAY_VAL = 26.0;
    const FONT_BAY_VAL_COMPACT = 22.0;
    const FONT_DEG = 15.0;
    const FONT_CARDINAL = 18.0;
    const FONT_DATE = 18.5;
    const FONT_SEC = 21.5;
    const FONT_INSET_TIME = 29.0;

    // Exact 16-color accent table matching resources/configs/watchface.xml <accentColors>
    const ACCENT_PALETTE = [
        0xE88B48, // Expedition Copper
        0x5BD97A, // Alpine Moss
        0xF0C24B, // Summit Gold
        0x4DD6E8, // Glacier Cyan
        0xE86343, // Canyon Terracotta
        0xA8C952, // Compass Olive
        0x26C485, // Pine Emerald
        0x66AEFF, // Nordic Sky
        0xFF6B2B, // Rescue Orange
        0xDFC18D, // Desert Sand
        0xF04A4A, // Night Ops Red
        0x9AB4CC, // Slate Steel
        0x7CE6B8, // Lichen Mint
        0xF5A438, // Ochre Amber
        0xA682FF, // Tundra Violet
        0xEFF4F8  // Summit White
    ];

    // Curated 16 earthy/alpine harmonic secondary colors paired 1:1 with ACCENT_PALETTE
    const SECONDARY_PALETTE = [
        0xF0C24B, // Copper -> Summit Gold
        0xDFC18D, // Moss -> Desert Sand
        0xE88B48, // Gold -> Expedition Copper
        0x9AB4CC, // Glacier -> Slate Steel
        0xF5A438, // Terracotta -> Ochre Amber
        0xDFC18D, // Olive -> Desert Sand
        0x7CE6B8, // Pine -> Lichen Mint
        0x4DD6E8, // Sky -> Glacier Cyan
        0xF0C24B, // Rescue -> Summit Gold
        0xE88B48, // Sand -> Expedition Copper
        0xFF8C42, // Night Ops Red -> Tactical Amber
        0x4DD6E8, // Slate Steel -> Glacier Cyan
        0x5BD97A, // Lichen Mint -> Alpine Moss
        0xE86343, // Ochre Amber -> Canyon Terracotta
        0x66AEFF, // Tundra Violet -> Nordic Sky
        0x9AB4CC  // Summit White -> Slate Steel
    ];

    // Default native complications for slots 1..5 (0-indexed array, matches watchface.xml)
    const DEFAULT_COMP_TYPES = [
        Complications.COMPLICATION_TYPE_BATTERY,
        Complications.COMPLICATION_TYPE_ALTITUDE,
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE,
        Complications.COMPLICATION_TYPE_STEPS,
        Complications.COMPLICATION_TYPE_HEART_RATE
    ];

    function clampStyle(styleId as Number?) as Number {
        if (styleId == null) { return DEFAULT_STYLE; }
        if (styleId < STYLE_ALPINE || styleId > STYLE_BLACK_FIELD) {
            return DEFAULT_STYLE;
        }
        return styleId;
    }

    // Returns true if styleId is the dedicated Full AMOLED Black (#000000) expedition style.
    function isPureBlackStyle(styleId as Number) as Boolean {
        return (styleId == STYLE_BLACK_FIELD);
    }

    // Maps any style (1..5) to its structural layout archetype (1..4).
    function baseLayoutStyle(styleId as Number) as Number {
        if (styleId == STYLE_BLACK_FIELD) { return STYLE_ALPINE; }
        return clampStyle(styleId);
    }

    // Returns true for analog / hybrid styles (Alpine, Compass Rose, AMOLED Black Field).
    function isAnalogStyle(styleId as Number) as Boolean {
        var b = baseLayoutStyle(styleId);
        return (b == STYLE_ALPINE || b == STYLE_COMPASS);
    }

    // Returns the curated earthy/alpine harmonic secondary color paired with a chosen accent color.
    function harmonicSecondary(acc as Number) as Number {
        var clean = acc & 0xFFFFFF;
        var n = ACCENT_PALETTE.size();
        for (var i = 0; i < n; i++) {
            if ((ACCENT_PALETTE[i] as Number) == clean) {
                return SECONDARY_PALETTE[i] as Number;
            }
        }
        // Fallback warm alpine harmonic shift for arbitrary custom colors
        var r = (clean >> 16) & 0xFF;
        var g = (clean >> 8) & 0xFF;
        var b = clean & 0xFF;
        var nr = ((r * 78 + g * 22) / 100);
        var ng = ((g * 76 + r * 24) / 100);
        var nb = ((b * 72 + g * 28) / 100);
        var shifted = (nr << 16) | (ng << 8) | nb;
        return lerp(shifted, 0xF4EFE6, 0.20);
    }

    // Resolves companion ColorTheme preset to [accent, secondary, dataColor].
    // Returns null for THEME_ON_WATCH (0) and THEME_PURE_BLACK (7) so native on-watch colors stay active.
    function themeColors(themeId as Number) as Array<Number>? {
        if (themeId == THEME_COPPER) { return [0xE88B48, 0xF0C24B, 0xF4EFE6]; }
        if (themeId == THEME_MOSS) { return [0x5BD97A, 0xDFC18D, 0xCEF0D6]; }
        if (themeId == THEME_GOLD) { return [0xF0C24B, 0xE88B48, 0xFFE0A3]; }
        if (themeId == THEME_GLACIER) { return [0x4DD6E8, 0x9AB4CC, 0xCCEFFF]; }
        if (themeId == THEME_TERRACOTTA) { return [0xE86343, 0xF5A438, 0xFFD2B8]; }
        if (themeId == THEME_NIGHT_RED) { return [0xF04A4A, 0xFF8C42, 0xFFD2B8]; }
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
