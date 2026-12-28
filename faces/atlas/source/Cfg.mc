import Toybox.Application;
import Toybox.Lang;

// Settings lookup and modular grid themes for Atlas.
module Cfg {
    // Theme rows: [accent, gridLine, primary, label]
    const THEME_COLS = 4;
    const THEMES = [
        0x2CE59B, 0x2A3A36, 0xF5F8FA, 0x7E9690, // Tactical
        0xFFB000, 0x3D321C, 0xFFF6E6, 0x9C8968, // Amber
        0x6CC4FF, 0x253545, 0xF0F6FC, 0x7B91A8  // Slate
    ];
    const BACKGROUNDS = [0x000000, 0x0B0F14, 0x0E0D0A];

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
        var i = num("Theme", 0);
        if (i < 0 || i * THEME_COLS >= THEMES.size()) { return 0; }
        return i;
    }

    function accent() as Number { return THEMES[themeIdx() * THEME_COLS] as Number; }
    function gridLine() as Number { return THEMES[themeIdx() * THEME_COLS + 1] as Number; }
    function primary() as Number { return THEMES[themeIdx() * THEME_COLS + 2] as Number; }
    function label() as Number { return THEMES[themeIdx() * THEME_COLS + 3] as Number; }

    function background() as Number {
        var i = num("BgColor", 0);
        if (i < 0 || i >= BACKGROUNDS.size()) { return 0x000000; }
        return BACKGROUNDS[i] as Number;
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
