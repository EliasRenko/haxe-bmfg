import sys.io.File;
import utils.BakedFontData;
import utils.FontBaker;

class AutoFontBakerSmoke {
    private static function check(condition:Bool, message:String):Void {
        if (!condition) throw message;
    }

    private static function validate(data:BakedFontData):Void {
        check(data.atlasWidth > 0 && data.atlasHeight > 0, "Empty atlas");
        check(data.textureData.width == data.atlasWidth && data.textureData.height == data.atlasHeight,
            "Texture dimensions differ from atlas dimensions");
        var rects:Array<{x:Int, y:Int, width:Int, height:Int}> = [];
        for (face in data.faces) {
            for (char in face.chars) {
                var x = Std.parseInt(char._x);
                var y = Std.parseInt(char._y);
                var w = Std.parseInt(char._width);
                var h = Std.parseInt(char._height);
                check(x >= 0 && y >= 0 && x + w <= data.atlasWidth && y + h <= data.atlasHeight,
                    "Glyph outside atlas");
                if (w == 0 || h == 0) continue;
                for (other in rects) {
                    if (x == other.x && y == other.y && w == other.width && h == other.height) continue;
                    check(x + w <= other.x || other.x + other.width <= x ||
                        y + h <= other.y || other.y + other.height <= y, "Glyphs overlap");
                }
                rects.push({x: x, y: y, width: w, height: h});
            }
        }
        var opaque = 0;
        var transparent = 0;
        var bytes = data.textureData.bytes;
        for (i in 0...(data.atlasWidth * data.atlasHeight)) {
            var alpha = bytes[i * 4 + 3];
            check(bytes[i * 4] == alpha && bytes[i * 4 + 1] == alpha && bytes[i * 4 + 2] == alpha,
                "Atlas RGB must be premultiplied");
            if (alpha == 0) transparent++;
            if (alpha == 255) opaque++;
        }
        check(opaque > 0 && transparent > 0, "Missing glyph or background pixels");
    }

    private static function compareGlyphs(actual:BakedFontData, reference:BakedFontData):Void {
        for (i in 0...actual.faces[0].chars.length) {
            var a:Dynamic = actual.faces[0].chars[i];
            var b:Dynamic = reference.faces[0].chars[i];
            check(a._width == b._width && a._height == b._height &&
                a._xoffset == b._xoffset && a._yoffset == b._yoffset && a._xadvance == b._xadvance,
                "Glyph metrics differ from the existing baker");
            var x = Std.parseInt(a._x); var y = Std.parseInt(a._y);
            var rx = Std.parseInt(b._x); var ry = Std.parseInt(b._y);
            var width = Std.parseInt(a._width); var height = Std.parseInt(a._height);
            for (row in 0...height) {
                for (col in 0...width) {
                    var actualIndex = ((y + row) * actual.atlasWidth + x + col) * 4 + 3;
                    var referenceIndex = ((ry + row) * reference.atlasWidth + rx + col) * 4 + 3;
                    check(actual.textureData.bytes[actualIndex] == reference.textureData.bytes[referenceIndex],
                        "Glyph pixels differ from the existing baker");
                }
            }
        }
    }

    private static function main():Void {
        var bytes = File.getBytes("res/fonts/nokiafc22.ttf");
        trace("Baking small font");
        var small = AutoFontBaker.bake([{bytes: bytes, name: "small", size: 12}]);
        trace("Baking large font");
        var large = AutoFontBaker.bake([{bytes: bytes, name: "large", size: 48}]);
        trace("Baking shared atlas");
        var multiple = AutoFontBaker.bake([
            {bytes: bytes, name: "small", size: 12},
            {bytes: bytes, name: "large", size: 48}
        ]);
        validate(small);
        validate(large);
        validate(multiple);
        compareGlyphs(small, FontBaker.bakeMultiple([{bytes: bytes, name: "small", size: 12}], 512, 512));
        var huge = AutoFontBaker.bake([{bytes: bytes, name: "huge", size: 160}]);
        validate(huge);
        check(huge.atlasWidth * huge.atlasHeight > 512 * 512, "Large font remains limited to 512x512");
        check(small.atlasWidth * small.atlasHeight < 512 * 512, "Small font was not compacted");
        check(large.atlasWidth * large.atlasHeight > small.atlasWidth * small.atlasHeight,
            "Atlas did not grow with glyph size");
        check(multiple.faces.length == 2, "Missing font face");
        check(multiple.atlasWidth * multiple.atlasHeight >= large.atlasWidth * large.atlasHeight,
            "Shared atlas does not accommodate both faces");
        trace("Baking missing glyphs");
        var missing = AutoFontBaker.bake([{bytes: bytes, name: "missing", size: 16,
            firstChar: 0x10ff00, numChars: 4}]);
        check(missing.faces[0].chars.length == 4, "Missing glyph range was not preserved");
        var output = Sys.args()[0];
        if (output != null) {
            multiple.exportPackage(output, [
                {name: "small.ttf", size: 12, sourceBase64: ""},
                {name: "large.ttf", size: 48, sourceBase64: ""}
            ]);
            var json:Dynamic = haxe.Json.parse(File.getContent(output + ".json"));
            var tga = loaders.TGALoader.loadFromBytes(File.getBytes(output + ".tga"));
            check(json.bmfg.width == multiple.atlasWidth && json.bmfg.height == multiple.atlasHeight,
                "Package dimensions differ from atlas");
            check(tga.width == multiple.atlasWidth && tga.height == multiple.atlasHeight,
                "Exported TGA dimensions differ from atlas");
            sys.FileSystem.deleteFile(output + ".json");
            sys.FileSystem.deleteFile(output + ".tga");
        }
        trace('Auto atlas smoke test passed: ${small.atlasWidth}x${small.atlasHeight}, '
            + '${large.atlasWidth}x${large.atlasHeight}, ${multiple.atlasWidth}x${multiple.atlasHeight}');
    }
}
