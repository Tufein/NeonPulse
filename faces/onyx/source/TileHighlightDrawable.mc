import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Dedicated Drawable returned to WatchFaceDelegate.getComplicationDrawable() so the
// native fenix 8 Watch Face Editor smoothly highlights the selected Onyx register.
class TileHighlightDrawable extends WatchUi.Drawable {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;

    private var _rad as Number = 16;
    private var _variant as Number = 0;
    private var _val as String = "--";
    private var _lbl as String = "DATA";
    private var _frac as Float = -1.0;
    private var _acc as Number = Cfg.DEFAULT_ACCENT;
    private var _secAcc as Number = 0xC7D4E6;
    private var _dataCol as Number = Cfg.DEFAULT_DATA;
    private var _pureBlack as Boolean = false;
    private var _valFont as FontType = Graphics.FONT_SMALL;
    private var _lblFont as FontType = Graphics.FONT_XTINY;
    // RC-6: colors and bounding box precomputed once in configure().
    private var _fillCol as Number = 0;
    private var _specCol as Number = 0;
    private var _lblColCached as Number = 0;
    private var _lblColCapsule as Number = 0;
    private var _barDimCol as Number = 0;
    private var _bbox as Graphics.BoundingBox? = null;

    function initialize() {
        Drawable.initialize({
            :identifier => "OnyxTileHighlight",
            :locX => 0,
            :locY => 0,
            :width => 92,
            :height => 62,
            :visible => true
        });
    }

    function configure(rect as Array<Number>, val as String, lbl as String, frac as Float,
                       acc as Number, secAcc as Number, dataCol as Number, pureBlack as Boolean,
                       valFont as FontType, lblFont as FontType) as Void {
        locX = rect[0];
        locY = rect[1];
        width = rect[2];
        height = rect[3];
        _rad = rect[4];
        _variant = rect[5];
        _val = val;
        _lbl = lbl;
        _frac = frac;
        _acc = acc;
        _secAcc = secAcc;
        _dataCol = dataCol;
        _pureBlack = pureBlack;
        _valFont = valFont;
        _lblFont = lblFont;
        _fillCol = _pureBlack ? 0x000000 : Cfg.lerp(Cfg.CERAMIC_ALT, _acc, 0.08);
        _specCol = Cfg.lerp(_acc, 0xFFFFFF, 0.48);
        _lblColCached = Cfg.lerp(Cfg.MUTED_LABEL, _secAcc, 0.22);
        _lblColCapsule = Cfg.lerp(Cfg.MUTED_LABEL, _secAcc, 0.25);
        _barDimCol = Cfg.dim(_acc, 0.26);
        var box = new Graphics.BoundingBox();
        box.addRectangle(locX.toNumber(), locY.toNumber(), width.toNumber(), height.toNumber());
        _bbox = box;
    }

    function getBoundingBox() as Graphics.BoundingBox {
        if (_bbox != null) {
            return _bbox as Graphics.BoundingBox;
        }
        var box = new Graphics.BoundingBox();
        box.addRectangle(locX.toNumber(), locY.toNumber(), width.toNumber(), height.toNumber());
        _bbox = box;
        return box;
    }

    function draw(dc as Dc) as Void {
        var x = locX.toNumber();
        var y = locY.toNumber();
        var w = width.toNumber();
        var h = height.toNumber();
        if (w <= 0 || h <= 0) { return; }

        var rad = (_rad > 1) ? (_rad - 1) : _rad;
        var fillCol = _fillCol;
        dc.setColor(fillCol, CLEAR);
        dc.fillRoundedRectangle(x + 1, y + 1, w - 2, h - 2, rad);
        dc.setPenWidth(2);
        dc.setColor(_acc, CLEAR);
        dc.drawRoundedRectangle(x + 1, y + 1, w - 2, h - 2, rad);

        var specPad = (rad > 6) ? rad : 6;
        if (w > specPad * 2 + 8) {
            dc.setPenWidth(1);
            dc.setColor(_specCol, CLEAR);
            dc.drawLine(x + specPad, y + 3, x + w - specPad, y + 3);
        }

        var mcx = x + w / 2;
        if (_variant == 1) {
            var midY = (_frac >= 0.0) ? (y + (h * 43) / 100) : (y + h / 2);
            dc.setColor(_lblColCapsule, CLEAR);
            dc.drawText(x + (w * 32) / 100, midY, _lblFont, _lbl, JUST);
            dc.setColor(_dataCol, CLEAR);
            dc.drawText(x + (w * 70) / 100, midY, _valFont, _val, JUST);
        } else {
            var valY = y + (h * 38) / 100;
            var lblY = y + (h * 72) / 100;
            dc.setColor(_dataCol, CLEAR);
            dc.drawText(mcx, valY, _valFont, _val, JUST);
            dc.setColor(_lblColCached, CLEAR);
            dc.drawText(mcx, lblY, _lblFont, _lbl, JUST);
        }

        if (_frac >= 0.0) {
            var pad = (w * 17) / 100;
            var barW = w - pad * 2;
            var barY = y + h - 6;
            if (barW > 8) {
                dc.setColor(_barDimCol, CLEAR);
                dc.fillRoundedRectangle(x + pad, barY, barW, 2, 1);
                var fillW = (barW * Cfg.clamp01(_frac)).toNumber();
                if (fillW > 2) {
                    dc.setColor(_secAcc, CLEAR);
                    dc.fillRoundedRectangle(x + pad, barY, fillW, 2, 1);
                    var headW = (fillW > 6) ? (fillW * 58) / 100 : fillW;
                    dc.setColor(_acc, CLEAR);
                    dc.fillRoundedRectangle(x + pad + (fillW - headW), barY, headW, 2, 1);
                }
            }
        }
    }
}
