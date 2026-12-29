import Toybox.Application;
import Toybox.Lang;

// Settings lookup and athletic motorsport telemetry palettes for Tempo.
module Cfg {
    // [bg, card, border, acc, acc2, ink, muted]
    const PALETTES = [
        [0x0E1013, 0x181C22, 0x2B323D, 0xDBFF00, 0x2CE8FF, 0xF7F9FA, 0xACB6C4], // Volt Yellow
        [0x120D0C, 0x1F1714, 0x3A2A24, 0xFF5B1F, 0xFFD038, 0xFAF5F0, 0xC7B2A6], // Track Orange
        [0x0A1016, 0x131D28, 0x24364A, 0x00E0FF, 0x70FF5C, 0xF2FAFF, 0xA3BFD6], // Racing Cyan
        [0x140A0B, 0x221215, 0x3D2025, 0xFF263B, 0xFFC83D, 0xFCF4F4, 0xC9A6AA]  // Scuderia Red
    ];
    const ZONE_COLS = [0x4B5563, 0x38BDF8, 0x34D399, 0xFBBF24, 0xF43F5E];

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
