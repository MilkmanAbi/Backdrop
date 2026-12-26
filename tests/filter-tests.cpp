#include "../filter.cpp"
#include <cstdio>
#include <cmath>
#include <utility>
#include <initializer_list>

int main() {
    int failed = 0;
    // Every minute, including exact boundaries, daytime, overnight and empty windows.
    for (auto range : {std::pair<int,int>{420,1260}, {1260,420}, {420,420}, {0,1439}}) {
        g_fs.from = range.first; g_fs.to = range.second;
        bool active[1440]{};
        for (int minute = range.first; minute != range.second; minute = (minute + 1) % 1440)
            active[minute] = true;
        for (int m = 0; m < 1440; ++m) {
            if (InWindow(m) != active[m]) ++failed;
        }
    }
    for (int type = 0; type < FILTER_COUNT; ++type) {
        float matrix[3][3], offset[3];
        FilterMatrix(type, 0, matrix, offset);
        for (int r = 0; r < 3; ++r) {
            if (std::abs(offset[r]) > 0.00001f) ++failed;
            for (int c = 0; c < 3; ++c)
                if (std::abs(matrix[r][c] - (r == c ? 1.f : 0.f)) > 0.00001f) ++failed;
        }
        FilterMatrix(type, 1, matrix, offset);
        for (auto& row : matrix) for (float value : row) if (!std::isfinite(value)) ++failed;
    }
    // the screen tints: Windows' multipliers, and its limits for a custom colour (70% strength; luminance 0.3-0.8, range 0.05-0.4)
    const float tints[6][3] = {{.95f,.81f,.63f},{.91f,.70f,.78f},{1,.95f,.69f},{.81f,.91f,1},{.78f,.91f,.84f},{.85f,.85f,.85f}};
    for (int t = 0; t < 6; ++t) {
        float m[3][3], o[3];
        FilterMatrix(TINT_FIRST + t, 0.5f, m, o);
        for (int r = 0; r < 3; ++r) for (int c = 0; c < 3; ++c)
            if (std::abs(m[r][c] - (r == c ? (1 + tints[t][r]) / 2 : 0.f)) > 0.0001f) ++failed;
    }
    const struct { COLORREF c; float gain[3]; } picks[] = {
        {RGB(255, 255, 255), {.8f, .8f, .8f}}, {RGB(0, 0, 0), {0, 0, 0}}, {RGB(128, 128, 128), {.50196f, .50196f, .50196f}},
        {RGB(255, 0, 0), {.6f, .2f, .2f}}};   // red: 1,0,0 -> scaled up, clamped to 1 -> range cut to 0.4 around the mean
    for (auto& p : picks) {
        float m[3][3], o[3];
        g_fs.tint = p.c;
        FilterMatrix(TINT_CUSTOM, 1, m, o);
        for (int r = 0; r < 3; ++r)
            if (std::abs(m[r][r] - (0.3f + 0.7f * p.gain[r])) > 0.001f) { printf("custom %06lx channel %d: %f\n", p.c, r, m[r][r]); ++failed; }
    }
    // deeper blacks: the cut-off (#202020 at 50%) lands on black and white on white, in sRGB values and in HDR; inverted
    // swaps black and white in both
    for (float w : {0.f, 1.f, 2.f, 3.5f}) {
        float top = w > 0 ? w : 1, cut = w > 0 ? ToLinear(0.125f) * w : 0.125f;
        g_filterOn = false; g_deepOn = true; g_deepStrength = 50;
        Mat t = Combine(w);
        if (std::abs(t.m[0][0] * cut + t.o[0]) > 0.0001f || std::abs(t.m[1][1] * top + t.o[1] - top) > 0.0001f) ++failed;
        g_filterOn = true; g_deepOn = false; g_fs.type = INVERTED; g_fs.intensity = 100;
        t = Combine(w);
        if (std::abs(t.m[0][0] * top + t.o[0]) > 0.0001f || std::abs(t.o[2] - top) > 0.0001f) ++failed;
    }
    printf("schedule: 5760 minute checks; filters: %d identity/finite checks, tints as in Windows; failures=%d\n", int(FILTER_COUNT), failed);
    return failed ? 1 : 0;
}
