import Toybox.Application;
import Toybox.Lang;

// Settings lookup and authentic 1980s retro LCD / Ember VFD quartz palettes for Ember.
module Cfg {
    // [bezel, lcdBg, frame, segOn, segGhost, ink, muted, aodAcc]
    const PALETTES = [
        [0x0E0A08, 0x1A110B, 0x6A4329, 0xFF8C24, 0x3D2617, 0xFFC88A, 0xC98D60, 0xFF8C24], // Ember VFD (Glowing amber retro!)
        [0x242823, 0xB6C4A6, 0x626F55, 0x192116, 0x99A989, 0x192116, 0x2B3624, 0x9AB886], // Classic Sage LCD (Authentic Casio!)
        [0x1C150C, 0xDCA03B, 0x734E16, 0x1F160A, 0xC58D30, 0x1F160A, 0x3D290B, 0xF0A838], // Amber Illuminator
        [0x091618, 0x113B42, 0x348994, 0x48FFE2, 0x225E68, 0x8CFFF0, 0x7AD0D2, 0x48FFE2]  // Indiglo Teal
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
