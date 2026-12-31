import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Dedicated Drawable returned to WatchFaceDelegate.getComplicationDrawable() so the
// native fenix 8 Watch Face Editor highlights the selected chamfered expedition bay smoothly.
class TileHighlightDrawable extends WatchUi.Drawable {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;

    private var _chamfer as Number = 9;
    private var _variant as Number = 0;
    private var _val as String = "--";
    private var _lbl as String = "DATA";
    private var _frac as Float = -1.0;
    private var _acc as Number = Cfg.DEFAULT_ACCENT;
    private var _secAcc as Number = 0xF0C24B;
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
    private var _poly as Array<Array<Numeric>>;

    function initialize() {
        Drawable.initialize({
            :identifier => "TerranovaBayHighlight",
            :locX => 0,
            :locY => 0,
            :width => 134,
            :height => 62,
            :visible => true
        });
        _poly = [
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0],
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]
        ];
    }

    function configure(rect as Array<Number>, val as String, lbl as String, frac as Float,
                       acc as Number, secAcc as Number, dataCol as Number, pureBlack as Boolean,
                       valFont as FontType, lblFont as FontType) as Void {
        locX = rect[0];
        locY = rect[1];
        width = rect[2];
        height = rect[3];
        _chamfer = rect[4];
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
        _fillCol = _pureBlack ? 0x000000 : Cfg.lerp(Cfg.BAY_BG_ALT, _acc, 0.12);
        _specCol = Cfg.lerp(_secAcc, 0xFFFFFF, 0.45);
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

    private function fillChamfer(dc as Dc, x as Number, y as Number, w as Number, h as Number, ch as Number) as Void {
        var c = ch;
        if (c > w / 3) { c = w / 3; }
        if (c > h / 3) { c = h / 3; }
        var p0 = _poly[0]; p0[0] = (x + c).toFloat(); p0[1] = y.toFloat();
        var p1 = _poly[1]; p1[0] = (x + w - c).toFloat(); p1[1] = y.toFloat();
        var p2 = _poly[2]; p2[0] = (x + w).toFloat(); p2[1] = (y + c).toFloat();
        var p3 = _poly[3]; p3[0] = (x + w).toFloat(); p3[1] = (y + h - c).toFloat();
        var p4 = _poly[4]; p4[0] = (x + w - c).toFloat(); p4[1] = (y + h).toFloat();
        var p5 = _poly[5]; p5[0] = (x + c).toFloat(); p5[1] = (y + h).toFloat();
        var p6 = _poly[6]; p6[0] = x.toFloat(); p6[1] = (y + h - c).toFloat();
        var p7 = _poly[7]; p7[0] = x.toFloat(); p7[1] = (y + c).toFloat();
        dc.fillPolygon(_poly as Array<Point2D>);
    }

    private function strokeChamfer(dc as Dc, x as Number, y as Number, w as Number, h as Number, ch as Number) as Void {
        var c = ch;
        if (c > w / 3) { c = w / 3; }
        if (c > h / 3) { c = h / 3; }
        dc.drawLine(x + c, y, x + w - c, y);
        dc.drawLine(x + w - c, y, x + w, y + c);
        dc.drawLine(x + w, y + c, x + w, y + h - c);
        dc.drawLine(x + w, y + h - c, x + w - c, y + h);
        dc.drawLine(x + w - c, y + h, x + c, y + h);
        dc.drawLine(x + c, y + h, x, y + h - c);
        dc.drawLine(x, y + h - c, x, y + c);
        dc.drawLine(x, y + c, x + c, y);
    }

    function draw(dc as Dc) as Void {
        var x = locX.toNumber();
        var y = locY.toNumber();
        var w = width.toNumber();
        var h = height.toNumber();
        if (w <= 0 || h <= 0) { return; }

        var ch = (_chamfer > 1) ? (_chamfer - 1) : _chamfer;
        var fillCol = _fillCol;
        dc.setColor(fillCol, CLEAR);
        fillChamfer(dc, x + 1, y + 1, w - 2, h - 2, ch);

        dc.setPenWidth(2);
        dc.setColor(_acc, CLEAR);
        strokeChamfer(dc, x + 1, y + 1, w - 2, h - 2, ch);

        // Top titanium edge highlight
        if (w > ch * 2 + 8) {
            dc.setPenWidth(1);
            dc.setColor(_specCol, CLEAR);
            dc.drawLine(x + ch + 2, y + 3, x + w - ch - 2, y + 3);
        }

        var mcx = x + w / 2;
        if (_variant == 1) {
            var midY = (_frac >= 0.0) ? (y + (h * 43) / 100) : (y + h / 2);
            dc.setColor(_lblColCapsule, CLEAR);
            dc.drawText(x + (w * 30) / 100, midY, _lblFont, _lbl, JUST);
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
            var pad = (w * 16) / 100;
            var barW = w - pad * 2;
            var barY = y + h - 6;
            if (barW > 8) {
                dc.setColor(_barDimCol, CLEAR);
                dc.fillRectangle(x + pad, barY, barW, 3);
                var fillW = (barW * Cfg.clamp01(_frac)).toNumber();
                if (fillW > 2) {
                    dc.setColor(_secAcc, CLEAR);
                    dc.fillRectangle(x + pad, barY, fillW, 3);
                    var headW = (fillW > 6) ? (fillW * 55) / 100 : fillW;
                    dc.setColor(_acc, CLEAR);
                    dc.fillRectangle(x + pad + (fillW - headW), barY, headW, 3);
                }
            }
        }
    }
}
