package;

import cpp.Pointer;
import cpp.UInt8;
import data.TextureData;
import haxe.io.Bytes;
import stb.STB_Truetype;
import utils.BakedFontData;
import utils.BinPacker;
import utils.BinPacker.GuillotineFreeRectChoiceHeuristic;
import utils.BinPacker.GuillotineSplitHeuristic;
import utils.FontBaker;

typedef AutoFontEntry = {
    var bytes:Bytes;
    var name:String;
    var size:Float;
    @:optional var firstChar:Null<Int>;
    @:optional var numChars:Null<Int>;
}

private typedef GlyphRect = {
    var entry:Int;
    var index:Int;
    var width:Int;
    var height:Int;
    var x:Int;
    var y:Int;
}

@:cppFileCode('
#include <stb/stb_rect_pack.h>
#include <stb/stb_truetype.h>
#include <vector>

static int bmfgRenderGlyphs(stbtt_pack_context *context, stbtt_fontinfo *info,
    float size, int firstChar, int count, stbtt_packedchar *chars, Array<int> positions) {
    std::vector<stbrp_rect> rects(count);
    for (int i = 0; i < count; ++i) {
        rects[i].x = positions[i * 4];
        rects[i].y = positions[i * 4 + 1];
        rects[i].w = positions[i * 4 + 2];
        rects[i].h = positions[i * 4 + 3];
        rects[i].was_packed = 1;
    }
    stbtt_pack_range range = {};
    range.font_size = size;
    range.first_unicode_codepoint_in_range = firstChar;
    range.num_chars = count;
    range.chardata_for_range = chars;
    range.h_oversample = 1;
    range.v_oversample = 1;
    return stbtt_PackFontRangesRenderIntoRects(context, info, &range, 1, rects.data());
}
')
class AutoFontBaker {
    public static function bake(entries:Array<AutoFontEntry>):BakedFontData {
        if (entries == null || entries.length == 0) throw "FontBaker: no entries provided";

        var glyphs:Array<GlyphRect> = [];
        var infos:Array<Bytes> = [];
        var positions:Array<Array<Int>> = [];
        var totalArea:Float = 0;
        var widest = 1;
        var tallest = 1;
        for (entryIndex in 0...entries.length) {
            var entry = entries[entryIndex];
            var first = entry.firstChar != null ? entry.firstChar : 32;
            var count = entry.numChars != null ? entry.numChars : 96;
            if (entry.bytes == null || entry.bytes.length == 0 || !Math.isFinite(entry.size) || entry.size <= 0 || entry.size > 8192 ||
                first < 0 || count <= 0 || first > 0x10ffff || count > 0x110000 - first) {
                throw 'FontBaker: invalid font, size or character range for "${entry.name}"';
            }
            var fontBytes:Bytes = entry.bytes;
            var fontPtr:cpp.ConstPointer<UInt8> =
                untyped __cpp__("(const unsigned char*){0}->b->GetBase()", fontBytes);
            var offset = STB_Truetype.getFontOffsetForIndex(fontPtr, 0);
            if (offset < 0) throw 'FontBaker: invalid font "${entry.name}"';
            var infoBytes = Bytes.alloc(512);
            var info:Pointer<FontInfo> =
                untyped __cpp__("(stbtt_fontinfo*){0}->b->GetBase()", infoBytes);
            if (STB_Truetype.initFont(info, fontPtr, offset) == 0)
                throw 'FontBaker: failed to initialize "${entry.name}"';
            infos.push(infoBytes);
            var coords:Array<Int> = [];
            coords.resize(count * 4);
            positions.push(coords);
            var scale = STB_Truetype.scaleForPixelHeight(info, entry.size);
            var missingAdded = false;
            for (i in 0...count) {
                var codepoint = first + i;
                var missing = STB_Truetype.findGlyphIndex(info, codepoint) == 0;
                if (missing && missingAdded) {
                    for (j in 0...4) coords[i * 4 + j] = 0;
                    continue;
                }
                if (missing) missingAdded = true;
                var x0 = 0; var y0 = 0; var x1 = 0; var y1 = 0;
                STB_Truetype.getCodepointBitmapBox(info, codepoint, scale, scale,
                    untyped __cpp__("&{0}", x0), untyped __cpp__("&{0}", y0),
                    untyped __cpp__("&{0}", x1), untyped __cpp__("&{0}", y1));
                var width = x1 - x0 + 1;
                var height = y1 - y0 + 1;
                glyphs.push({entry: entryIndex, index: i, width: width, height: height, x: 0, y: 0});
                totalArea += width * 1.0 * height;
                widest = Std.int(Math.max(widest, width));
                tallest = Std.int(Math.max(tallest, height));
            }
        }

        glyphs.sort(function(a, b) {
            var heightOrder = b.height - a.height;
            if (heightOrder != 0) return heightOrder;
            var widthOrder = b.width - a.width;
            if (widthOrder != 0) return widthOrder;
            var entryOrder = a.entry - b.entry;
            return entryOrder != 0 ? entryOrder : a.index - b.index;
        });
        var limit = 8192;
        if (widest > limit || tallest > limit || totalArea > limit * 1.0 * limit)
            throw 'FontBaker: glyphs exceed the ${limit}x${limit} atlas limit';
        var width = widest;
        var target = Std.int(Math.ceil(Math.sqrt(totalArea)));
        while (width < target && width < limit) width = Std.int(Math.min(width * 2, limit));
        var height = tallest;
        while (height < target && height < limit) height = Std.int(Math.min(height * 2, limit));
        while (true) {
            var packer = new BinPacker(width, height);
            var packed = true;
            for (glyph in glyphs) {
                var rect = packer.insert(glyph.width, glyph.height, true, BestAreaFit, ShorterLeftoverAxis);
                if (rect == null) {
                    packed = false;
                    break;
                }
                glyph.x = Std.int(rect.x);
                glyph.y = Std.int(rect.y);
            }
            if (packed) break;
            if (width == limit && height == limit)
                throw 'FontBaker: glyphs do not fit within the ${limit}x${limit} atlas limit';
            if ((width <= height && width < limit) || height == limit)
                width = Std.int(Math.min(width * 2, limit));
            else
                height = Std.int(Math.min(height * 2, limit));
        }

        width = 2;
        height = 2;
        for (glyph in glyphs) {
            width = Std.int(Math.max(width, glyph.x + glyph.width));
            height = Std.int(Math.max(height, glyph.y + glyph.height));
            var coords = positions[glyph.entry];
            var index = glyph.index * 4;
            coords[index] = glyph.x;
            coords[index + 1] = glyph.y;
            coords[index + 2] = glyph.width;
            coords[index + 3] = glyph.height;
        }

        var atlas = Bytes.alloc(width * height);
        var contextBytes = Bytes.alloc(1024);
        var context:Pointer<PackContext> =
            untyped __cpp__("(stbtt_pack_context*){0}->b->GetBase()", contextBytes);
        var pixels:Pointer<UInt8> = untyped __cpp__("(unsigned char*){0}->b->GetBase()", atlas);
        if (STB_Truetype.packBegin(context, pixels, width, height, 0, 1, null) == 0)
            throw "FontBaker: failed to initialize atlas";
        var faces = [];
        try {
            for (i in 0...entries.length) {
                var entry = entries[i];
                var first = entry.firstChar != null ? entry.firstChar : 32;
                var count = entry.numChars != null ? entry.numChars : 96;
                var charBytes = Bytes.alloc(count * 40);
                var infoBytes = infos[i];
                var coords = positions[i];
                var result:Int = untyped __cpp__(
                    "bmfgRenderGlyphs((stbtt_pack_context*){0}->b->GetBase(), (stbtt_fontinfo*){1}->b->GetBase(), {2}, {3}, {4}, (stbtt_packedchar*){5}->b->GetBase(), {6})",
                    contextBytes, infoBytes, entry.size, first, count, charBytes, coords);
                if (result == 0) throw 'FontBaker: failed to render "${entry.name}"';
                faces.push(@:privateAccess FontBaker._buildFace(entry.bytes, entry.name, entry.size, first, count, charBytes));
            }
        } catch (error:Dynamic) {
            STB_Truetype.packEnd(context);
            throw error;
        }
        STB_Truetype.packEnd(context);

        var rgba = new haxe.io.UInt8Array(width * height * 4);
        for (i in 0...atlas.length) {
            var alpha = atlas.get(i) >= 128 ? 255 : 0;
            var index = i * 4;
            rgba[index] = alpha;
            rgba[index + 1] = alpha;
            rgba[index + 2] = alpha;
            rgba[index + 3] = alpha;
        }
        return new BakedFontData(width, height, new TextureData(rgba, 4, width, height, true), faces);
    }
}
