// Backdrop blur: two separable Gaussian passes over a captured copy of the screen (blur.cpp).
// PSH blurs along the screen's x into a second texture (and undoes the output's rotation), PSV blurs along y and
// pre-compensates for the colour filter DWM applies on top of the overlay again.
// On an HDR desktop the copy holds linear light (scRGB, 1.0 = 80 nits). It's blurred in sRGB-like values all the same:
// averaging linear light makes everything bright swell and glow.
cbuffer Params : register(b0) {
    float4 mapU, mapV;   // texture uv = (dot(mapU.xy, uv) + mapU.z, dot(mapV.xy, uv) + mapV.z)
    float2 stepUV;       // texture uv per screen pixel along the blur axis
    int taps;
    float white;         // HDR: what SDR white is in the copy; 0 = an SDR desktop, plain sRGB values
    float4 tap[12];      // x = weight, y = offset in pixels (pairs merged into one bilinear fetch)
    float4 fix[3];       // output channel i = dot(fix[i].xyz, rgb) + fix[i].w
    float4 lim;          // the uv range that may be read (min, max): the taskbar mustn't bleed into the blur
};
Texture2D src : register(t0);
SamplerState smp : register(s0);

struct V { float4 pos : SV_Position; float2 uv : TEXCOORD0; };

V VS(uint id : SV_VertexID) {   // one triangle covering the target
    V o;
    o.uv = float2((id << 1) & 2, id & 2);
    o.pos = float4(o.uv * float2(2, -2) + float2(-1, 1), 0, 1);
    return o;
}

float3 Encode(float3 c) {   // linear -> sRGB curve, carried on past white and mirrored below zero (wide-gamut colours)
    float3 a = abs(c) / white;
    return sign(c) * (a <= 0.0031308 ? 12.92 * a : 1.055 * pow(max(a, 1e-6), 1 / 2.4) - 0.055);
}

float3 Decode(float3 c) {
    float3 a = abs(c);
    return sign(c) * white * (a <= 0.04045 ? a / 12.92 : pow(max((a + 0.055) / 1.055, 1e-6), 2.4));
}

float3 Tap(float2 t) { return src.SampleLevel(smp, clamp(t, lim.xy, lim.zw), 0).rgb; }

float3 Blur(float2 uv) {
    float2 t = float2(dot(mapU.xy, uv) + mapU.z, dot(mapV.xy, uv) + mapV.z);
    float3 s = Tap(t) * tap[0].x;
    for (int k = 1; k < taps; k++) {
        float2 o = stepUV * tap[k].y;
        s += (Tap(t + o) + Tap(t - o)) * tap[k].x;
    }
    return s;
}

// the same from linear light: every pixel has to be encoded before it's averaged, so no merged fetches
float3 BlurLinear(float2 uv) {
    float2 t = float2(dot(mapU.xy, uv) + mapU.z, dot(mapV.xy, uv) + mapV.z);
    float3 s = Encode(Tap(t)) * tap[0].x;
    for (int k = 1; k < taps; k++) {
        float j = floor(tap[k].y), f = tap[k].y - j;
        float2 a = stepUV * j, b = stepUV * (j + 1);
        s += ((Encode(Tap(t + a)) + Encode(Tap(t - a))) * (1 - f) + (Encode(Tap(t + b)) + Encode(Tap(t - b))) * f) * tap[k].x;
    }
    return s;
}

float4 PSH(V i) : SV_Target {
    [branch] if (white > 0) return float4(BlurLinear(i.uv), 1);
    return float4(Blur(i.uv), 1);
}

float3 Fix(float3 c) { return float3(dot(fix[0].xyz, c) + fix[0].w, dot(fix[1].xyz, c) + fix[1].w, dot(fix[2].xyz, c) + fix[2].w); }

float4 PSV(V i) : SV_Target {
    float3 c = Blur(i.uv);
    [branch] if (white > 0) return float4(Fix(Decode(c)), 1);   // DWM filters linear light there; above 1 is normal
    return float4(saturate(Fix(c)), 1);
}

// change detection: draws only where the new copy (t0) differs from the one last blurred (t1) by more than a few
// levels; an occlusion query per tile counts the survivors
Texture2D prev : register(t1);

float4 PSD(V i) : SV_Target {
    int3 p = int3(i.pos.xy, 0);
    float3 a = src.Load(p).rgb, b = prev.Load(p).rgb;
    if (white > 0) { if (all(abs(Encode(a) - Encode(b)) < 1.5 / 255)) discard; }   // half floats: nothing gets rounded
    else if (all(abs(a - b) < 5.5 / 255)) discard;   // the filter's rounding jitters by a few levels
    return 1;
}
