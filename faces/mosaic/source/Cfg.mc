import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;

// Configuration constants, harmonic color palettes, property readers, and color math for Mosaic.
module Cfg {
    // WatchFaceConfig style identifiers (must match resources/configs/watchface.xml)
    const STYLE_STUDIO = 1;        // Rich architectural hybrid: sculpted dial + digital inset + 6 tiles
    const STYLE_GRID = 2;          // Rich modular digital dashboard + 1+3+2 beveled tile grid
    const STYLE_CHRONO = 3;        // Full-diameter horological analog + 6 orbital subdials
    const STYLE_MINIMAL = 4;       // Luxury editorial minimal digital + 6 slim glass perimeter tiles
    const STYLE_BLACK_STUDIO = 5;  // Full AMOLED Black (#000000) Studio Hybrid
    const STYLE_BLACK_GRID = 6;    // Full AMOLED Black (#000000) Grid Digital
    const STYLE_BLACK_CHRONO = 7;  // Full AMOLED Black (#000000) Chrono Analog

    const SLOT_COUNT = 6;

    // Companion ColorTheme preset indices
    const THEME_ON_WATCH = 0;
    const THEME_AURORA_TEAL = 1;
    const THEME_SOLAR_GOLD = 2;
    const THEME_ROYAL_VIOLET = 3;
    const THEME_ARCTIC_ICE = 4;
    const THEME_EMBER_CORAL = 5;
    const THEME_EMERALD_VOLT = 6;
    const THEME_TITANIUM_MONO = 7;
    const THEME_PURE_BLACK = 8;

    // Micro-icon identifiers for complication tiles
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

    // Flagship defaults when native WatchFaceConfig values are null/unset
    const DEFAULT_STYLE = STYLE_STUDIO;
    const DEFAULT_ACCENT = 0x00E5D4;
    const DEFAULT_DATA = 0xF4F7FC;
    const TILE_BG = 0x111824;
    const TILE_BG_TOP = 0x192334;
    const TILE_BG_ALT = 0x152030;
    const LOW_BATT_RED = 0xFF4557;
    const MUTED_LABEL = 0xB2C0D4;

    // Typography sizes (454x454 baseline, scaled proportionally for other screen widths)
    const FONT_HERO_TIME = 96.0;
    const FONT_MIN_TIME = 104.0;
    const FONT_INSET_TIME = 31.0;
    const FONT_SEC = 23.0;
    const FONT_DATE = 19.0;
    const FONT_TILE_VAL = 26.0;
    const FONT_TILE_VAL_COMPACT = 22.0;
    const FONT_TILE_LBL = 16.0;
    const FONT_AOD_TIME = 86.0;

    // Curated 18-color accent table (must match watchface.xml accentColors)
    // and paired harmonic secondary accent for rich dual-tone AMOLED depth.
    const ACCENT_PALETTE = [
        0x00E5D4, // Luminous Teal
        0x00F0FF, // Electric Aqua
        0x38B6FF, // Sky Azure
        0x4D7CFF, // Cobalt Blue
        0x9B6BFF, // Royal Violet
        0xC75CFF, // Amethyst
        0xFF3FA4, // Neon Magenta
        0xFF6B9D, // Rose Quartz
        0xFF5757, // Crimson Coral
        0xFF7A2F, // Ember Orange
        0xFFAA2B, // Warm Amber
        0xF5C842, // Solar Gold
        0xC8F53B, // Volt Lime
        0x22E58A, // Emerald Mint
        0x63F5B8, // Jade Mist
        0x7CE8FF, // Arctic Ice
        0xD4AF7A, // Brushed Bronze
        0xF0F4FA  // Titanium Mono
    ];

