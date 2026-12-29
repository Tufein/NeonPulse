import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;

// Configuration constants, tri-spectral dispersion palettes, property readers, and color math for Prisma.
module Cfg {
    // WatchFaceConfig style identifiers (must match resources/configs/watchface.xml)
    const STYLE_EDITORIAL = 1;    // Prism Editorial: diagonal crystal refraction planes + 6 frosted cut-crystal cards
    const STYLE_STAINED = 2;      // Stained Glass Stack: monumental stacked time + mosaic stained-glass flank bays
    const STYLE_WAVE = 3;         // Spectral Wave: flowing 3-ribbon iridescent sine waves + 6 floating glass pods
    const STYLE_FACET = 4;        // Facet Chrono: octagonal crystal prism dial + prismatic blades + 6 chamfered tiles
    const STYLE_BLACK_PRISM = 5;  // AMOLED Black Prism: pure #000000 canvas + #000000 card interiors + neon prism borders

    const SLOT_COUNT = 6;

    // Companion ColorTheme preset indices (must match resources/settings/settings.xml)
    const THEME_ON_WATCH = 0;
    const THEME_PRISM_CYAN = 1;
    const THEME_SPECTRAL_MAGENTA = 2;
    const THEME_ULTRAVIOLET = 3;
    const THEME_AURORA_MINT = 4;
    const THEME_SOLAR_AMBER = 5;
    const THEME_LASER_CORAL = 6;
    const THEME_PURE_BLACK = 7;

    // Micro-icon identifiers for complication cards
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
    const DEFAULT_STYLE = STYLE_EDITORIAL;
    const DEFAULT_ACCENT = 0x00F0FF;
    const DEFAULT_SECONDARY = 0x8A5CFF;
    const DEFAULT_TERTIARY = 0xFF3DA6;
    const DEFAULT_DATA = 0xFFFFFF;

    // Frosted dark crystal base tones (never painted when pure-black mode is active)
    const GLASS_BASE = 0x0D1320;
    const GLASS_TOP = 0x162033;
    const GLASS_SHADOW = 0x04060B;
    const LOW_BATT_RED = 0xFF4268;
    const MUTED_LABEL = 0xC6D6E8;

    // Vector font sizes (454x454 baseline) tuned for crisp AMOLED glanceability
    const FONT_INSET_TIME = 29.0;
    const FONT_SEC = 22.5;
    const FONT_DATE = 17.5;
    const FONT_TILE_VAL = 26.0;
    const FONT_TILE_VAL_COMPACT = 21.0;
    const FONT_TILE_LBL = 14.5;

    // Exact 16 on-watch accent colors (must match resources/configs/watchface.xml accentColors)
    const ACCENT_PALETTE = [
        0x00F0FF, // Prism Cyan
        0xFF3DA6, // Spectral Magenta
        0x9E6BFF, // Ultraviolet
        0x1CF2A8, // Aurora Mint
        0xFF5A5F, // Laser Coral
        0xFFB830, // Solar Amber
        0x3E82FF, // Electric Cobalt
        0xFF70B8, // Rose Prism
        0xC6FF2E, // Acid Lime
        0xFF7E2E, // Sunset Tangerine
        0x26E6D0, // Opal Turquoise
        0xD95CFF, // Orchid Neon
        0x66C7FF, // Glacier Blue
        0xF7D154, // Gold Quartz
        0xFF4268, // Crimson Beam
        0xF2F7FF  // Crystal White
    ];

    // Curated harmonic secondary dispersion colors for each of the 16 accents
    const SECONDARY_PALETTE = [
        0x8A5CFF, // Prism Cyan -> Ultraviolet
        0xFF8C42, // Spectral Magenta -> Amber Refract
        0x00E5FF, // Ultraviolet -> Prism Cyan
        0x00D4FF, // Aurora Mint -> Glacier Cyan
        0xFFB830, // Laser Coral -> Solar Amber
        0xFF5A79, // Solar Amber -> Coral Beam
        0x00F0FF, // Electric Cobalt -> Prism Cyan
        0xB07CFF, // Rose Prism -> Lilac Quartz
        0x1CF2A8, // Acid Lime -> Aurora Mint
        0xFF3DA6, // Sunset Tangerine -> Spectral Magenta
        0x5EA8FF, // Opal Turquoise -> Azure Glass
        0xFF4D9E, // Orchid Neon -> Prism Pink
        0x9E6BFF, // Glacier Blue -> Ultraviolet
        0xFF7E42, // Gold Quartz -> Amber Refract
        0xFF9436, // Crimson Beam -> Solar Flame
        0x66E5FF  // Crystal White -> Diamond Cyan
    ];

