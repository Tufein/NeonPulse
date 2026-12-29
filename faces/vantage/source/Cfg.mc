import Toybox.Application;
import Toybox.Lang;

// Settings lookup and military field / aviation cockpit HUD palettes for Vantage.
module Cfg {
    // [bg, topo, bay, border, acc, acc2, ink, muted]
    const PALETTES = [
        [0x111710, 0x243320, 0x172115, 0x4A6A42, 0x8CE864, 0xE8A838, 0xEBF5E6, 0xA0BD9A], // Olive Field
        [0x1C1711, 0x352B1F, 0x261F16, 0x6A563E, 0xF0A840, 0x76D4B6, 0xF6F0E6, 0xC2B19B], // Coyote Sand
        [0x141008, 0x2D2312, 0x1D160B, 0x664C20, 0xFFB000, 0xFFE07D, 0xFFF4D9, 0xCCA96E], // Cockpit Amber
        [0x120909, 0x2B1616, 0x1B0E0E, 0x6B2D2D, 0xFF3A3A, 0xFF8C66, 0xFCECEC, 0xC48E8E]  // Night Ops Red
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
