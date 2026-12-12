#version 460 core
#include <flutter/runtime_effect.glsl>

// Index 0, 1: Bound backdrop texture size in physical pixels (set by Impeller)
uniform vec2 uSize;
// Index 2: Refraction displacement scale in logical pixels (s = 2 * m)
uniform float uScale;
// Index 3: Chromatic dispersion split factor k (0.0 resting, ~0.24 on hold/drag)
uniform float uDisp;
// Index 4: Device pixel ratio
uniform float uDpr;
// Sampler 0: Live backdrop texture behind the glass (set by Impeller)
uniform sampler2D uTexture;

out vec4 fragColor;

vec2 toTexUv(vec2 uv) {
  vec2 c = clamp(uv, vec2(0.002), vec2(0.998));
  #ifdef IMPELLER_TARGET_OPENGLES
  c.y = 1.0 - c.y;
  #endif
  return c;
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 hw = uSize * 0.5;
  vec2 p = frag - hw;

  // Capsule / Pill Signed Distance Field matching navbar-liquid-glass/script.js genMap()
  float r = min(hw.x, hw.y);
  float bw = min(r * 0.95, 58.0 * uDpr);

  float sx = p.x < 0.0 ? -1.0 : 1.0;
  float sy = p.y < 0.0 ? -1.0 : 1.0;

  vec2 q = abs(p) - (hw - vec2(r));
  vec2 o = max(q, vec2(0.0));
  float oLen = length(o);
  float sd = oLen + min(max(q.x, q.y), 0.0) - r;

  vec2 n;
  if (o.x > 0.0 || o.y > 0.0) {
    n = (o / max(oLen, 0.0001)) * vec2(sx, sy);
  } else if (q.x > q.y) {
    n = vec2(sx, 0.0);
  } else {
    n = vec2(0.0, sy);
  }

  // Bevel falloff curve: m = (1 - t)^2.2
  float t = clamp(-sd / max(bw, 1.0), 0.0, 1.0);
  float m = pow(max(1.0 - t, 0.0001), 2.2);

  // Displacement vector in pixels (pulls background inward along edge normal)
  vec2 dir = -n * m;
  float s = uScale * uDpr;
  float k = uDisp;

  vec2 baseUv = frag / max(uSize, vec2(1.0));
  vec2 uvR = baseUv + (dir * s * (1.0 + k)) / max(uSize, vec2(1.0));
  vec2 uvG = baseUv + (dir * s) / max(uSize, vec2(1.0));
  vec2 uvB = baseUv + (dir * s * (1.0 - k)) / max(uSize, vec2(1.0));

  // Subtle 0.6px optical softening (matches CSS blur(0.6px))
  vec2 px = vec2(0.65 * uDpr) / max(uSize, vec2(1.0));

  float cR = (
    texture(uTexture, toTexUv(uvR)).r * 0.5 +
    texture(uTexture, toTexUv(uvR + vec2(px.x, 0.0))).r * 0.25 +
    texture(uTexture, toTexUv(uvR - vec2(px.x, 0.0))).r * 0.25
  );
  float cG = (
    texture(uTexture, toTexUv(uvG)).g * 0.5 +
    texture(uTexture, toTexUv(uvG + vec2(0.0, px.y))).g * 0.25 +
    texture(uTexture, toTexUv(uvG - vec2(0.0, px.y))).g * 0.25
  );
  float cB = (
    texture(uTexture, toTexUv(uvB)).b * 0.5 +
    texture(uTexture, toTexUv(uvB + vec2(px.x, -px.y))).b * 0.25 +
    texture(uTexture, toTexUv(uvB - vec2(px.x, -px.y))).b * 0.25
  );

  vec3 col = vec3(cR, cG, cB);

  // Match CSS saturate(1.2) brightness(1.04)
  float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
  col = mix(vec3(luma), col, 1.22) * 1.04;

  // Subtle chromatic edge shimmer proportional to uDisp & bevel m
  float rim = pow(max(1.0 - t, 0.0001), 3.4) * k;
  col += vec3(rim * 0.28, rim * 0.06, rim * 0.34);

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
