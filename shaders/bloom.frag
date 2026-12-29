#version 130
in vec2 uv;
uniform sampler2D uPicture;
uniform vec3 uStep;     // blur direction, strength
uniform vec3 uTint;
uniform float uMode;    // 0 keep bright, 1 blur, 2 add
void main() {
  if (uMode < 0.5) {
    vec3 c = texture2D(uPicture, uv).rgb; float top = max(c.r, max(c.g, c.b));
    float low = min(c.r, min(c.g, c.b));
    gl_FragColor = vec4(c * smoothstep(uStep.z, uStep.z + 0.2, top) * (0.35 + 0.65 * smoothstep(0.0, 0.5, top - low)), 1.0);   // colourful light shines most
  } else if (uMode < 1.5) {
    vec3 c = texture2D(uPicture, uv).rgb * 0.227;
    c += (texture2D(uPicture, uv + uStep.xy * 1.385).rgb + texture2D(uPicture, uv - uStep.xy * 1.385).rgb) * 0.316;
    c += (texture2D(uPicture, uv + uStep.xy * 3.231).rgb + texture2D(uPicture, uv - uStep.xy * 3.231).rgb) * 0.0703;
    gl_FragColor = vec4(c, 1.0);
  } else gl_FragColor = vec4(texture2D(uPicture, uv).rgb * uTint * uStep.z * 2.0, 1.0);
}
