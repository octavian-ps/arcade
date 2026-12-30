// From light to a colour of the screen. 0 film (much like ACES), 1 soft, 2 plain, 3 natural (much like AgX: strong light turns white, not garish).
vec3 curve(vec3 c, float kind) {
  if (kind > 2.5) {
    c = mat3(0.842479, 0.042328, 0.042376, 0.078434, 0.878469, 0.078434, 0.079224, 0.079166, 0.879143) * c;
    vec3 x = clamp((log2(max(c, 1e-10)) + 12.47393) / 16.5, 0.0, 1.0), x2 = x * x, x4 = x2 * x2;
    c = 15.5 * x4 * x2 - 40.14 * x4 * x + 31.96 * x4 - 6.868 * x2 * x + 0.4298 * x2 + 0.1191 * x - 0.00232;
    c = pow(max(c, 0.0), vec3(1.25)); c = max(mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, 1.25), 0.0);
    return clamp(mat3(1.196879, -0.052897, -0.052972, -0.098021, 1.151903, -0.098043, -0.099030, -0.098961, 1.151074) * c, 0.0, 1.0);
  }
  if (kind > 1.5) return pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2));
  if (kind > 0.5) return pow(c / (1.0 + c), vec3(1.0 / 2.2));
  c = c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14); return pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2));
}
