import GL;

@:cppFileCode("#include <GLAD/glad.h>")
class CheckerboardSmoke {
    private static function pixel(x:Int, y:Int, height:Int):Int {
        return untyped __cpp__(
            "([&]() { unsigned char p[4]; glReadPixels({0}, {1}, 1, 1, GL_RGBA, GL_UNSIGNED_BYTE, p); return (int(p[0]) << 16) | (int(p[1]) << 8) | int(p[2]); })()",
            x, height - 1 - y);
    }

    private static function expectColor(actual:Int, expected:Int, label:String):Void {
        for (shift in [0, 8, 16]) {
            if (Math.abs(((actual >> shift) & 255) - ((expected >> shift) & 255)) > 2) {
                throw '$label: expected $expected, got $actual';
            }
        }
    }

    private static function main():Void {
        if (!SDL.init(SDL.INIT_VIDEO)) {
            throw "SDL video initialization failed: " + SDL.getError();
        }
        var app = new DiagnosticApp();
        app.init();
        var state = new FontBakerState(app);
        app.addState(state);
        var height = app.window.pixelSize.y;

        app.render();
        expectColor(pixel(8, 8, height), 0x333333, "default first cell");
        expectColor(pixel(24, 8, height), 0x474747, "default adjacent cell");

        state.camera.x = -16;
        app.render();
        expectColor(pixel(8, 8, height), 0x474747, "negative camera position");

        state.camera.x = 0;
        state.checkerboard.shader.setUniform("uColorA", [1.0, 0.0, 0.0]);
        state.checkerboard.shader.setUniform("uColorB", [0.0, 0.0, 1.0]);
        state.checkerboard.shader.setUniform("uCellSize", 32.0);
        app.render();
        expectColor(pixel(8, 8, height), 0xff0000, "custom first color");
        expectColor(pixel(40, 8, height), 0x0000ff, "custom second color and cell size");

        state.camera.zoom = 2;
        app.render();
        var x = 8;
        var y = 8;
        var world = state.camera.screenToWorld2D(x + 0.5, y + 0.5, state.camera.viewWidth, state.camera.viewHeight);
        var odd = (Math.floor(world.x / 32) + Math.floor(world.y / 32)) % 2 != 0;
        expectColor(pixel(x, y, height), odd ? 0x0000ff : 0xff0000, "zoomed camera");

        app.removeState(state);
        app.release();
        Sys.println("Checkerboard smoke test passed");
    }

    @:cppFileCode("#include <SDL3/SDL.h>")
    private class DiagnosticApp extends App {
        override public function logError(category:Int, message:String):Void {
            var error:String = untyped __cpp__("::String(SDL_GetError())");
            Sys.println('SDL error: $message ($error)');
            super.logError(category, message);
        }
    }
}
