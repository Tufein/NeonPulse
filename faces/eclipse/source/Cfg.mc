import Toybox.Application;
import Toybox.Lang;

// Settings lookup and Swiss high-contrast duotone palettes for Eclipse.
module Cfg {
    // [topBg, botBg, inkTop, inkBot, acc, mutedTop, mutedBot]
    const PALETTES = [
        [0xF3F2EE, 0x0B0B0D, 0x0B0B0D, 0xF3F2EE, 0xE03A2E, 0x696862, 0x8A8A90], // Swiss Mono (B/W + Swiss Red)
        [0xE63B2E, 0x0E0E10, 0x0E0E10, 0xF5F3EE, 0xF5F3EE, 0x57140E, 0x999690], // Vermilion Ink
        [0x1A48DB, 0x090C16, 0xF4F6FA, 0xF4F6FA, 0xFFD23F, 0xA4BDF6, 0x7A88A8], // Cobalt Print
        [0xDCF538, 0x0B0D0A, 0x0B0D0A, 0xF2F5EC, 0xDCF538, 0x4E5C10, 0x88927E]  // Acid Noir
    ];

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

    function palette() as Array<Number> {
        var i = num("Theme", 0);
        if (i < 0 || i >= PALETTES.size()) { i = 0; }
        return PALETTES[i] as Array<Number>;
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
