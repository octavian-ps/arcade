#version 130
// Multiplies a picture with its alpha once, so that soft edges get no dark rim. See flat_texture in core/flat.arc.
in vec2 uv;
uniform sampler2D uPicture;
void main() { vec4 c = texelFetch(uPicture, ivec2(gl_FragCoord.xy), 0); gl_FragColor = vec4(c.rgb * c.a, c.a); }
