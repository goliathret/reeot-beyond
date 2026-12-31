// bright  1 for paint and ink, 0 for the light of the room as on every other suit
// accent  color of the line around the dark side
// pop     how pure the colors are, 1 is as in the picture
// shade   how much of the body is ink, in percent
// dots    1 with dots, 0 without
// ink     how dark the shadows are, in percent

static const float3 kUp = float3(0.0, 1.0, 0.0);
static const float kPaint = 0.9;
static const float kSkin = 1.4;
static const float kSide = 0.6;
static const float kDotShare = 0.25;
static const float kDotRows = 170.0;
static const float kMostShade = 1.25;
static const float kLineWidth = 0.22;

float GetBrightness(float3 c) {
  return dot(c, float3(0.299, 0.587, 0.114));
}

// A step as wide as one pixel, so it is not jagged
float Cut(float border, float value) {
  return saturate((value - border) / max(fwidth(value), 0.001) + 0.5);
}

float GetDots(SurfaceInput i) {
  const float2x2 slant = float2x2(0.8, 0.6, -0.6, 0.8);
  const float2 place = mul(i.pixel / i.screen.y * kDotRows, slant);
  return dots * saturate(1.0 - 1.4 * length(frac(place) - 0.5));
}

// Flat colors: one bright tone for each, and black for the web lines
void GetSurface(SurfaceInput i, inout Surface s) {
  if (bright < 0.5) {
    return;
  }
  const float most = max(s.color.r, max(s.color.g, s.color.b));
  const float least = min(s.color.r, min(s.color.g, s.color.b));
  const float3 hue = s.color / max(most, 0.001);

  const float is_skin = smoothstep(0.3, 0.45, hue.g) * step(hue.b, hue.g + 0.05) * step(hue.g, hue.r);
  const float3 pure = pow(hue, lerp(pop, kSkin, is_skin));
  const float is_colored = smoothstep(0.15, 0.4, 1.0 - least / max(most, 0.001));
  const float is_paint = smoothstep(0.01, 0.05, most);

  s.color = lerp(1.0, pure, is_colored) * is_paint * kPaint;
  s.normal.xy *= 0.2;
  s.gloss = 0.02;  // GetLight() reads the lamps from soft highlights
}

// Paint or ink, nothing between. Uses the share of the light and not its strength, so a suit
// has both in every room
void GetLight(SurfaceInput i, Surface s, LightInput l, inout float3 color) {
  if (bright < 0.5) {
    return;
  }
  const float lamps = GetBrightness(l.lamps);
  const float share = l.highlight / max(lamps, 0.001);
  const float3 side = normalize(cross(kUp, i.view) + 0.0001);
  const float above = saturate(dot(l.normal, normalize(kUp + i.view + side * kSide)));
  const float is_there = smoothstep(0.03, 0.08, lamps + GetBrightness(l.ambient));
  const float light = (above + 0.25 * saturate(share / 0.3)) * is_there;

  const float border = shade / 100.0 * kMostShade;
  const float is_lit = shade > 0.0 ? Cut(border + kDotShare * GetDots(i), light) : 1.0;
  const float is_bright = Cut(border + 0.45, light);
  const float shadow = (1.0 - is_lit) * ink / 100.0;
  color = lerp(s.color, saturate(s.color * 1.15 + 0.12), is_bright * 0.6) * (1.0 - shadow);
  color += accent * Cut(1.0 - kLineWidth, 1.0 - l.facing) * shadow;
}
