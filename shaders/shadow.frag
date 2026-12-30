#version 130
uniform sampler2D uCutPic; uniform float uCut; in vec2 vCut;     // leaves and hair: what is see-through in their picture throws no shadow
void main() { if (uCut > 0.0) if (texture2D(uCutPic, vCut).a < uCut) discard; }
