// Backdrop colour filters: a 5x5 colour matrix applied to the whole screen by DWM (Magnification API),
// blended toward "no change" by an intensity, with fades, sign-in default and a daily schedule.
#pragma once
#include <windows.h>

// the filters, then Windows 11's screen tints (Settings > Accessibility > Screen tint), the last one in a colour of your own
enum { FILTER_CARDS = 11, TINT_FIRST = FILTER_CARDS, TINT_CUSTOM = TINT_FIRST + 6, FILTER_COUNT = TINT_CUSTOM + 1 };
const wchar_t* FilterName(int type);
// rows = output channel; intensity 0..1 blends from identity to the full filter
void FilterMatrix(int type, float intensity, float m[3][3], float off[3]);
void FilterCurrent(float m[3][3], float off[3]);   // what's on screen right now (mid-fade too); any thread

struct FilterSettings {
    int type = 0;                      // Sepia
    int intensity = 70;                // percent
    COLORREF tint = RGB(214, 190, 240);   // the custom tint, as picked
    bool atLogin = false;              // turn on when signing in
    bool schedule = false;             // daily on/off times
    int from = 21 * 60, to = 7 * 60;   // minutes after local midnight
};
extern FilterSettings g_fs;
extern bool g_filterOn;
extern bool g_deepOn;                  // deeper blacks: dark greys sink to black, white stays white. On top of any filter or tint
extern int g_deepStrength;             // percent (5..100); both are remembered
extern void (*g_filterChanged)();      // UI refresh hook (tray tooltip, panel)

void FilterSave();
void FilterStartup();                  // read settings, decide sign-in state, apply instantly
void FilterSetOn(bool on, int fadeMs); // fades from whatever is on screen now
void FilterUpdate(int fadeMs);         // type/intensity changed, or re-push after display/session changes
void DeepSetOn(bool on, int fadeMs);
void DeepSetStrength(int pct);         // live; DeepSave when the user lets go
void DeepSave();
void DeepMatrix(float strength, float m[3][3], float off[3]);   // 0..1, for ordinary sRGB values (the panel's preview)
void FilterShutdown();                 // back to normal colours, release the effect

bool ScheduleActiveNow();
void ScheduleFollow(int fadeMs);       // apply the schedule's state now (schedule switched on / times edited)
void ScheduleCheck(int fadeMs);        // only acts when an on/off time has passed (keeps manual overrides)
void ScheduleArm();                    // timer for the next on/off time
