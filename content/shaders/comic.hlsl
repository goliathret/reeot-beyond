// bright  1 for paint, 0 for the light of the room as on every other suit
// accent  color of the light on the dark side
// pop     how pure the colors are, 1 is as in the picture
// shade   how much of the body lies in shadow, in percent
// dots    1 with dots, 0 without
// ink     how dark the shadows are, in percent

static const float3 kUp = float3(0.0, 1.0, 0.0);
static const float3 kEdgeLight = float3(0.95, 0.89, 0.88);
static const float3 kGold = float3(0.66, 0.4, 0.13);
static const float3 kTeal = float3(0.02, 0.22, 0.27);
static const float3 kBlack = float3(0.006, 0.003, 0.004);
static const float kPaint = 0.78;
static const float kCrimson = 0.04;
static const float kDeep = 0.12;
static const float kSkin = 1.15;
static const float kDotRows = 140.0;
static const float kMisprint = 0.0005;
static const float kWeave = 230.0;

float GetBrightness(float3 c) {
  return dot(c, float3(0.299, 0.587, 0.114));
}

float GetMost(float3 c) {
  return max(c.r, max(c.g, c.b));
}

// Brighter, but dark things stay darker than light ones
float Lift(float most) {
  return min(pow(most, 0.42), 0.97);
}

float IsBlack(float most) {
  return 1.0 - smoothstep(0.004, 0.02, most);
}

// The brightest place around, as a line is thin and has paint beside it. In w how much is black there
float4 LookAround(float2 uv, float3 here) {
  static const float2 kPlaces[4] = {float2(1, 0), float2(-1, 0), float2(0, 1), float2(0, -1)};
  float4 best = float4(here, 0.0);
  for (int k = 0; k < 4; ++k) {
    const float3 there = SAMPLE(color, uv + kPlaces[k] * 0.005).rgb;
    best.w += IsBlack(GetMost(there)) + IsBlack(GetMost(SAMPLE(color, uv + kPlaces[k] * 0.02).rgb));
    best.rgb = GetMost(there) > GetMost(best.rgb) ? there : best.rgb;
  }
  return best;
}

// Round dots of paint in the light, which grow as the light gets weaker until only small stars of it are left
float GetDots(SurfaceInput i, float2 pixel, float value) {
  const float2 cell = frac(pixel / i.screen.y * kDotRows) - 0.5;
  const float wide = kDotRows / i.screen.y;
  return saturate((length(cell) - (0.8 * (1.0 - value) - 0.07)) / wide + 0.5) * smoothstep(0.0, 0.08, value);
}

// The same with a red and a blue that lie a little beside each other, as in a cheap print
float3 GetPrint(SurfaceInput i, float value) {
  const float2 beside = float2(kMisprint * i.screen.y, 0.0);
  return float3(GetDots(i, i.pixel + beside, value), GetDots(i, i.pixel, value), GetDots(i, i.pixel - beside, value));
}

// 0 near and 1 and more where he is small: by how fast the picture goes by on the screen
float GetDistance(SurfaceInput i) {
  const float2 x = ddx(i.uv), y = ddy(i.uv);
  const float least = abs(x.x * y.y - x.y * y.x) / max(max(length(x), length(y)), 1e-7);
  return log2(max(least * i.screen.y / 0.42, 0.01));
}

// Small zigzags of the cloth, gone where they would be finer than the pixels
float GetWeave(float2 uv) {
  const float2 place = uv * kWeave;
  const float zigzag = place.y * 2.0 + abs(frac(place.x) * 2.0 - 1.0) * 0.9;
  const float far = saturate(1.6 - 3.0 * max(fwidth(place.x), 1.5 * fwidth(place.y)));
  return smoothstep(0.62, 0.8, abs(frac(zigzag) * 2.0 - 1.0)) * far;
}

// Finds the paint under the lines. GetLight() gets the lines in emission.x, eye frames in y, lenses in z and skin in rim
void GetSurface(SurfaceInput i, inout Surface s) {
  if (bright < 0.5) {
    return;
  }
  const float4 found = LookAround(i.uv, s.color);
  const float3 around = found.rgb;
  const float here = GetMost(s.color), most = GetMost(around);
  const float is_black = IsBlack(here);
  const float is_clean = smoothstep(0.2, 0.6, most);  // a drawn picture and not a painted one with folds
  const float is_alike = smoothstep(0.75, 0.9, dot(s.color, around) / max(length(s.color) * length(around), 1e-6));
  // From afar a line is mixed with the paint beside it
  const float far = saturate((GetDistance(i) - 1.0) * 0.5);
  const float2 limit = lerp(float2(0.0, 0.15), lerp(float2(0.2, 0.75), float2(0.55, 0.97), far), is_clean);
  const float is_line = max(is_black, (1.0 - smoothstep(limit.x, limit.y, here / max(most, 0.001))) * is_alike);
  const float is_frame = max(smoothstep(1.2, 2.2, found.w) * (1.0 - smoothstep(0.25, 0.4, most)),
                             is_black * smoothstep(4.1, 5.0, found.w));

  const float3 hue = lerp(s.color, around, is_line) / max(lerp(here, most, is_line), 0.001);
  const float least = min(hue.r, min(hue.g, hue.b));
  // The white of an eye is never as warm as the palest skin
  const float is_warm = smoothstep(0.08, 0.16, hue.r - hue.b);
  const float is_eye = smoothstep(0.55, 0.75, least) * (1.0 - is_warm);
  const float is_pink = smoothstep(0.15, 0.3, hue.b - hue.g);  // paint of a suit
  const float is_skin = smoothstep(0.12, 0.3, least) * is_warm * (1.0 - is_pink);
  const float is_colored = smoothstep(0.3, 0.55, 1.0 - least);
  float3 pure = pow(hue, pop);
  pure.b += kCrimson * pure.r;
  const float navy = 1.0 - 0.62 * saturate(pure.b - pure.r);
  // Lenses and skin keep their own color and what is drawn in them, and only get brighter
  const float lifted = Lift(lerp(here, most, is_line));
  const float3 paint = lerp(hue * lifted, pure * navy * kPaint, is_colored);

  s.emission = float3(is_line, is_frame, is_eye * (1.0 - is_line) * smoothstep(0.2, 0.5, here));
  s.rim = is_skin * (1.0 - is_line) * (1.0 - is_frame);
  s.color = lerp(lerp(paint, pow(hue, kSkin) * lifted, is_skin), s.color, is_frame);
  s.normal.xy *= 0.2;
  s.gloss = 0.02;
}

