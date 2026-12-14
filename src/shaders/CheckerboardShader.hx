package shaders;

import data.Shader;

@:shaderSourceVert("
    #version 330 core

    layout (location = 0) in vec2 aPos;
    out vec2 vScreenPosition;

    void main() {
        gl_Position = vec4(aPos, 0.0, 1.0);
        vScreenPosition = vec2((aPos.x + 1.0) * 0.5, (1.0 - aPos.y) * 0.5);
    }
")

@:shaderSourceFrag("
    #version 330 core

    in vec2 vScreenPosition;
    out vec4 FragColor;

    uniform vec2 uWorldOrigin;
    uniform vec2 uWorldSize;
    uniform float uCellSize;
    uniform vec3 uColorA;
    uniform vec3 uColorB;

    void main() {
        vec2 cell = floor((uWorldOrigin + vScreenPosition * uWorldSize) / uCellSize);
        float checker = mod(cell.x + cell.y, 2.0);
        FragColor = vec4(mix(uColorA, uColorB, checker), 1.0);
    }
")

@:shaderSourceVertWeb("
    #version 300 es
    precision mediump float;
    layout (location = 0) in vec2 aPos;
    out vec2 vScreenPosition;
    void main() {
        gl_Position = vec4(aPos, 0.0, 1.0);
        vScreenPosition = vec2((aPos.x + 1.0) * 0.5, (1.0 - aPos.y) * 0.5);
    }
")
@:shaderSourceFragWeb("
    #version 300 es
    precision mediump float;
    in vec2 vScreenPosition;
    out vec4 FragColor;
    uniform vec2 uWorldOrigin;
    uniform vec2 uWorldSize;
    uniform float uCellSize;
    uniform vec3 uColorA;
    uniform vec3 uColorB;
    void main() {
        vec2 cell = floor((uWorldOrigin + vScreenPosition * uWorldSize) / uCellSize);
        float checker = mod(cell.x + cell.y, 2.0);
        FragColor = vec4(mix(uColorA, uColorB, checker), 1.0);
    }
")

@:uniform("uWorldOrigin", Vec2)
@:uniform("uWorldSize", Vec2)
@:uniform("uCellSize", Float)
@:uniform("uColorA", Vec3)
@:uniform("uColorB", Vec3)

class CheckerboardShader extends Shader {
    public function new() {
        super();
        setUniform("uCellSize", 16.0);
        setUniform("uColorA", [0.20, 0.20, 0.20]);
        setUniform("uColorB", [0.28, 0.28, 0.28]);
    }
}
