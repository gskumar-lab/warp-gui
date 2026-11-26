// The window's type scale and spacing system.
// Every font size goes through fs() and every fixed dimension/padding/spacing
// through dp(), both multiplied by the theme's font scale, so the whole UI
// grows proportionally together and text never clips its container.

function fs(base) {
    var scale = (typeof theme !== "undefined" && theme && theme.fontScale) ? theme.fontScale : 1.0;
    return Math.max(8, Math.round(base * scale));
}

function dp(base) {
    var scale = (typeof theme !== "undefined" && theme && theme.fontScale) ? theme.fontScale : 1.0;
    return Math.round(base * scale);
}

// ── Standard 4px / 8px Spacing & Padding Scale ─────────────────────────────
// Use these semantic helpers across components, layouts, and dialogs:
function padXXS()   { return dp(2); }   // 2px: micro offsets, sub-pixel alignments
function padXS()    { return dp(4); }   // 4px: tight gaps, field-label spacing
function padSM()    { return dp(8); }   // 8px: button spacing, chip gaps, icon margins
function padMD()    { return dp(12); }  // 12px: text input insets, row item gaps
function padBase()  { return dp(16); }  // 16px: card insets, toolbar padding, group gaps
function padLG()    { return dp(20); }  // 20px: section margins, view padding
function padXL()    { return dp(24); }  // 24px: modal dialog padding, major column gutter
function padXXL()   { return dp(32); }  // 32px: hero surfaces, cheat sheet margins
