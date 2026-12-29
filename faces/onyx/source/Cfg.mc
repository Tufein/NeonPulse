import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;

// Configuration constants, haute-horlogerie color palettes, property readers, and color math for Onyx.
module Cfg {
    // WatchFaceConfig style identifiers (must match resources/configs/watchface.xml)
    const STYLE_TOURBILLON = 1;       // Tourbillon Open-Heart: obsidian guilloche + 6 o'clock open-heart tourbillon
    const STYLE_CERAMIC = 2;          // Obsidian Ceramic Hybrid: upper guilloche sub-dial + framed digital aperture
    const STYLE_GRAND_DIGITAL = 3;    // Grand Complication Digital: monumental time + mini tourbillon + 2x2 ceramic grid
    const STYLE_SKELETON = 4;         // Skeleton Noir: exposed movement bridges + gears + hollow skeleton hands
    const STYLE_BLACK_TOURBILLON = 5; // AMOLED Black Tourbillon: pure #000000 background & tile interiors

    const SLOT_COUNT = 5;

    // Companion ColorTheme preset indices (matches properties.xml / settings.xml)
    const THEME_ON_WATCH = 0;
    const THEME_CHAMPAGNE = 1;
    const THEME_ROSE = 2;
    const THEME_PLATINUM = 3;
    const THEME_SAPPHIRE = 4;
    const THEME_EMERALD = 5;
    const THEME_RUBY = 6;
    const THEME_PURE_BLACK = 7;

    // Micro-icon identifiers for complication registers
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

    // Flagship haute-horlogerie defaults when native WatchFaceConfig values are null/unset
    const DEFAULT_STYLE = STYLE_TOURBILLON;
    const DEFAULT_ACCENT = 0xE6C173;  // Champagne Gold
    const DEFAULT_DATA = 0xF6F2E9;    // Ivory Pearl
    const CERAMIC_BG = 0x0E1015;
    const CERAMIC_TOP = 0x171B23;
    const CERAMIC_ALT = 0x13171F;
    const LOW_BATT_RED = 0xF04E62;
    const MUTED_LABEL = 0x9C9EA8;
    const RUBY_DEEP = 0xC41645;
    const RUBY_BRIGHT = 0xFF3E6C;
    const BLUED_STEEL = 0x3C7CE8;

    // Curated 16-color luxury accent palette (must match watchface.xml accentColors)
    // paired with 16 harmonic haute-horlogerie secondary metals & enamels.
    const ACCENT_PALETTE = [
        0xE6C173, // Champagne Gold
        0xE8A690, // Rose Gold
        0xDCE4EE, // Brushed Platinum
        0x4C8DFF, // Royal Sapphire
        0x28D68D, // Emerald Enamel
        0xF04E62, // Ruby Crimson
        0xD98A4E, // Tourbillon Copper
        0x5A74FF, // Midnight Cobalt
        0x82D8FF, // Ice Rhodium
        0xB67AFF, // Imperial Amethyst
        0xC99E67, // Obsidian Bronze
        0x2EE6D6, // Tiffany Aqua
        0xF2E5C6, // Vintage Ivory
        0x34C77B, // Racing Green
        0xF5A13B, // Amber Cognac
        0xF2F5FA  // Pure Silver
    ];

    const SECONDARY_PALETTE = [
        0xC7D4E6, // Champagne Gold -> Brushed Rhodium
        0xF4D4B0, // Rose Gold -> Champagne Lume
        0x7FB8F2, // Brushed Platinum -> Blued Steel
        0xDCE4EE, // Royal Sapphire -> White Gold
        0xE6C173, // Emerald Enamel -> Champagne Gold
        0xE8B878, // Ruby Crimson -> Warm Gold
        0xF2D29B, // Tourbillon Copper -> Burnished Brass
        0x94C8FF, // Midnight Cobalt -> Glacier Rhodium
        0x5E94FF, // Ice Rhodium -> Sapphire Glaze
        0xE8B8D8, // Imperial Amethyst -> Rose Pearl
        0xF0D8AE, // Obsidian Bronze -> Sunlit Champagne
        0xE4ECF5, // Tiffany Aqua -> Polished Platinum
        0xD9A86C, // Vintage Ivory -> Aged Gold
        0xE8C882, // Racing Green -> Heritage Gold
        0xFCE0A6, // Amber Cognac -> Honey Gold
        0x8FB2D9  // Pure Silver -> Blued Steel
    ];

    // Default native complications for slots 1..5 (matches watchface.xml)
    const DEFAULT_COMP_TYPES = [
        Complications.COMPLICATION_TYPE_BATTERY,
        Complications.COMPLICATION_TYPE_STEPS,
        Complications.COMPLICATION_TYPE_HEART_RATE,
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE,
        Complications.COMPLICATION_TYPE_BODY_BATTERY
    ];

    function clampStyle(styleId as Number?) as Number {
        if (styleId == null) { return DEFAULT_STYLE; }
        if (styleId < STYLE_TOURBILLON || styleId > STYLE_BLACK_TOURBILLON) {
            return DEFAULT_STYLE;
        }
        return styleId;
    }

    // Returns true if styleId is the dedicated Full AMOLED Black (#000000) style.
    function isPureBlackStyle(styleId as Number) as Boolean {
        return (styleId == STYLE_BLACK_TOURBILLON);
    }

    // Maps any style (1..5) to its base layout archetype (1..4).
    function baseLayoutStyle(styleId as Number) as Number {
        if (styleId == STYLE_BLACK_TOURBILLON) { return STYLE_TOURBILLON; }
        return clampStyle(styleId);
    }

    // Returns true for styles whose primary AOD representation is analog hands.
    function isAnalogStyle(styleId as Number) as Boolean {
        var b = baseLayoutStyle(styleId);
        return (b != STYLE_GRAND_DIGITAL);
    }

    // Returns the curated harmonic secondary color paired with a chosen accent color.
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
        var nr = (r * 74 + b * 26) / 100;
        var ng = (g * 78 + r * 22) / 100;
        var nb = (b * 74 + g * 26) / 100;
        var shifted = (nr << 16) | (ng << 8) | nb;
        return lerp(shifted, 0xF6F2E9, 0.22);
    }

    // Resolves companion ColorTheme preset to [accent, secondary, dataColor].
    // Returns null for THEME_ON_WATCH (0) and THEME_PURE_BLACK (7) so on-watch colors stay active.
    function themeColors(themeId as Number) as Array<Number>? {
        if (themeId == THEME_CHAMPAGNE) { return [0xE6C173, 0xC7D4E6, 0xF6F2E9]; }
        if (themeId == THEME_ROSE)      { return [0xE8A690, 0xF4D4B0, 0xF6F2E9]; }
        if (themeId == THEME_PLATINUM)  { return [0xDCE4EE, 0x7FB8F2, 0xFFFFFF]; }
        if (themeId == THEME_SAPPHIRE)  { return [0x4C8DFF, 0xDCE4EE, 0xD9E2EC]; }
        if (themeId == THEME_EMERALD)   { return [0x28D68D, 0xE6C173, 0xF6F2E9]; }
        if (themeId == THEME_RUBY)      { return [0xF04E62, 0xE8B878, 0xF6F2E9]; }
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
