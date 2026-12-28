import Toybox.Application;
import Toybox.Lang;

// Settings lookup and luxury horological enamel/sunburst/panda palettes for Chrono.
module Cfg {
    // [dial, subDial, subRim, ink, muted, subInk, subMuted, baton, handL, handD, chronoTip, aodAcc]
    const PALETTES = [
        [0xF1E8D5, 0xE2D5BC, 0xB8A482, 0x1A1714, 0x6E6252, 0x1A1714, 0x6E6252, 0xB58834, 0x24467A, 0x102546, 0xC82E26, 0xE5C17B], // Champagne Enamel (Light!)
        [0x0D261A, 0x081B12, 0x3D6852, 0xF3EBDC, 0x90AF9E, 0xF3EBDC, 0x90AF9E, 0xDFB968, 0xF5EFE0, 0xC8BA9D, 0xE54B3C, 0xDFB968], // Racing Green
        [0x0B182C, 0x07101F, 0x344E73, 0xF5ECE6, 0x8DA2BE, 0xF5ECE6, 0x8DA2BE, 0xE4A88B, 0xF5DFD3, 0xC2917A, 0xE4A88B, 0xE4A88B], // Midnight Rose
        [0xE8ECEF, 0x171B21, 0x8C95A2, 0x15181C, 0x5B6472, 0xF2F5F8, 0x94A0B0, 0x2B323C, 0x353C45, 0x13171C, 0xD92B2B, 0xDCE3EC]  // Silver Panda (Light + Black Subdials!)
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