void GetLight(SurfaceInput i, Surface s, LightInput l, inout float3 color) {
  if (bright < 0.5) {
    return;
  }
  const float is_line = s.emission.x, is_frame = s.emission.y, is_white = s.emission.z;
  const float3 side = normalize(cross(kUp, i.view) + 0.0001);
  const float3 key = normalize(0.28 * i.view + 0.7 * kUp + 0.9 * side);
  const float room = GetBrightness(l.lamps) + GetBrightness(l.ambient);
  const float power = room / (room + 0.12);
  const float edge = 1.0 - l.facing;

  // Paint that runs softly into a dark tone of the same color
  const float turn = dot(l.normal, key) * 0.5 + 0.5;
  const float border = 0.12 + 0.75 * shade / 100.0;
  const float in_light = (shade > 0.0 ? smoothstep(border - 0.28, border + 0.36, turn) : 1.0) * lerp(0.65, 1.0, power);
  const float lit = lerp(in_light, 1.0, 0.4 * s.rim.x);  // Skin is never quite dark
  const float3 dark = lerp(s.color, pow(s.color, 1.3) * kDeep, saturate(ink / 100.0));
  float3 body = lerp(dark, s.color, lit);

  // The cloth shows where the light falls off
  const float from_side = smoothstep(0.25, 0.8, dot(l.normal, normalize(side + 0.55 * kUp)));
  const float between = saturate(1.0 - abs(lit - 0.4) * 3.0) + 0.9 * from_side * smoothstep(0.05, 0.3, edge);
  body += lerp(s.color, kEdgeLight, 0.1) * GetWeave(i.uv) * saturate(between) * 0.42;

  // Lines are black, and gold where light falls on them
  const float shine = saturate(smoothstep(0.66, 1.0, turn) * 0.9 + 0.9 * from_side * smoothstep(0.1, 0.5, edge));
  body = lerp(body, lerp(kBlack, kGold, shine * smoothstep(0.35, 0.85, is_line)), is_line);

  // Eye frames are polished, and show what is drawn in them
  const float3 mirror = reflect(-i.view, l.normal);
  const float across = dot(mirror, side) * 0.8 + mirror.y * 1.5 + 0.35 * i.facing;
  const float teal = smoothstep(0.1, 0.16, across) * (1.0 - smoothstep(0.38, 0.44, across));
  const float gold = smoothstep(0.52, 0.56, across) * (1.0 - smoothstep(0.66, 0.7, across));
  const float3 drawn = max(lerp(GetBrightness(s.color).xxx, s.color, 1.8), 0.0);
  body = lerp(body, kBlack + 1.4 * drawn + teal * kTeal * 0.8 + gold * kGold * 0.35, is_frame);

  // Lenses shine in the dark too, in their own color
  body = lerp(body, min(s.color * 1.1, 1.0) * lerp(0.78, 1.0, smoothstep(0.2, 0.7, turn)), is_white);

  // The strong light on one edge, which breaks into dots. Narrow places have no room for them and get a plain line,
  // weaker in folds than on the outline. outward is 0 in the middle of a round thing and 1 on its outline
  const float outward = sqrt(saturate(1.0 - l.facing * l.facing));
  const float is_toward = smoothstep(0.4, 0.95, dot(l.normal, normalize(side + 0.3 * kUp)));
  const float glow = saturate((outward - 0.66) / 0.36) * is_toward * lerp(0.85, 1.0, power);
  const float narrow = smoothstep(0.8, 1.4, length(float2(ddx(glow), ddy(glow))) * i.screen.y / kDotRows);
  const float plain = smoothstep(0.52, 0.82, glow) * lerp(0.3, 1.0, smoothstep(0.55, 0.8, edge));
  const float3 light = lerp(plain.xxx, GetPrint(i, glow), dots * (1.0 - narrow));
  const float under = 0.7 * is_line * (1.0 - smoothstep(0.55, 0.8, glow));
  const float3 edge_light = lerp(kEdgeLight, min(s.color * 1.5, 1.0), s.rim.x);
  body = lerp(body, edge_light, light * (1.0 - under) * (1.0 - 0.95 * is_frame) * (1.0 - is_white));

  // A thin light on the dark side
  const float away = smoothstep(0.1, 0.8, dot(l.normal, normalize(-side + 0.3 * kUp)));
  body += lerp(accent, 1.0, 0.2) * smoothstep(0.66, 0.95, edge) * away * 0.45;
  color = body;
}
