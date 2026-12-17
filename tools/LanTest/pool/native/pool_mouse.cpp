#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <initializer_list>
#include "pool_import.h"

// YDWE loads this plugin only for an opted-in pool session. No system cursor writes.
// The controller encodes client pixels plus one so (0,0) is distinct from no point.
static BOOL WINAPI readMouse(LPPOINT point) {
    HWND window = GetActiveWindow();
    DWORD value = window ? (DWORD)GetPropW(window, L"LanTest.Mouse.Client") : 0;
    if (!point || !value) return GetCursorPos(point);
    RECT bounds{};
    POINT pixel = { LOWORD(value)-1, HIWORD(value)-1 };
    if (!GetClientRect(window, &bounds) || !PtInRect(&bounds, pixel) ||
        !ClientToScreen(window, &pixel)) return FALSE;
    *point = pixel;
    if ((DWORD)GetPropW(window, L"LanTest.Mouse.Read") != value)
        SetPropW(window, L"LanTest.Mouse.Read", (HANDLE)value);
    return TRUE;
}

static bool readSetting(const wchar_t* key, wchar_t (&out)[MAX_PATH]) {
    DWORD n = GetEnvironmentVariableW(key, out, MAX_PATH);
    return n && n < MAX_PATH;
}

extern "C" __declspec(dllexport) const char* PluginName() { return "LanTestMouse"; }
extern "C" __declspec(dllexport) void Initialize() {
    static bool initialized = false;
    if (initialized) return;
    wchar_t desktop[MAX_PATH], expected[MAX_PATH], image[MAX_PATH], slot[MAX_PATH], room[MAX_PATH];
    DWORD size = 0;
    auto desk = GetThreadDesktop(GetCurrentThreadId());
    BOOL input = TRUE;
    if (!readSetting(L"LANTEST_MOUSE_DESKTOP", expected) || wcslen(expected) != 40 ||
        wcsncmp(expected, L"LanTest-", 8) || wcsspn(expected+8, L"0123456789abcdef") != 32 ||
        !GetUserObjectInformationW(desk, UOI_NAME, desktop, sizeof desktop, &size) ||
        wcscmp(desktop, expected) ||
        !GetUserObjectInformationW(desk, UOI_IO, &input, sizeof input, &size) || input) return;

    DWORD n = GetModuleFileNameW(nullptr, image, MAX_PATH);
    if (!n || n >= MAX_PATH || !readSetting(L"WAR3_LAN_PLAYER", slot) ||
        wcslen(slot) != 5 || wcsncmp(slot,L"LanP",4) || slot[4] < L'1' || slot[4] > L'6' ||
        !readSetting(L"WAR3_POOL_ROOM", room) || wcsncmp(room,L"Pool-",5) ||
        wcslen(room) != 29 || wcsspn(room+5, L"0123456789abcdefAB-") != 24) return;
    wchar_t game[MAX_PATH], evidence[MAX_PATH];
    swprintf_s(game, L"D:\\War3\\tools\\LanTest\\pool\\%c\\Game\\war3.exe", room[21]);
    if ((room[21] != 'A' && room[21] != 'B') || _wcsicmp(game, image)) return;
    swprintf_s(evidence, L"D:\\War3\\tools\\LanTest\\pool\\%c\\sessions\\%s\\mouse-%s.log",
               room[21], room+5, slot);
    initialized = true;
    if (!patch(GetModuleHandleW(L"Game.dll"), "GetCursorPos", 0, (void*)readMouse)) return;
    for (auto name : { L"Storm.dll", L"war3.exe", L"kkapi.dll", L"kkapi_local_plugin.dll", L"yd_lua_engine.dll" })
        patch(GetModuleHandleW(name), "GetCursorPos", 0, (void*)readMouse);
    FILE* file = nullptr;
    if (!_wfopen_s(&file, evidence, L"wx") && file) {
        fwprintf(file, L"%lu %s\n", GetCurrentProcessId(), desktop);
        fclose(file);
    }
}
