import Toybox.Application;
import Toybox.Lang;

// Settings lookup and color themes for Solstice.
module Cfg {
    // Theme rows: [accent, primary/hands/time, secondary/ticks/labels, bg]
    const THEME_COLS = 4;
    const THEMES = [
        0xF4B860, 0xF7F2E8, 0x8F877B, 0x000000, // Solar
        0x7CE0FF, 0xF2F7FB, 0x7A8D9E, 0x000000, // Ice
        0xFFFFFF, 0xFFFFFF, 0x858B94, 0x000000  // Mono
    ];

    // Accent override list: 0 = theme default, 1..5 = fixed colors.
    const ACCENTS = [0x000000, 0xF4B860, 0x7CE0FF, 0xFF6B6B, 0x4BE3A6, 0xFFFFFF];
    const BACKGROUNDS = [0x000000, 0x0D0E12, 0x100E0C, 0x08131B];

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

    function themeIdx() as Number {
        var t = num("Theme", 0);
        if (t < 0 || t * THEME_COLS >= THEMES.size()) { return 0; }
        return t;
    }

    function accent() as Number {
        var ov = num("Accent", 0);
        if (ov > 0 && ov < ACCENTS.size()) { return ACCENTS[ov] as Number; }
        return THEMES[themeIdx() * THEME_COLS] as Number;
    }

    function primary() as Number {
        return THEMES[themeIdx() * THEME_COLS + 1] as Number;
    }

    function secondary() as Number {
        return THEMES[themeIdx() * THEME_COLS + 2] as Number;
    }

    function background() as Number {
        var i = num("BgColor", 0);
        if (i < 0 || i >= BACKGROUNDS.size()) { return 0x000000; }
        return BACKGROUNDS[i] as Number;
    }

    function dim(c as Number, f as Float) as Number {
        var r = (((c >> 16) & 0xFF) * f).toNumber();
        var g = (((c >> 8) & 0xFF) * f).toNumber();
        var b = ((c & 0xFF) * f).toNumber();
        return (r << 16) | (g << 8) | b;
    }
}
