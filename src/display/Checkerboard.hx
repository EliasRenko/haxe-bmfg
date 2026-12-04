package display;

import Camera;
import DisplayObject;
import Renderer;
import data.Indices;
import data.Shader;
import data.Vertices;
import shaders.CheckerboardShader;

class Checkerboard extends DisplayObject {
    private var camera:Camera;

    public function new(renderer:Renderer, camera:Camera) {
        this.camera = camera;
        var vertices:Vertices = [
            -1.0,  1.0,
            -1.0, -1.0,
             1.0, -1.0,
             1.0,  1.0
        ];
        var indices:Indices = [0, 1, 2, 0, 2, 3];
        super(renderer, vertices, indices);
        updateBuffers(renderer);
    }

    private function assignShader():Shader {
        return new CheckerboardShader();
    }

    public function render(renderer:Renderer):Void {
        if (!visible || camera.viewWidth <= 0 || camera.viewHeight <= 0) return;

        var viewport = camera.effectiveViewport();
        var topLeft = camera.screenToWorld2D(viewport.x, viewport.y, camera.viewWidth, camera.viewHeight);
        var bottomRight = camera.screenToWorld2D(
            viewport.x + viewport.width, viewport.y + viewport.height, camera.viewWidth, camera.viewHeight);
        shader.setUniform("uWorldOrigin", [topLeft.x, topLeft.y]);
        shader.setUniform("uWorldSize", [bottomRight.x - topLeft.x, bottomRight.y - topLeft.y]);

        var programInfo = renderer.getProgramInfo(shader.programInfoIndex);
        var depthTestEnabled = @:privateAccess renderer.__currentDepthTest;
        renderer.setDepthTest(false);
        try {
            renderer.useProgram(programInfo);
            renderer.bindBuffers(__bufferId, programInfo.vertexStride);
            renderer.renderUniforms(programInfo, shader);
            renderer.drawElements(mode, indices.length);
        } catch (error:Dynamic) {
            renderer.setDepthTest(depthTestEnabled);
            throw error;
        }
        renderer.setDepthTest(depthTestEnabled);
    }
}
