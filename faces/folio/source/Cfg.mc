import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;

// Configuration constants, dual (paper/black) palettes, property readers and color math for Folio.
module Cfg {
    const STYLE_ALMANAC = 1;    // Almanac Analog (default)
    const STYLE_LETTERPRESS = 2; // Letterpress Digital
    const STYLE_BROADSIDE = 3;  // Broadside Analog
    const STYLE_RUBRIC = 4;     // Rubric Minimal
    const STYLE_BLACK_FOLIO = 5; // Full AMOLED Black (#000000) Folio

    const SLOT_COUNT = 5;

    const THEME_ON_WATCH = 0;
    const THEME_PRUSSIAN = 1;
    const THEME_POSTRED = 2;
    const THEME_FOREST = 3;
    const THEME_INKMONO = 4;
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

    const DEFAULT_STYLE = STYLE_ALMANAC;
    const DEFAULT_ACCENT = 0x1F4E8C;
    const DEFAULT_DATA = 0x14110F;
    const PAPER = 0xEFE9DC;
    const CARD_SHADOW = 0xD9D0BE;
    const RULE_LINE = 0xA89C84;
    const TILE_BG = 0xEFE9DC;
    const TILE_BG_ALT = 0xE7DFCE;
    const LOW_BATT_RED = 0xB3371F;
    const LOW_BATT_RED_BLACK = 0xFF6B5E;
    const MUTED_LABEL = 0x5A5248;
    const MUTED_LABEL_BLACK = 0xA9A297;

    const FONT_HERO_TIME = 88.0;
    const FONT_DATE = 18.0;
    const FONT_TILE_VAL = 26.0;
    const FONT_TILE_VAL_COMPACT = 22.0;
    const FONT_TILE_LBL = 16.0;
    const FONT_AOD_TIME = 86.0;

    // Editor (paper) accent table, index-aligned with the black table below.
    const ACCENT_PALETTE = [
        0x1F4E8C, 0xB3371F, 0x14110F, 0x1F6B4A, 0x6B2F6B, 0x7E5617, 0x146B6B, 0x3F4A57,
        0x6B4A2F, 0x2B3FA8, 0x8C2F3A, 0x5B6B1F, 0x4A4A4A, 0x0E6B8C, 0x8C1F6B, 0x7A5C18
    ];
    const SECONDARY_PALETTE = [
        0x8C2F3A, 0x1F4E8C, 0xB3371F, 0x7E5617, 0x8C2F3A, 0x1F6B4A, 0x0E6B8C, 0x1F4E8C,
        0x7E5617, 0x8C2F3A, 0x1F4E8C, 0x1F6B4A, 0xB3371F, 0x146B6B, 0x2B3FA8, 0x6B4A2F
    ];
    const ACCENT_BLACK = [
        0x7FB2FF, 0xFF8A73, 0xF2EDE4, 0x6FE0A8, 0xD89BFF, 0xF0C060, 0x5FE0D8, 0xA9B8C8,
        0xD9A87A, 0x8FA8FF, 0xFF8FA3, 0xC6E06B, 0xC8CCD2, 0x5FC8F0, 0xFF8AD0, 0xE8C27A
    ];
    const SECONDARY_BLACK = [
        0xFF8A73, 0x7FB2FF, 0xFF8A73, 0xF0C060, 0xFF8FA3, 0x6FE0A8, 0x5FC8F0, 0x7FB2FF,
        0xF0C060, 0xFF8FA3, 0x7FB2FF, 0x6FE0A8, 0xFF8A73, 0x5FE0D8, 0x8FA8FF, 0xD9A87A
    ];
    const DATA_PAPER = [
        0x14110F, 0x241F1B, 0x3A2E24, 0x3F4A57, 0x1B467E, 0x7E2A34, 0x17523A, 0x4F483F, 0x4A4A4A, 0x000000
    ];
    const DATA_BLACK = [
        0xF2EDE4, 0xE4DDD0, 0xD9CFC0, 0xC8D2DE, 0xA9C8F5, 0xF5B8C0, 0xA8E0C4, 0xA9A297, 0xC8CCD2, 0xFFFFFF
    ];

    const DEFAULT_COMP_TYPES = [
        Complications.COMPLICATION_TYPE_BATTERY,
        Complications.COMPLICATION_TYPE_STEPS,
        Complications.COMPLICATION_TYPE_CALORIES,
        Complications.COMPLICATION_TYPE_HEART_RATE,
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE
    ];

    function clampStyle(styleId as Number?) as Number {
        if (styleId == null) { return DEFAULT_STYLE; }
        if (styleId < STYLE_ALMANAC || styleId > STYLE_BLACK_FOLIO) { return DEFAULT_STYLE; }
        return styleId;
    }

    function isPureBlackStyle(styleId as Number) as Boolean {
        return styleId == STYLE_BLACK_FOLIO;
    }

    function baseLayoutStyle(styleId as Number) as Number {
        return clampStyle(styleId);
    }

    function accentIndex(acc as Number) as Number {
        var clean = acc & 0xFFFFFF;
        for (var i = 0; i < ACCENT_PALETTE.size(); i++) {
            if (ACCENT_PALETTE[i] == clean) { return i; }
        }
        for (var j = 0; j < ACCENT_BLACK.size(); j++) {
            if (ACCENT_BLACK[j] == clean) { return j; }
        }
        return -1;
    }

    function dataIndex(dat as Number) as Number {
        var clean = dat & 0xFFFFFF;
        for (var i = 0; i < DATA_PAPER.size(); i++) {
            if (DATA_PAPER[i] == clean) { return i; }
        }
        for (var j = 0; j < DATA_BLACK.size(); j++) {
            if (DATA_BLACK[j] == clean) { return j; }
        }
        return -1;
    }

    function harmonicSecondary(acc as Number) as Number {
        var idx = accentIndex(acc);
        if (idx >= 0) { return SECONDARY_PALETTE[idx] as Number; }
        var clean = acc & 0xFFFFFF;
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
        if (themeId == THEME_PRUSSIAN) { return [0x1F4E8C, 0x8C2F3A, 0x14110F]; }
        if (themeId == THEME_POSTRED) { return [0xB3371F, 0x1F4E8C, 0x14110F]; }
        if (themeId == THEME_FOREST) { return [0x1F6B4A, 0x7E5617, 0x14110F]; }
        if (themeId == THEME_INKMONO) { return [0x14110F, 0xB3371F, 0x14110F]; }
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
