// The window's type scale and spacing system.
// Every font size goes through fs() and every fixed row height/padding through dp(),
// both multiplied by the text-size preference (Settings::textScale), so the
// whole UI grows together and text never clips its container.

function fs(base) {
    var scale = (typeof settings !== "undefined" && settings && settings.textScale)
        ? settings.textScale
        : ((typeof theme !== "undefined" && theme && theme.fontScale) ? theme.fontScale : 1.0);
    return Math.max(9, Math.round(base * scale));
}

function dp(base) {
    var scale = (typeof settings !== "undefined" && settings && settings.textScale)
        ? settings.textScale
        : ((typeof theme !== "undefined" && theme && theme.fontScale) ? theme.fontScale : 1.0);
    return Math.round(base * scale);
}

// ── Standard Spacing & Padding Scale ───────────────────────────────────────
function padXXS()   { return dp(2); }
function padXS()    { return dp(4); }
function padSM()    { return dp(8); }
function padMD()    { return dp(12); }
function padBase()  { return dp(16); }
function padLG()    { return dp(20); }
function padXL()    { return dp(24); }
function padXXL()   { return dp(32); }
