// Fork-local, see AGENTS.md. Included after screen.h and state.h.
// ScreenModes belongs to one pane and is cleared by RIS and DECSTR.
#pragma once

#include <string.h>

static inline void
fork_ime_set_disabled(Screen *screen, bool val) {
    if (screen->modes.mDISABLE_IME == val) return;
    screen->modes.mDISABLE_IME = val;
    // Discard any half-composed candidate when disabling, restore IME focus when re-enabling.
    // Purely cosmetic: the macOS key handler reads the flag live on every keypress.
    update_ime_position_for_window(screen->window_id, false, val ? -1 : 1);
}

// The OSC parser has already stripped BEL or ST. Only accept the exact
// Base64 encoding of one ASCII digit. Leave other user variables to kitty.
static inline bool
fork_ime_handle_osc1337(Screen *screen, const char *payload, size_t sz) {
    static const char off[] = "SetUserVar=ime_enabled=MA==";
    static const char on[]  = "SetUserVar=ime_enabled=MQ==";
    if (sz != sizeof(off) - 1) return false;
    const bool disable = memcmp(payload, off, sz) == 0;
    if (!disable && memcmp(payload, on, sz) != 0) return false;
    fork_ime_set_disabled(screen, disable);
    return true;
}

/* Screen.ime_disabled, so the state is observable from tests and from the debug
 * shell, and settable by the enable_ime action. Wired into screen.c's getsetters. */
static inline PyObject*
ime_disabled_get(Screen *self, void *closure UNUSED) {
    PyObject *ans = self->modes.mDISABLE_IME ? Py_True : Py_False;
    Py_INCREF(ans);
    return ans;
}

static inline int
ime_disabled_set(Screen *self, PyObject *val, void *closure UNUSED) {
    if (!val) { PyErr_SetString(PyExc_TypeError, "cannot delete ime_disabled"); return -1; }
    const int is_true = PyObject_IsTrue(val);
    if (is_true < 0) return -1;
    fork_ime_set_disabled(self, is_true == 1);
    return 0;
}
