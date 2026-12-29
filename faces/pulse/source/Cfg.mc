import Toybox.Application;
import Toybox.Lang;

// Settings lookup and clinical biometric oscilloscope palettes for Pulse.
module Cfg {
    // [bg, grid, panel, border, acc, acc2, warn, ink, muted]
    const PALETTES = [
        [0x080D0B, 0x172922, 0x0E1713, 0x284739, 0x00E676, 0x38D9FF, 0xFF4B5C, 0xEEF7F2, 0x9FC0AE], // Biometric Green
        [0x10090B, 0x29161D, 0x180F13, 0x452631, 0xFF4262, 0xFFB547, 0xFF4262, 0xFAF2F4, 0xC4A0AC], // Cardiac Coral
        [0x070C12, 0x162738, 0x0D1620, 0x274460, 0x00D8FF, 0x59F0A8, 0xFF5263, 0xEEF6FC, 0x9DB8D2], // Clinical Cyan
        [0x110D07, 0x2A2012, 0x1A140B, 0x47361D, 0xFFB020, 0x68E398, 0xFF4D4D, 0xFAF5EC, 0xC4B093]  // Amber Lab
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