    const SECONDARY_PALETTE = [
        0x38B6FF, // Teal -> Glacier Azure
        0x4D7CFF, // Aqua -> Cobalt Pulse
        0x00E5D4, // Sky -> Teal Sheen
        0x8A63FF, // Cobalt -> Indigo Violet
        0xE066FF, // Violet -> Orchid Glow
        0xFF5CA8, // Amethyst -> Magenta Bloom
        0xFF8C42, // Magenta -> Sunset Ember
        0xFFB86C, // Rose -> Champagne Peach
        0xFFA033, // Coral -> Solar Amber
        0xFFD147, // Ember -> Molten Gold
        0xFF5E5B, // Amber -> Burnt Coral
        0xFFE48F, // Gold -> Champagne Lume
        0x22E58A, // Lime -> Emerald Pulse
        0x00D8EB, // Emerald -> Lagoon Aqua
        0x7CE8FF, // Jade -> Glacier Ice
        0x4D9BFF, // Ice -> Polar Cobalt
        0xF5DCA8, // Bronze -> Warm Champagne
        0x9AB0C9  // Mono -> Brushed Steel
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
        if (styleId < STYLE_STUDIO || styleId > STYLE_BLACK_CHRONO) {
            return DEFAULT_STYLE;
        }
        return styleId;
    }

    // Returns true if styleId is a dedicated Full AMOLED Black (#000000) style.
    function isPureBlackStyle(styleId as Number) as Boolean {
        return (styleId == STYLE_BLACK_STUDIO ||
                styleId == STYLE_BLACK_GRID ||
                styleId == STYLE_BLACK_CHRONO);
    }

    // Maps any style (1..7) to its structural layout archetype (1..4).
    function baseLayoutStyle(styleId as Number) as Number {
        if (styleId == STYLE_BLACK_STUDIO) { return STYLE_STUDIO; }
        if (styleId == STYLE_BLACK_GRID) { return STYLE_GRID; }
        if (styleId == STYLE_BLACK_CHRONO) { return STYLE_CHRONO; }
        return clampStyle(styleId);
    }

    // Returns true for hybrid or full-analog styles (including AMOLED Black analog variants).
    function isAnalogStyle(styleId as Number) as Boolean {
        var b = baseLayoutStyle(styleId);
        return (b == STYLE_STUDIO || b == STYLE_CHRONO);
    }

    // Returns the curated harmonic secondary accent color paired with a chosen accent color.
    function harmonicSecondary(acc as Number) as Number {
        var clean = acc & 0xFFFFFF;
        var n = ACCENT_PALETTE.size();
        for (var i = 0; i < n; i++) {
            if ((ACCENT_PALETTE[i] as Number) == clean) {
                return SECONDARY_PALETTE[i] as Number;
            }
        }
        // Fallback harmonic shift for arbitrary custom colors: lift slightly toward ice/white
        var r = (clean >> 16) & 0xFF;
        var g = (clean >> 8) & 0xFF;
        var b = clean & 0xFF;
        var nr = ((r * 75 + b * 25) / 100);
        var ng = ((g * 78 + r * 22) / 100);
        var nb = ((b * 75 + g * 25) / 100);
        var shifted = (nr << 16) | (ng << 8) | nb;
        return lerp(shifted, 0xFFFFFF, 0.18);
    }

    // Resolves companion ColorTheme preset to [accent, secondary, dataColor].
    // Returns null for THEME_ON_WATCH (0) and THEME_PURE_BLACK (8) so native on-watch colors stay active.
    function themeColors(themeId as Number) as Array<Number>? {
        if (themeId == THEME_AURORA_TEAL) { return [0x00E5D4, 0x38B6FF, 0xF4F7FC]; }
        if (themeId == THEME_SOLAR_GOLD) { return [0xF5C842, 0xFF7A2F, 0xF5E4C3]; }
        if (themeId == THEME_ROYAL_VIOLET) { return [0x9B6BFF, 0xFF3FA4, 0xD9C2FF]; }
        if (themeId == THEME_ARCTIC_ICE) { return [0x7CE8FF, 0x4D7CFF, 0xFFFFFF]; }
        if (themeId == THEME_EMBER_CORAL) { return [0xFF5757, 0xFFAA2B, 0xF5E4C3]; }
        if (themeId == THEME_EMERALD_VOLT) { return [0x22E58A, 0xC8F53B, 0xB8F5E4]; }
        if (themeId == THEME_TITANIUM_MONO) { return [0xF0F4FA, 0x9AB0C9, 0xFFFFFF]; }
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
