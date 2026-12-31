import Toybox.Application;
import Toybox.Lang;

// Settings lookup and Solari split-flap airport departure board palettes for Duo.
module Cfg {
    // [bg, tileBot, tileTop, hinge, acc, dayCol, nightCol, ink, muted, aodAcc]
    const PALETTES = [
        [0x121417, 0x1E2229, 0x282E37, 0x0B0D10, 0xFFB020, 0xF0BE4C, 0x2B3D6B, 0xF5F2EA, 0xB0B9C7, 0xFFB020], // Terminal Amber
        [0x0C1218, 0x15202B, 0x1E2D3C, 0x070B0F, 0x26D9FF, 0x4AD4FF, 0x22335C, 0xF0F7FC, 0xA6C0DA, 0x26D9FF], // Eurostar Cyan
        [0x14120F, 0x231F1A, 0x2F2A22, 0x0C0A08, 0xE6B84C, 0xE6B84C, 0x2F3B54, 0xF7F3EB, 0xC2B8A6, 0xE6B84C], // Aviation Gold
        [0xE6E8EC, 0xFFFFFF, 0xF3F5F8, 0xCBD0DA, 0xD94826, 0xA96E0E, 0x2E4478, 0x16191F, 0x434B57, 0xF07856]  // Boarding Paper (Light!)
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
