#ifndef HL_BAEL_UPDATE_H
#define HL_BAEL_UPDATE_H

#ifdef _WIN32
#include <wchar.h>
int hl_bael_command(int argc, const wchar_t* const* argv);
#else
int hl_bael_command(int argc, const char* const* argv);
#endif

int bael_select_platform(char platform[24]);

#endif
