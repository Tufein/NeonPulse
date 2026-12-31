import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Dedicated Drawable returned to WatchFaceDelegate.getComplicationDrawable() so the
// native fenix 8 Watch Face Editor can animate/highlight the selected Prisma crystal card.
class TileHighlightDrawable extends WatchUi.Drawable {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;

    private var _rad as Number = 14;
    private var _variant as Number = 0;
    private var _val as String = "--";
    private var _lbl as String = "DATA";
    private var _frac as Float = -1.0;
    private var _acc as Number = Cfg.DEFAULT_ACCENT;
    private var _secAcc as Number = Cfg.DEFAULT_SECONDARY;
    private var _tertAcc as Number = Cfg.DEFAULT_TERTIARY;
    private var _dataCol as Number = Cfg.DEFAULT_DATA;
    private var _pureBlack as Boolean = false;
    private var _chamfered as Boolean = false;
    private var _valFont as FontType = Graphics.FONT_SMALL;
    private var _lblFont as FontType = Graphics.FONT_XTINY;
    // RC-6: colors and bounding box precomputed once in configure().
    private var _fillCol as Number = 0;
    private var _specCol as Number = 0;
    private var _specColB as Number = 0;
    private var _lblColCached as Number = 0;
    private var _barDimCol as Number = 0;
    private var _bbox as Graphics.BoundingBox? = null;
    private var _octPts as Array<Array<Numeric>>;

    function initialize() {
        Drawable.initialize({
            :identifier => "PrismaTileHighlight",
            :locX => 0,
            :locY => 0,
            :width => 114,
            :height => 62,
            :visible => true
        });
        _octPts = [
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0],
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]
        ];
    }

    function configure(rect as Array<Number>, val as String, lbl as String, frac as Float,
                       acc as Number, secAcc as Number, tertAcc as Number, dataCol as Number,
                       pureBlack as Boolean, chamfered as Boolean,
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
        _tertAcc = tertAcc;
        _dataCol = dataCol;
        _pureBlack = pureBlack;
        _chamfered = chamfered;
        _valFont = valFont;
        _lblFont = lblFont;
        _fillCol = _pureBlack ? 0x000000 : Cfg.lerp(Cfg.GLASS_TOP, _acc, 0.14);
        _specCol = Cfg.lerp(_acc, 0xFFFFFF, 0.45);
        _specColB = Cfg.lerp(_tertAcc, 0xFFFFFF, 0.35);
        _lblColCached = Cfg.lerp(Cfg.MUTED_LABEL, _secAcc, 0.28);
        _barDimCol = Cfg.dim(_acc, 0.25);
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

    private function setOctagon(x as Number, y as Number, w as Number, h as Number, c as Number) as Void {
        var x0 = x.toFloat();
        var y0 = y.toFloat();
        var x1 = (x + w).toFloat();
        var y1 = (y + h).toFloat();
        var cf = c.toFloat();
        var p0 = _octPts[0]; p0[0] = x0 + cf; p0[1] = y0;
        var p1 = _octPts[1]; p1[0] = x1 - cf; p1[1] = y0;
        var p2 = _octPts[2]; p2[0] = x1;      p2[1] = y0 + cf;
        var p3 = _octPts[3]; p3[0] = x1;      p3[1] = y1 - cf;
        var p4 = _octPts[4]; p4[0] = x1 - cf; p4[1] = y1;
        var p5 = _octPts[5]; p5[0] = x0 + cf; p5[1] = y1;
        var p6 = _octPts[6]; p6[0] = x0;      p6[1] = y1 - cf;
        var p7 = _octPts[7]; p7[0] = x0;      p7[1] = y0 + cf;
    }

    function draw(dc as Dc) as Void {
        var x = locX.toNumber();
        var y = locY.toNumber();
        var w = width.toNumber();
        var h = height.toNumber();
        if (w <= 0 || h <= 0) { return; }

        var fillCol = _fillCol;

        if (_chamfered) {
            var ch = 8;
            if (h < 42) { ch = 6; }
            setOctagon(x + 1, y + 1, w - 2, h - 2, ch);
            dc.setColor(fillCol, CLEAR);
            dc.fillPolygon(_octPts as Array<Point2D>);
            dc.setPenWidth(2);
            dc.setColor(_acc, CLEAR);
            for (var i = 0; i < 8; i++) {
                var a = _octPts[i];
                var b = _octPts[(i + 1) % 8];
                dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                            (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
            }
        } else {
            var rad = (_rad > 1) ? (_rad - 1) : _rad;
            dc.setColor(fillCol, CLEAR);
            dc.fillRoundedRectangle(x + 1, y + 1, w - 2, h - 2, rad);
            dc.setPenWidth(2);
            dc.setColor(_acc, CLEAR);
            dc.drawRoundedRectangle(x + 1, y + 1, w - 2, h - 2, rad);
        }

        // Dual-spectrum prismatic top bevel inside highlight card
        var specPad = _chamfered ? 10 : ((_rad > 6) ? _rad : 6);
        if (w > specPad * 2 + 8) {
            var midX = x + w / 2;
            dc.setPenWidth(1);
            dc.setColor(_specCol, CLEAR);
            dc.drawLine(x + specPad, y + 3, midX, y + 3);
            dc.setColor(_specColB, CLEAR);
            dc.drawLine(midX, y + 3, x + w - specPad, y + 3);
        }

        var mcx = x + w / 2;
        if (_variant == 1 || _variant == 5) {
            var midY = (_frac >= 0.0) ? (y + (h * 44) / 100) : (y + h / 2);
            dc.setColor(_lblColCached, CLEAR);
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
                dc.fillRoundedRectangle(x + pad, barY, barW, 3, 1);
                var fillW = (barW * Cfg.clamp01(_frac)).toNumber();
                if (fillW > 2) {
                    dc.setColor(_tertAcc, CLEAR);
                    dc.fillRoundedRectangle(x + pad, barY, fillW, 3, 1);
                    var midW = (fillW > 8) ? (fillW * 68) / 100 : fillW;
                    dc.setColor(_secAcc, CLEAR);
                    dc.fillRoundedRectangle(x + pad + (fillW - midW), barY, midW, 3, 1);
                    var headW = (fillW > 6) ? (fillW * 38) / 100 : fillW;
                    dc.setColor(_acc, CLEAR);
                    dc.fillRoundedRectangle(x + pad + (fillW - headW), barY, headW, 3, 1);
                }
            }
        }
    }
}
