// Blends each line of interlaced video with the next, which hides the combing two fields a field apart show on
// movement. The layer runs at the video's own size, so lineStep is one of its lines.
// Compiled to deinterlace.frag.qsb, which the module ships, with:
//   qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o deinterlace.frag.qsb deinterlace.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float lineStep;
};

layout(binding = 1) uniform sampler2D source;

void main()
{
    vec4 line = texture(source, qt_TexCoord0);
    vec4 next = texture(source, qt_TexCoord0 + vec2(0.0, lineStep));
    fragColor = mix(line, next, 0.5) * qt_Opacity;
}
