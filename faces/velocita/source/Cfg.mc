import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;

// Configuration constants, motorsport/avionics harmonic color palettes, property readers,
// and color math for Velocita.
module Cfg {
    // WatchFaceConfig style identifiers (must match resources/configs/watchface.xml)
    const STYLE_APEX = 1;           // Apex Tachometer: carbon analog-hybrid + 270 deg tach + 10-LED shift bar
    const STYLE_PITWALL = 2;        // Pitwall Telemetry: F1 steering-wheel digital dash + 12-LED bar + HR strip
    const STYLE_AVIONICS = 3;       // Avionics HUD: fighter primary flight display + pitch ladder + heading ring
    const STYLE_CHRONO_GT = 4;      // Chrono GT: Italian GT full-diameter chronograph + tachymeter bezel
    const STYLE_BLACK_PITWALL = 5;  // AMOLED Black Pitwall: pure #000000 canvas + #000000 pod interiors

    const SLOT_COUNT = 6;

    // Companion ColorTheme preset indices (must match tools/face_specs/velocita.json)
    const THEME_ON_WATCH = 0;
    const THEME_SCUDERIA = 1;
    const THEME_CYAN = 2;
    const THEME_LIME = 3;
    const THEME_PAPAYA = 4;
    const THEME_MARTINI = 5;
    const THEME_GOLD = 6;
    const THEME_PURE_BLACK = 7;

    // Micro-icon identifiers for cockpit telemetry pods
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
    const DEFAULT_STYLE = STYLE_APEX;
    const DEFAULT_ACCENT = 0xFF333D;   // Scuderia Red
    const DEFAULT_DATA = 0xF7F9FC;     // Cockpit White
    const POD_BG = 0x0C1017;           // Dark carbon-graphite pod fill
    const POD_BG_TOP = 0x151D2A;       // Upper CNC metallic chamfer bevel
    const POD_BG_ALT = 0x121822;       // Highlighted pod fill
    const REDLINE_COL = 0xFF333D;      // Motorsport redline crimson
    const LOW_BATT_RED = 0xFF333D;
    const MUTED_LABEL = 0xB8C7DA;

    // Shift-light LED tier colors (F1 steering-wheel progression)
    const LED_GREEN = 0x1ED760;
    const LED_AMBER = 0xFF9F1C;

    // 5-Zone HR telemetry colors (Z1 Cool -> Z5 Redline)
    const HR_ZONE_COLORS = [
        0x4DB8FF, // Z1 Recovery
        0x1ED760, // Z2 Endurance
        0xFFE033, // Z3 Tempo
        0xFF7A1A, // Z4 Threshold
        0xFF333D  // Z5 Redline
    ];

    // Exact 16 accent colors from resources/configs/watchface.xml
    const ACCENT_PALETTE = [
        0xFF333D, // Scuderia Red
        0xFF9F1C, // Racing Amber
        0x00E5FF, // Telemetry Cyan
        0xB8FF2C, // Pitwall Lime
        0x3385FF, // Martini Blue
        0xFF6A1A, // Papaya Orange
        0x1ED760, // British Racing Green
        0xF2C94C, // Carbon Gold
        0x9B6BFF, // Afterburner Violet
        0xE2E8F0, // Titanium Silver
        0x00E699, // Cockpit Emerald
        0xFFE033, // Apex Yellow
        0xFF2E7E, // Crimson Laser
        0x7CE8FF, // Mach Ice
        0x4DB8FF, // Gulf Sky
        0xF8FAFC  // Stealth White
    ];

    // 16 curated harmonic secondary motorsport/avionics telemetry colors
    const SECONDARY_PALETTE = [
        0xFF9F1C, // Scuderia Red -> Racing Amber
        0xFF333D, // Racing Amber -> Scuderia Redline
        0x389BFF, // Telemetry Cyan -> Avionics Azure
        0x00E699, // Pitwall Lime -> Cockpit Emerald
        0xFF333D, // Martini Blue -> Martini Racing Red
        0x00C2FF, // Papaya Orange -> Telemetry Blue
        0xD4AF37, // British Racing Green -> Aston Gold
        0xFF8C24, // Carbon Gold -> Racing Amber
        0x00E5FF, // Afterburner Violet -> Mach Cyan
        0xFF333D, // Titanium Silver -> Redline Crimson
        0xB8FF2C, // Cockpit Emerald -> Pitwall Lime
        0xFF6A1A, // Apex Yellow -> Papaya Ember
        0x00E5FF, // Crimson Laser -> Telemetry Cyan
        0x3385FF, // Mach Ice -> Martini Cobalt
        0xFF7A1A, // Gulf Sky -> Gulf Heritage Orange
        0x00E5FF  // Stealth White -> HUD Cyan
    ];

    // Default native complications for slots 1..6 (0-indexed; matches watchface.xml)
    const DEFAULT_COMP_TYPES = [
        Complications.COMPLICATION_TYPE_BATTERY,
        Complications.COMPLICATION_TYPE_HEART_RATE,
        Complications.COMPLICATION_TYPE_STEPS,
        Complications.COMPLICATION_TYPE_CALORIES,
        Complications.COMPLICATION_TYPE_BODY_BATTERY,
        Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE
    ];

    function clampStyle(styleId as Number?) as Number {
        if (styleId == null) { return DEFAULT_STYLE; }
        if (styleId < STYLE_APEX || styleId > STYLE_BLACK_PITWALL) {
            return DEFAULT_STYLE;
        }
        return styleId;
    }

    // Returns true if styleId is the dedicated Full AMOLED Black (#000000) style.
    function isPureBlackStyle(styleId as Number) as Boolean {
        return (styleId == STYLE_BLACK_PITWALL);
    }

    // Maps any style (1..5) to its structural layout archetype (1..4).
    function baseLayoutStyle(styleId as Number) as Number {
        if (styleId == STYLE_BLACK_PITWALL) { return STYLE_PITWALL; }
        return clampStyle(styleId);
    }

    // Returns true for motorsport analog/hybrid styles (Apex Tachometer & Chrono GT).
    function isAnalogStyle(styleId as Number) as Boolean {
        var b = baseLayoutStyle(styleId);
        return (b == STYLE_APEX || b == STYLE_CHRONO_GT);
    }

    // Returns the curated harmonic secondary telemetry color paired with a chosen accent color.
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
        var nr = ((r * 72 + b * 28) / 100);
        var ng = ((g * 76 + r * 24) / 100);
        var nb = ((b * 72 + g * 28) / 100);
        var shifted = (nr << 16) | (ng << 8) | nb;
        return lerp(shifted, 0xFFFFFF, 0.16);
    }

    // Resolves companion ColorTheme preset to [accent, secondary, dataColor].
    // Returns null for THEME_ON_WATCH (0) and THEME_PURE_BLACK (7) so on-watch colors remain active.
    function themeColors(themeId as Number) as Array<Number>? {
        if (themeId == THEME_SCUDERIA) { return [0xFF333D, 0xFF9F1C, 0xF7F9FC]; }
        if (themeId == THEME_CYAN)     { return [0x00E5FF, 0x389BFF, 0xC4F0FF]; }
        if (themeId == THEME_LIME)     { return [0xB8FF2C, 0x00E699, 0xDCFFB8]; }
        if (themeId == THEME_PAPAYA)   { return [0xFF6A1A, 0x00C2FF, 0xFFE0A8]; }
        if (themeId == THEME_MARTINI)  { return [0x3385FF, 0xFF333D, 0xF7F9FC]; }
        if (themeId == THEME_GOLD)     { return [0xF2C94C, 0xFF8C24, 0xFFE0A8]; }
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