    // Curated iridescent tertiary dispersion colors completing each tri-spectral prism
    const TERTIARY_PALETTE = [
        0xFF3DA6, // Prism Cyan -> Spectral Magenta
        0x00E5FF, // Spectral Magenta -> Cyan Refract
        0xFF4BB4, // Ultraviolet -> Neon Rose
        0xA66BFF, // Aurora Mint -> Violet Aurora
        0xFF3DA6, // Laser Coral -> Hot Magenta
        0x38D9FF, // Solar Amber -> Sky Prism
        0xD95CFF, // Electric Cobalt -> Orchid Neon
        0x4CE8FF, // Rose Prism -> Ice Cyan
        0x00D4FF, // Acid Lime -> Electric Cyan
        0xFFD452, // Sunset Tangerine -> Gold Beam
        0xE57CFF, // Opal Turquoise -> Opal Orchid
        0x2CE6FF, // Orchid Neon -> Crystal Cyan
        0x40F5C4, // Glacier Blue -> Arctic Mint
        0x5EE8FF, // Gold Quartz -> Diamond Cyan
        0xB56BFF, // Crimson Beam -> Prism Violet
        0xE08CFF  // Crystal White -> Diamond Violet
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
        if (styleId < STYLE_EDITORIAL || styleId > STYLE_BLACK_PRISM) {
            return DEFAULT_STYLE;
        }
        return styleId;
    }

    // Returns true if styleId is the dedicated Full AMOLED Black (#000000) style.
    function isPureBlackStyle(styleId as Number) as Boolean {
        return (styleId == STYLE_BLACK_PRISM);
    }

    // Maps styleId to its structural tile layout archetype (1..4).
    function baseLayoutStyle(styleId as Number) as Number {
        if (styleId == STYLE_BLACK_PRISM) { return STYLE_EDITORIAL; }
        return clampStyle(styleId);
    }

    // Returns true for the analog-digital crystal chronograph style (Facet Chrono).
    function isAnalogStyle(styleId as Number) as Boolean {
        return (clampStyle(styleId) == STYLE_FACET);
    }

    // Returns the curated harmonic secondary spectral dispersion color for a chosen accent.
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
        var nr = (r * 55 + b * 45) / 100;
        var ng = (g * 60 + r * 40) / 100;
        var nb = (b * 55 + g * 45) / 100;
        return lerp((nr << 16) | (ng << 8) | nb, 0xFFFFFF, 0.16);
    }

    // Returns the curated iridescent tertiary spectral dispersion color for a chosen accent.
    function harmonicTertiary(acc as Number) as Number {
        var clean = acc & 0xFFFFFF;
        var n = ACCENT_PALETTE.size();
        for (var i = 0; i < n; i++) {
            if ((ACCENT_PALETTE[i] as Number) == clean) {
                return TERTIARY_PALETTE[i] as Number;
            }
        }
        var r = (clean >> 16) & 0xFF;
        var g = (clean >> 8) & 0xFF;
        var b = clean & 0xFF;
        var nr = (g * 55 + b * 45) / 100;
        var ng = (b * 55 + r * 45) / 100;
        var nb = (r * 55 + g * 45) / 100;
        return lerp((nr << 16) | (ng << 8) | nb, 0xFFFFFF, 0.20);
    }

    // Resolves companion ColorTheme preset to [accent, secondary, tertiary, dataColor].
    // Returns null for THEME_ON_WATCH (0) and THEME_PURE_BLACK (7) so on-watch colors remain active.
    function themeColors(themeId as Number) as Array<Number>? {
        if (themeId == THEME_PRISM_CYAN)       { return [0x00F0FF, 0x8A5CFF, 0xFF3DA6, 0xFFFFFF]; }
        if (themeId == THEME_SPECTRAL_MAGENTA) { return [0xFF3DA6, 0xFF8C42, 0x00E5FF, 0xFFD4EA]; }
        if (themeId == THEME_ULTRAVIOLET)      { return [0x9E6BFF, 0x00E5FF, 0xFF4BB4, 0xE2CCFF]; }
        if (themeId == THEME_AURORA_MINT)      { return [0x1CF2A8, 0x00D4FF, 0xA66BFF, 0xC2FCE8]; }
        if (themeId == THEME_SOLAR_AMBER)      { return [0xFFB830, 0xFF5A79, 0x38D9FF, 0xFFF0C7]; }
        if (themeId == THEME_LASER_CORAL)      { return [0xFF5A5F, 0xFFB830, 0xFF3DA6, 0xFFD0C9]; }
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
