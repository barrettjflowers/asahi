#!/bin/bash
# One source of truth — edit the 5 hex values below, then run ./colors.sh

BACKGROUND="1d262f"
TEXT="a1aab5"
ACCENT="a1aab5"
INACTIVE="27323f"
URGENT="004a9e"

# Text in the middle of the wallpaper; \n starts a new line, empty = solid color
QUOTE="i have no knowledge, thus i must larp"

DIR="$(cd "$(dirname "$0")" && pwd)"

# Vivaldi UI theme: `colors.sh --vivaldi` writes the palette into the user theme
# named VIVALDI_THEME and selects it. Vivaldi overwrites Preferences while it runs, so this waits
# for it to close. Run in the background below and before Vivaldi in hyprland.lua.
VIVALDI_THEME="system 2"
VIVALDI_DIR="${VIVALDI_DIR:-$HOME/.config/vivaldi-snapshot}"

vivaldi_running() {
    local lock
    lock=$(readlink "$VIVALDI_DIR/SingletonLock") || return 1
    [[ $(cat "/proc/${lock##*-}/comm" 2>/dev/null) == vivaldi-bin ]]
}

if [[ $1 == --vivaldi ]]; then
    while vivaldi_running; do sleep 0.5; done
    python3 - "$VIVALDI_DIR/Default/Preferences" "$VIVALDI_THEME" "#$BACKGROUND" "#$TEXT" "#$ACCENT" << 'PYEOF'
import json, os, sys
path, name, bg, fg, accent = sys.argv[1:]
with open(path, encoding="utf-8") as f:
    prefs = json.load(f)
themes = [t for t in prefs["vivaldi"]["themes"]["user"] if t["name"] == name]
if not themes:
    sys.exit(f"Vivaldi: no user theme named {name!r}")
colors = {"colorBg": bg, "colorFg": fg, "colorHighlightBg": accent, "colorAccentBg": accent}
before = json.dumps(prefs)
for t in themes:
    t.update(colors)
# Select the theme too: in the light/dark slot in use, or directly with scheduling off
viv = prefs["vivaldi"]
schedule = viv.setdefault("theme", {}).setdefault("schedule", {})
mode = schedule.get("enabled", 1)  # 0 off, 1 follow the OS (default), 2 timeline
if mode == 0:
    viv["themes"]["current"] = themes[0]["id"]
elif mode == 1:
    slot = "dark" if viv.get("system", {}).get("desktop_theme_color") == 1 else "light"
    schedule.setdefault("o_s", {"light": "Vivaldi1", "dark": "Vivaldi2"})[slot] = themes[0]["id"]
if json.dumps(prefs) == before:
    sys.exit()
tmp = path + ".colors-tmp"
with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f:
    json.dump(prefs, f, ensure_ascii=False, separators=(",", ":"))
os.replace(tmp, path)
PYEOF
    exit
fi

BG_R=$((16#${BACKGROUND:0:2}))
BG_G=$((16#${BACKGROUND:2:2}))
BG_B=$((16#${BACKGROUND:4:2}))

TEXT_R=$((16#${TEXT:0:2}))
TEXT_G=$((16#${TEXT:2:2}))
TEXT_B=$((16#${TEXT:4:2}))

INACTIVE_R=$((16#${INACTIVE:0:2}))
INACTIVE_G=$((16#${INACTIVE:2:2}))
INACTIVE_B=$((16#${INACTIVE:4:2}))

BR_INACTIVE="$INACTIVE_R, $INACTIVE_G, $INACTIVE_B"

# SURFACE: BACKGROUND moved 10% away from itself (Waybar module backgrounds):
# toward white on a dark BACKGROUND, toward black on a light one
if (( (BG_R * 299 + BG_G * 587 + BG_B * 114) / 1000 > 127 )); then
    SURFACE_R=$(( BG_R - BG_R / 10 ))
    SURFACE_G=$(( BG_G - BG_G / 10 ))
    SURFACE_B=$(( BG_B - BG_B / 10 ))
    SURFACE2_R=$(( BG_R - BG_R * 15 / 100 ))
    SURFACE2_G=$(( BG_G - BG_G * 15 / 100 ))
    SURFACE2_B=$(( BG_B - BG_B * 15 / 100 ))
    CLAUDE_BASE="light-ansi"
else
    SURFACE_R=$(( BG_R + (255 - BG_R) / 10 ))
    SURFACE_G=$(( BG_G + (255 - BG_G) / 10 ))
    SURFACE_B=$(( BG_B + (255 - BG_B) / 10 ))
    SURFACE2_R=$(( BG_R + (255 - BG_R) * 15 / 100 ))
    SURFACE2_G=$(( BG_G + (255 - BG_G) * 15 / 100 ))
    SURFACE2_B=$(( BG_B + (255 - BG_B) * 15 / 100 ))
    CLAUDE_BASE="dark-ansi"
fi
SURFACE=$(printf '%02x%02x%02x' $SURFACE_R $SURFACE_G $SURFACE_B)
# SURFACE2: the same, 15% (Claude Code hover/selection, one step past SURFACE)
SURFACE2=$(printf '%02x%02x%02x' $SURFACE2_R $SURFACE2_G $SURFACE2_B)

cat > "$DIR/colors.css" << EOF
@define-color background rgba($BG_R, $BG_G, $BG_B, 1.0);
@define-color text #$TEXT;
@define-color accent #$ACCENT;
@define-color inactive #$INACTIVE;
@define-color urgent #$URGENT;
@define-color surface #$SURFACE;
EOF

cat > "$DIR/colors.rasi" << EOF
* {
    bg:                          #$BACKGROUND;
    foreground-color:            #$TEXT;
    foreground-color-alt:        #$ACCENT;
    accent-color:                #$ACCENT;
    border-color:                #$ACCENT;
    on:                          #$ACCENT;
    off:                         #$INACTIVE;
    urgent:                      #$URGENT;
    surface:                     #$SURFACE;
}
EOF

cat > "$DIR/hyprland-colors.conf" << EOF
# Auto-generated from colors.sh
\$background = rgba(${BACKGROUND}ee)
\$text = rgb($TEXT)
\$accent = rgb($ACCENT)
\$inactive = rgb($INACTIVE)
\$urgent = rgb($URGENT)
EOF

cat > "$DIR/hyprland-colors.lua" << EOF
-- Auto-generated from colors.sh
return {
    background = "rgba(${BACKGROUND}ee)",
    text = "rgb($TEXT)",
    accent = "rgb($ACCENT)",
    inactive = "rgb($INACTIVE)",
    urgent = "rgb($URGENT)",
    surface2 = "rgb($SURFACE2)",
}
EOF

# tmux: @vars and status/message/copy-mode styles for ~/.tmux.conf
cat > "$DIR/tmux-colors.conf" << EOF
# Auto-generated from colors.sh
set -g @background "#$BACKGROUND"
set -g @text "#$TEXT"
set -g @accent "#$ACCENT"
set -g @inactive "#$INACTIVE"
set -g @urgent "#$URGENT"
set -g @surface "#$SURFACE"
set -g status-style "fg=#$TEXT,bg=default"
set -g message-style "fg=#$TEXT,bg=#$SURFACE,bold"
set -g message-command-style "fg=#$TEXT,bg=#$SURFACE,bold"
set -g mode-style "fg=#$TEXT,bg=#$SURFACE"
set -g copy-mode-match-style "fg=#$TEXT,bg=#$INACTIVE"
set -g copy-mode-current-match-style "fg=#$BACKGROUND,bg=#$ACCENT,bold"
set -g copy-mode-mark-style "fg=#$BACKGROUND,bg=#$URGENT"
EOF

# Waybar calendar tooltip: Pango markup can't read @define-color, so write SURFACE in directly
sed -i -E "s|(\"today\": \"<span background='#)[0-9a-fA-F]{6}|\\1$SURFACE|" ~/.config/waybar/config

mkdir -p ~/.config/swaync
cat > ~/.config/swaync/style.css << CSSEOF
/* swaync style — generated by colors.sh */

* {
  font-family: "JetBrainsMono Nerd Font Mono", monospace;
  font-size: 13px;
  font-weight: 700;
}

.notification-row {
  outline: none;
  margin: 8px 10px;
}

/* push popups below the Waybar */
.floating-notifications {
  padding-top: 7px;
}

.notification-row:focus,
.notification-row:hover {
  background: transparent;
  border-radius: 10px;
}

.notification {
  border-radius: 10px;
  border: none;
  background: #$SURFACE;
  padding: 0;
  margin: 0;
}

.notification-content {
  background: transparent;
  padding: 12px;
}

.notification-default-action {
  padding: 8px 12px;
  border-radius: 8px;
  background: transparent;
  color: #$TEXT;
  border: 1px solid transparent;
}

.notification-action {
  padding: 8px 12px;
  border-radius: 8px;
  background: #$INACTIVE;
  color: #$TEXT;
  border: 1px solid transparent;
}

.notification-default-action:hover,
.notification-action:hover {
  background: #$INACTIVE;
}

.notification-action:not(:last-child) {
  border-radius: 8px;
}

.notification-action:disabled {
  opacity: 0.5;
}

.close-button {
  background: #$URGENT;
  color: #$BACKGROUND;
  border-radius: 50%;
  padding: 2px;
}

.image {
  border-radius: 8px;
}

.summary {
  font-weight: 700;
  color: #$TEXT;
}

.body {
  color: rgba($TEXT_R, $TEXT_G, $TEXT_B, 0.9);
}

.time {
  color: rgba($TEXT_R, $TEXT_G, $TEXT_B, 0.6);
}

.notification.critical {
  border: 2px solid #$URGENT;
}

.notification.critical .notification-default-action {
  border-top: 3px solid #$URGENT;
}

.control-center {
  border-radius: 10px;
  border: 2px solid #$ACCENT;
  background: rgba($BG_R, $BG_G, $BG_B, 0.92);
  padding: 8px;
}

.control-center-list {
  background: transparent;
}

.control-center-list-placeholder {
  color: #$TEXT;
  opacity: 0.6;
}

.control-center-clear-all {
  color: #$TEXT;
  background: rgba($BR_INACTIVE, 0.6);
}

.control-center-clear-all:hover {
  background: #$INACTIVE;
  color: #$ACCENT;
}

.floating-bar {
  background: rgba($BG_R, $BG_G, $BG_B, 0.9);
  color: #$TEXT;
  border-radius: 10px;
  border: 1px solid #$INACTIVE;
}
CSSEOF

cat > ~/.config/swaync/config.json << JSONEOF
{
  "\$schema": "/etc/xdg/swaync/configSchema.json",
  "ignore-gtk-theme": true,
  "positionX": "right",
  "positionY": "top",
  "layer": "overlay",
  "layer-shell": true,
  "layer-shell-cover-screen": true,
  "cssPriority": "user",
  "notification-2fa-action": true,
  "notification-inline-replies": false,
  "notification-body-image-height": 100,
  "notification-body-image-width": 200,
  "timeout": 10,
  "timeout-low": 5,
  "timeout-critical": 0,
  "fit-to-screen": true,
  "relative-timestamps": true,
  "notification-window-width": 290,
  "keyboard-shortcuts": true,
  "notification-grouping": true,
  "image-visibility": "when-available",
  "transition-time": 0,
  "hide-on-clear": true,
  "hide-on-action": true,
  "text-empty": "No Notifications",
  "script-fail-notify": true,
  "widgets": []
}
JSONEOF

# Inside Neovim's :terminal (no COLORTERM) Claude Code has only 256 colors and
# turns each theme color into the nearest xterm-256 index (chalk's rgbToAnsi256):
# the border shows light gray, past prompts yellow. Point those indexes in kitty at
# the real colors. When two colors land on one index, the later one takes the next
# free index and the theme names that index itself, as ansi256(n).
idx256() {  # hex -> xterm-256 index, as chalk computes it
    local r=$((16#${1:0:2})) g=$((16#${1:2:2})) b=$((16#${1:4:2}))
    if (( r == g && g == b )); then
        if (( r < 8 )); then echo 16
        elif (( r > 248 )); then echo 231
        else echo $(( ((r - 8) * 48 + 247) / 494 + 232 )); fi
    else
        echo $(( 16 + 36 * ((r * 10 + 255) / 510) + 6 * ((g * 10 + 255) / 510) + (b * 10 + 255) / 510 ))
    fi
}
KITTY_256=""
declare -A CLAUDE_COLOR USED_256
for name in SURFACE SURFACE2 BACKGROUND; do
    hex=${!name}
    idx=$(idx256 $hex)
    CLAUDE_COLOR[$name]="#$hex"
    while [[ -n ${USED_256[$idx]} ]]; do
        idx=$(( idx < 255 ? idx + 1 : 16 ))
        CLAUDE_COLOR[$name]="ansi256($idx)"
    done
    USED_256[$idx]=1
    KITTY_256+="color$idx #$hex"$'\n'
done

# Claude Code theme (selected in ~/.claude/settings.json as "custom:ansi-bright"):
# past prompts on SURFACE, hover/mouse selection on SURFACE2, prompt border hidden
mkdir -p ~/.claude/themes
cat > ~/.claude/themes/ansi-bright.json << JSONEOF
{
  "name": "ansi-bright",
  "base": "$CLAUDE_BASE",
  "overrides": {
    "userMessageBackground": "${CLAUDE_COLOR[SURFACE]}",
    "userMessageBackgroundHover": "${CLAUDE_COLOR[SURFACE2]}",
    "selectionBg": "${CLAUDE_COLOR[SURFACE2]}",
    "promptBorder": "${CLAUDE_COLOR[BACKGROUND]}"
  }
}
JSONEOF
awk -v block="$KITTY_256" '
    /^# END_CLAUDE_256$/ { printf "%s", block; skip = 0 }
    !skip { print }
    /^# BEGIN_CLAUDE_256$/ { skip = 1 }
' ~/.config/kitty/kitty.conf > ~/.config/kitty/kitty.conf.tmp && mv ~/.config/kitty/kitty.conf.tmp ~/.config/kitty/kitty.conf
kill -USR1 $(pgrep -x kitty) 2>/dev/null

# Vivaldi new tab page (about:blank can't be themed): solid BACKGROUND page
cat > ~/.config/css/newtab.html << HTMLEOF
<!doctype html><meta charset="utf-8"><title>New Tab</title><style>html,body{margin:0;height:100%;background:#$BACKGROUND}</style>
HTMLEOF

# Microsoft Teams (web app in Vivaldi), a UserCSS style for Stylus: every Fluent UI color
# token Teams reads is pointed at the palette. Each `tokens` line is a palette color,
# then the --color* names it replaces.
tokens() {
    local color=$1 name
    [[ $color == transparent ]] || color="var(--d-$color)"
    shift
    for name; do echo "    --${TOKEN_PREFIX-color}$name: $color !important;"; done
}
# The --d-* colors that `tokens` points at
PALETTE_VARS="    --d-bg: #$BACKGROUND;
    --d-text: #$TEXT;
    --d-accent: #$ACCENT;
    --d-inactive: #$INACTIVE;
    --d-urgent: #$URGENT;
    --d-surface: #$SURFACE;
    --d-surface2: #$SURFACE2;
    --d-dim: rgba($TEXT_R, $TEXT_G, $TEXT_B, 0.7);
    --d-scrim: rgba($BG_R, $BG_G, $BG_B, 0.8);"
HUES=({Anchor,Beige,Berry,Blue,Brass,Brown,Cornflower,Cranberry,DarkGreen,DarkOrange,DarkRed,Forest,Gold,Grape,Green,Lavender,LightGreen,LightTeal,Lilac,Magenta,Marigold,Mink,Navy,Peach,Pink,Platinum,Plum,Pumpkin,Purple,Red,RoyalBlue,Seafoam,Steel,Teal,Yellow})
teams_tokens() {
    echo "    /* backgrounds */"
    tokens bg NeutralBackground{{1..10},{13..19}} NeutralBackgroundAlpha{,2} DefaultBackground7 ALTabBackground \
        BackgroundAcrylicColorized{,Fallback} SurfaceBackground SurfaceGradient Glass50 \
        GlassBackground{GradientBase,GradientFallback,OnCanvas} GroundGlass Tray{,Fallback} \
        SettingsPanelBackground SourcesFolder{Background,LoadingBackground} StaticPhotoViewBackground \
        ShimmerElementsGroupBackgroundColor CardEmptyBackground1 BrandBackgroundInverted Black
    tokens inactive NeutralBackground{1,2,3,4,5,7}Hover NeutralBackgroundDisabled{,2} \
        NeutralCardBackground{,Disabled} SubtleBackground{Hover,LightAlphaHover,InvertedHover} \
        FloatingBackground{,Disabled} SearchInputBackground1 MenuItemBackgroundHover PillBackgroundHover \
        ButtonBackground{1,2,2Disabled} HeroButtonBackground PrimaryBackgroundInteracted \
        GlassBackgroundInteracted CommandBarSubtleBackgroundInvertedHover StaticPhotoViewButtonHover \
        CardOverlayBackground{1,2} NeutralStencil1{,Alpha} ShimmerBackground1 BrandBackgroundInvertedHover \
        DragAndDropBackground{1,2} BrandBackground2{,Hover}
    tokens surface NeutralBackground{1,2,3,4,5,7}{Pressed,Selected} NeutralBackgroundStatic \
        NeutralCardBackground{Hover,Pressed,Selected} BackgroundNeutral{Heavy,Loud} \
        SubtleBackground{,LightAlpha,Inverted}{Pressed,Selected} FloatingBackground{Hover,Pressed,Selected} \
        SearchInputBackground1{Hover,Pressed} MenuItemBackgroundPressed PillBackgroundSelected{,Hover} \
        ButtonBackground{1Hover,1Pressed,2Hover,2Pressed,2Selected} HeroButtonBackground{Hover,Pressed,Selected} \
        GlassBackgroundActive CardOverlayBackground1Hover NeutralStencil2{,Alpha} ShimmerBackground2 \
        BrandBackgroundInverted{Pressed,Selected} BrandBackground2Pressed TileSelectionBackground
    tokens surface2 BrandBackground{,Static,3Static,4Static} AvatarBackground BadgeBackground \
        PersonaShimInitialsColor MonetizationButtonBackground CaptureButtonHover FABBadgeBackground
    tokens inactive BrandBackground{Hover,Pressed,PressedGlobal,Selected}
    tokens accent CompoundBrandBackground{,Hover,Pressed} NeutralBackgroundInverted{,Hover,Pressed,Selected} \
        SurfaceBackgroundInverted
    tokens dim NeutralBackgroundInvertedDisabled
    tokens scrim BackgroundOverlay OverlayBackground{,2,3} OverlayCustom Black{50,80} TileOverlayBackground \
        SourcesFolderOverlayBackground ScrollbarOverlay CompoundBrandBackgroundAlpha20
    tokens transparent SubtleBackground{,LightAlpha,Inverted} TransparentBackground{,Hover,Pressed,Selected} \
        ActionBarGlowBackground FABGlowBackground{Hover,Pressed}

    echo "    /* text and icons */"
    tokens text NeutralForeground{1,2,5}{,Hover,Pressed,Selected} NeutralForeground1Focus \
        NeutralForeground3{Hover,Pressed,Selected} NeutralForeground2Link{,Hover,Pressed,Selected} \
        NeutralForeground{OnBrand,StaticInverted} Avatar BadgeForeground PersonaShimInitialsTextColor ButtonIcon
    tokens accent NeutralForeground{2,3}Brand{Hover,Pressed,Selected} BrandForeground{1,2} \
        BrandForeground{1Global,1Pressed,2Hover,2Pressed} BrandForegroundLink{,Hover,Pressed,Selected} \
        BrandForegroundInverted{,Hover,Pressed} BrandForegroundOnLight{,Hover,Pressed,PressedAlpha40,Selected} \
        CompoundBrandForeground1{,Hover,Pressed} IconForegroundSelected TeamsBrand1{Hover,Pressed,Selected} \
        BrandFlair{1,2,3} HCFlair{1,2,3} {BrandMorseCode,HCMorseCode}{1..9} TeamsAiInterpreterIconMiddle
    tokens dim NeutralForeground{3,4,Disabled,InvertedDisabled} SecondaryText
    tokens bg NeutralForegroundInverted{,2,Hover,Pressed,Selected,Link,LinkHover,LinkPressed,LinkSelected} \
        NeutralForeground1Static

    echo "    /* borders */"
    tokens inactive NeutralStroke{2,3,4,Subtle,Alpha,Alpha2,AlphaOnDark,Disabled,Disabled2,InvertedDisabled} \
        PillStroke{1,2,2Disabled} SurfaceStroke{1,2} BrandStroke2{,Contrast} SourcesFolderStroke StrokeNeutralSoft \
        GroundGlassBorder TeamsNeutralStrokeSubtleAlpha FABStrokeDisabled
    tokens surface2 NeutralStroke1{,Hover,Pressed,Selected} NeutralStroke4{Hover,Pressed,Selected} \
        BrandStroke2{Hover,Pressed} FloatingStroke PillStroke2Hover StrokeNeutralHeavy FABStroke{,Hover}
    tokens dim NeutralStrokeAccessible
    tokens accent NeutralStrokeAccessible{Hover,Pressed,Selected} NeutralStrokeOnBrand2{,Hover,Pressed,Selected} \
        BrandStroke1 CompoundBrandStroke{,Hover,Pressed} StrokeFocus{2,3} TeamsAiInterpreterSpeakerStroke
    tokens bg NeutralStrokeOnBrand StrokeFocus1 BadgeStroke SurfaceStrokeInverted1
    tokens transparent TransparentStroke{,Interactive,Disabled}

    echo "    /* status, presence and avatar hues */"
    tokens surface2 "${HUES[@]/%/Background2}"
    tokens text "${HUES[@]/%/Foreground2}"
    tokens accent "${HUES[@]/%/BorderActive}"
    tokens inactive {Berry,DarkOrange,Green,LightGreen,Marigold,Red,Yellow}Background1
    tokens surface2 {Berry,DarkOrange,Green,LightGreen,Marigold,Yellow}Border1
    tokens accent {Berry,DarkOrange,Green,LightGreen,Marigold,Yellow}Border2
    tokens text {DarkOrange,Green,LightGreen,Marigold,Red,Yellow}Foreground{1,3} BerryForeground1 RedForeground1HCBlack
    tokens surface2 {DarkOrange,Green,LightGreen}Background3
    tokens dim {Berry,Marigold}Background3 BerryForeground3
    tokens accent YellowBackground3
    tokens urgent RedBackground3{,Hover,Pressed} RedBorder{1,2}
    tokens bg {Green,Red,Yellow}ForegroundInverted
    tokens inactive Status{Danger,Success,Warning}Background1 Status{Success,Warning}Background1Hover
    tokens surface2 Status{Success,Warning}{Background2,Border1} StatusSuccessBackground3
    tokens accent StatusWarningBackground3 Status{Success,Warning}Border{2,Active}
    tokens urgent StatusDanger{Background2,Background3,Background3Hover,Background3Pressed,Border1,Border2,BorderActive}
    tokens text Status{Danger,Success,Warning}Foreground{1,2,3}
    tokens bg Status{Danger,Success,Warning}ForegroundInverted

    echo "    /* no shadows or glows: surfaces are separated by borders instead */"
    tokens transparent BrandFlair{1,2,3}Transparent NeutralShadow{Ambient,Key}{,Darker,Lighter} \
        BrandShadow{Ambient,Key} GroundGlassShadow TeamsButtonComposite{Focus,Hover}Shadow{1..4} \
        TeamsComposite{Active,Hover}Shadow{1..4}
    printf '    --%s: 0 0 transparent !important;\n' shadow{2,4,8,16,28,64}{,Brand} shadowFlair{1,2,3} colorFlairShadow{1,2}
}
# The HUES and their per-hue lines above are --colorPalette* names
teams_tokens_css() {
    local hues
    hues=$(IFS='|'; echo "${HUES[*]}")
    teams_tokens | sed -E "s/--color(($hues)(Background|Foreground|Border))/--colorPalette\1/"
}

cat > ~/.config/css/teams.css << CSSEOF
/* ==UserStyle==
@name           Teams (desktop palette)
@namespace      barrettjflowers/asahi
@version        1.0.0
@description    Microsoft Teams in the colors.sh palette. Generated by colors.sh.
==/UserStyle== */

@-moz-document domain("teams.cloud.microsoft"), domain("teams.microsoft.com"), domain("teams.live.com") {

:root {
$PALETTE_VARS
    color-scheme: ${CLAUDE_BASE%-ansi};
    accent-color: var(--d-accent);
}

:root, .fui-FluentProvider {
$(teams_tokens_css)
}

/* Teams copies the first one into <meta name="theme-color"> while loading, and Vivaldi
   paints the window buttons of the installed app with it */
html {
    --themeTitleBarBackgroundColor: #$BACKGROUND !important;
    --themeTitleBarColor: #$TEXT !important;
    --themeBackgroundColor: #$BACKGROUND !important;
    --themeColor: #$TEXT !important;
}

html, body {
    background: var(--d-bg) !important;
    color: var(--d-text);
}

::selection {
    background: var(--d-accent) !important;
    color: var(--d-bg) !important;
}

/* menus, dialogs and popups */
.fui-MenuPopover,
.fui-PopoverSurface,
.fui-DialogSurface,
.fui-Listbox,
.fui-Toast,
.fui-Tooltip__content {
    background-color: var(--d-bg) !important;
    color: var(--d-text) !important;
    border: 1px solid var(--d-surface2) !important;
    box-shadow: none !important;
    filter: none !important;
}

/* chat bubbles: theirs, then mine */
.fui-ChatMessage__body {
    background-color: var(--d-inactive) !important;
    color: var(--d-text) !important;
}
.fui-ChatMyMessage__body {
    background-color: var(--d-surface) !important;
    color: var(--d-text) !important;
}

/* colors pasted in with a message */
:is(.fui-ChatMessage__body, .fui-ChatMyMessage__body) :is([style*="color"], font[color]):not(img, svg, svg *) {
    color: inherit !important;
}
:is(.fui-ChatMessage__body, .fui-ChatMyMessage__body) [style*="background"]:not([style*="url("]) {
    background: var(--d-surface2) !important;
}

/* links have the text color here, so underline them */
:is(.fui-ChatMessage__body, .fui-ChatMyMessage__body) a[href] {
    color: var(--d-accent) !important;
    text-decoration: underline !important;
}

:is(.fui-ChatMessage__body, .fui-ChatMyMessage__body) [itemtype\$="/Mention"] {
    background-color: var(--d-surface2) !important;
    color: var(--d-text) !important;
    border-radius: 3px;
    padding: 0 3px;
}

:is(.fui-ChatMessage__body, .fui-ChatMyMessage__body) :is(pre, code, pre *, code *) {
    background-color: var(--d-bg) !important;
    color: var(--d-text) !important;
}

}
CSSEOF

# Equibop (Discord, flatpak): a theme for Settings > Themes, same idea as Teams. Equibop
# reloads it when the file changes. Nitro, quest and media overlay colors stay as they are,
# and so do profiles with their own colors and the role colors of names.
discord_tokens() {
    local TOKEN_PREFIX=""

    echo "    /* backgrounds */"
    tokens bg background-base-{low,lower,lowest} background-surface-high app-frame-background \
        chat-background{,-default} channel-background-default panel-bg home-background \
        modal{,-footer}-background mobile-expression-picker-background-default \
        mobile-searchbar-gradient-background guild-profile-banner-background-default \
        background-code user-profile-note-background-focus polls-normal-image-background
    tokens inactive background-surface-higher background-secondary-alt background-accent bg-surface-raised \
        card-background-default card-secondary-bg embed-background{,-alternate} input-background-default \
        input-background-error-default channeltextarea-background background-code-{addition,deletion} \
        background-feedback-{critical,info,positive} notice-background-{critical,info,positive,warning} \
        toast-{critical,success}-background background-voice-muted spoiler-revealed-background
    tokens surface background-surface-highest card-{primary,secondary}-pressed-bg \
        user-profile-{activity-toolbar,overlay,toolbar}-background background-feedback-warning \
        chip-{blurple-dark,gray-dark,gray-medium,green-dark,red-dark}-background \
        status-{positive,warning}-background
    tokens scrim background-scrim{,-lightbox} context-menu-backdrop-background overlay-backdrop-lightbox \
        mobile-background-scrim-opaque

    echo "    /* hover and selection: TEXT laid over whatever is below, so they also show on cards */"
    tokens over1 background-mod-muted interactive-background-default redesign-button-tertiary-background \
        background-feedback-mod-{critical,info,positive,warning} message-background-hover \
        message-mentioned-background-hover message-highlight-background-hover
    tokens over2 background-mod-subtle interactive-background-hover user-profile-{,overlay-}background-hover \
        reaction-background-default interactive-accent-background-default \
        message-{mentioned,highlight}-background-default message-automod-background-default \
        control-{,critical-}secondary-background-default togglebutton-background-selected \
        togglebutton-critical-background-selected
    tokens over3 background-mod-normal interactive-background-{active,selected} keyword-highlight-background \
        reaction-background-{hover,active} message-automod-background-hover \
        control-{,critical-}secondary-background-hover control-icon-only-background-hover \
        togglebutton-{,critical-}background-selected-hover badge-{common,secondary}-background \
        progressbar-track-background datepicker-range-background-default polls-voted-fill
    tokens over4 background-mod-strong control-{,critical-}secondary-background-active \
        control-icon-only-background-active reaction-background-reacted-{default,hover} mention-background \
        redesign-button-tertiary-pressed-background togglebutton-background-selected-active \
        datepicker-range-background-hover polls-victor-fill

    echo "    /* filled buttons, switches, badges */"
    tokens surface2 background-brand badge-{inverted,primary,success,warning}-background \
        control-{primary,connected}-background-default interactive-accent-background-selected \
        slider-track-background spoiler-hidden-background
    tokens surface control-{primary,connected}-background-{hover,active} \
        interactive-accent-background-{hover,active}
    tokens dim spoiler-hidden-background-hover
    tokens urgent control-critical-primary-background-{default,hover,active} button-danger-background-disabled \
        badge-{notification,critical}-background background-feedback-notification
    tokens accent {checkbox,radio,switch}-background-{active,selected-default,selected-hover} \
        slider-indicator-background progressbar-indicator-background control-expressive-background-{default,hover,active}
    tokens transparent {checkbox,radio,switch}-background-{default,hover} radio-foreground-{default,hover}
    tokens bg checkbox-icon-active radio-thumb-background-active radio-foreground-active \
        switch-thumb-background-selected-default switch-thumb-icon-default \
        control-expressive-{icon,text}-{default,hover,active}
    tokens text switch-thumb-background-default
    tokens accent switch-thumb-icon-active

    echo "    /* text and icons */"
    tokens text text-{default,strong} icon-{default,strong} \
        control-{primary,secondary,connected,critical-primary,critical-secondary}-{icon,text}-{default,hover,active} \
        control-icon-only-icon-{hover,active} interactive-{icon,text}-{hover,active} \
        reaction-text-{hover,active,reacted-default} input-text-{default,error-default} mention-foreground \
        mobile-text-heading-primary button-outline-primary-text redesign-button-tertiary-{text,pressed-text} \
        togglebutton-icon-{default,hover,active,selected,selected-hover} \
        togglebutton-icon-only-icon-{default,hover,active,selected,selected-hover} \
        togglebutton-critical-icon-{default,hover,active,selected,selected-hover} \
        badge-{common,critical,inverted,notification,primary,secondary,success,warning}-text \
        chip-{blurple-dark,gray-dark,gray-medium,green-dark,red-dark}-text \
        notice-text-{critical,info,positive,warning} status-{positive,warning}-text status-danger \
        {text,icon}-feedback-{critical,info,positive,warning} {text,icon}-voice-disconnected icon-voice-muted \
        text-status-dnd steam-review-text-{mixed,negative,positive}
    tokens dim text-{muted,subtle} icon-{muted,subtle} interactive-{icon,text}-default interactive-muted \
        control-icon-only-icon-default channel-icon channels-default channel-text-area-placeholder \
        chat-text-muted input-{icon,placeholder-text}-default reaction-text-default \
        mobile-guildbar-icon-default textbox-markdown-syntax {text,icon}-status-{idle,offline} status-warning
    tokens accent text-{brand,link} icon-{brand,link} control-brand-foreground{,-new} logo-primary \
        {text,icon}-status-online {text,icon}-voice-{connected,speaking} status-{online,positive,speaking} \
        tabs-indicator-{default,overlay} navigator-header-tint
    tokens bg text-invert icon-invert
    tokens urgent icon-status-dnd icon-feedback-notification

    echo "    /* code blocks */"
    tokens text text-code{,-addition,-attribute,-builtin,-decorator,-deletion,-error,-escape,-link,-namespace} \
        text-code-{number,property,regexp,section,string,tag,title,type,variable}
    tokens accent text-code-keyword
    tokens dim text-code-{bullet,comment,operator}

    echo "    /* borders */"
    tokens surface border-{muted,subtle} app-frame-border card-border-default chat-border \
        user-profile-{,toolbar-}border reaction-border-{default,hover} input-border-readonly
    tokens surface2 border-normal control-{,critical-}secondary-border-{default,hover,active} \
        input-border-{default,hover} spine-default thread-channel-spine border-voice-muted \
        badge-{common,secondary}-border inlinenotice-border-{info,positive,warning} toast-success-border
    tokens dim border-strong {checkbox,radio,switch}-border-{default,hover} \
        border-feedback-{info,positive,warning} reaction-border-active
    tokens accent border-focus input-border-active reaction-border-reacted-default \
        togglebutton-border-{active,selected} {checkbox,radio}-border-active \
        {checkbox,radio,switch}-border-selected-{default,hover} button-outline-brand-border-active
    tokens urgent border-feedback-critical input-border-error-default inlinenotice-border-critical \
        toast-critical-border togglebutton-critical-border-active
    tokens transparent control-{primary,connected,critical-primary}-border-{default,hover,active} \
        control-icon-only-border-{hover,active} badge-{critical,inverted,notification,primary,success,warning}-border

    echo "    /* scrollbars */"
    tokens surface2 scrollbar-{auto,thin}-thumb scrollbar-auto-scrollbar-color-thumb
    tokens transparent scrollbar-{auto,thin}-track scrollbar-auto-scrollbar-color-track

    echo "    /* older styles read the brand color itself: light steps are text, dark ones are fills */"
    tokens accent brand-{100,130,160,200,230,260,300,330,345,360,400,430,460}
    tokens mid brand-{500,530,560,600,630,660}
    tokens surface brand-{700,730,760,800,830,860,900}

    echo "    /* no shadows: surfaces are separated by borders instead */"
    printf '    --%s: 0 0 transparent !important;\n' shadow-{button-overlay,high,ledge,low,low-active,low-hover,medium} \
        shadow-top-{high,ledge,low} elevation-{high,low,medium} legacy-elevation-{high,low}
    printf '    --%s: drop-shadow(0 0 transparent) !important;\n' \
        shadow-{button-overlay,high,ledge,low,low-active,low-hover,medium,top-high,top-ledge,top-low}-filter
    printf '    --%s: 0 0 0 1px var(--d-surface2) !important;\n' shadow-border elevation-stroke
    echo "    --link-decoration: underline !important;"
}

EQUIBOP_THEMES=~/.var/app/org.equicord.equibop/config/equibop/themes
mkdir -p "$EQUIBOP_THEMES"
cat > "$EQUIBOP_THEMES/desktop-palette.theme.css" << CSSEOF
/**
 * @name Desktop palette
 * @author barrettjflowers
 * @version 1.0.0
 * @description Discord in the colors.sh palette. Generated by colors.sh.
 */

:root {
$PALETTE_VARS
    --d-over1: rgba($TEXT_R, $TEXT_G, $TEXT_B, 0.05);
    --d-over2: rgba($TEXT_R, $TEXT_G, $TEXT_B, 0.09);
    --d-over3: rgba($TEXT_R, $TEXT_G, $TEXT_B, 0.16);
    --d-over4: rgba($TEXT_R, $TEXT_G, $TEXT_B, 0.25);
    --d-mid: color-mix(in srgb, var(--d-accent), var(--d-bg));
    accent-color: var(--d-accent);
}

/* Discord sets its tokens again on every element with a theme class */
:root,
:is(.theme-dark, .theme-darker, .theme-midnight, .theme-light, .visual-refresh):not(.custom-user-profile-theme) {
    color-scheme: ${CLAUDE_BASE%-ansi};
$(discord_tokens)
}

html, body {
    background: var(--d-bg) !important;
}

/* no !important, so that selecting a hidden spoiler does not show its text */
::selection {
    background: var(--d-accent);
    color: var(--d-bg);
}
CSSEOF

# Obsidian: a CSS snippet over the Retroma theme, switched on under Settings > Appearance >
# CSS snippets. Obsidian reloads it when the file changes. !important because the Style
# Settings plugin and Retroma both set some of these with higher specificity.
obsidian_tokens() {
    local TOKEN_PREFIX=""

    echo "    /* Obsidian's own gray scale and accent, which its other colors come from */"
    tokens bg color-base-{00,05,10}
    tokens inactive color-base-{20,25}
    tokens surface color-base-{30,35}
    tokens surface2 color-base-40
    tokens faint color-base-50
    tokens dim color-base-{60,70}
    tokens text color-base-100
    tokens accent color-accent{,-1,-2} interactive-accent interactive-accent-hover

    echo "    /* backgrounds */"
    tokens bg background-{paper,primary,secondary} titlebar-background{,-focused} canvas-background
    tokens inactive background-{primary,secondary}-alt background-tertiary button-normal \
        code-background metadata-background bases-cards-background menu-background \
        table-header-background
    tokens surface button-hover background-modifier-hover background-modifier-active-hover
    tokens surface2 button-active text-selection text-highlight-bg interactive-active \
        background-modifier-border{,-hover} outline-color table-border-color hr-color
    tokens accent background-modifier-border-focus blockquote-border-color checkbox-color{,-hover}
    tokens dim checkbox-border-color{,-hover}
    tokens urgent background-modifier-error{,-hover}

    echo "    /* text */"
    tokens text text-{normal,error,warning,success} bold-color italic-color code-normal button-text
    tokens dim text-muted code-comment code-punctuation code-operator link-unresolved-color
    tokens faint text-faint
    tokens accent text-accent{,-hover} link-color{,-hover} link-external-color{,-hover} \
        tag-color h{1..6}-color
    tokens bg text-on-accent{,-inverted} checkbox-marker-color

    echo "    /* named hues: syntax highlighting, folders, callouts */"
    tokens accent color-{red,orange,yellow,green,blue,indigo,violet,vermillion,amber,lime,teal,purple,magenta,rose,cyan,pink} \
        folder-color-{1..15}
    echo "    --retroma-folder-border: 1px solid var(--d-surface2) !important;"

    echo "    /* button bevels: Retroma derives these by lightness, which gives pure white in light mode */"
    echo "    --box-shadow: inset -2px -2px var(--d-bg), inset 2px 2px var(--d-surface2) !important;"
    echo "    --box-shadow-active: inset 2px 2px var(--d-bg), inset -2px -2px var(--d-surface2) !important;"
    echo "    --box-shadow-sm: inset -1px -1px var(--d-bg), inset 1px 1px var(--d-surface2) !important;"
    echo "    --box-shadow-active-sm: inset 1px 1px var(--d-bg), inset -1px -1px var(--d-surface2) !important;"

    printf "    --color-%s-rgb: $ACCENT_RGB !important;\n" red orange yellow green cyan blue purple pink
}

ACCENT_RGB="$((16#${ACCENT:0:2})), $((16#${ACCENT:2:2})), $((16#${ACCENT:4:2}))"
OBSIDIAN_DIR=~/Documents/Vault/barrettjflowers/.obsidian
if [[ -d $OBSIDIAN_DIR ]]; then
    mkdir -p "$OBSIDIAN_DIR/snippets"
    cat > "$OBSIDIAN_DIR/snippets/desktop-palette.css" << CSSEOF
/* Obsidian in the colors.sh palette. Generated by colors.sh, do not edit. */

body:is(.theme-dark, .theme-light) {
$PALETTE_VARS
    --d-faint: rgba($TEXT_R, $TEXT_G, $TEXT_B, 0.5);
$(obsidian_tokens)
}
CSSEOF
fi

# Wallpaper (hyprpaper.conf): QUOTE in TEXT on BACKGROUND, at the panel's native size
# Named quote-<BACKGROUND>-<6 random characters of QUOTE>.png. The shuffle is seeded
# with QUOTE, so the same quote and color always reuse the same file.
QUOTE_CHARS=$(grep -o '[[:alnum:]]' <<< "${QUOTE//\\n/ }" \
    | shuf -n 6 --random-source=<(yes "$QUOTE") | tr -d '\n')
WALLPAPER=~/Pictures/wallpapers/quote/quote-$BACKGROUND${QUOTE_CHARS:+-$QUOTE_CHARS}.png
mkdir -p "${WALLPAPER%/*}"
sed -i -E "s|^( *path = ).*|\\1~/Pictures/wallpapers/quote/${WALLPAPER##*/}|" ~/.config/hypr/hyprpaper.conf
magick -size 2560x1664 "xc:#$BACKGROUND" \
    -font "$(fc-match -f '%{file}' 'JetBrainsMono NFM SemiBold')" -pointsize 44 -fill "#$TEXT" \
    -gravity center -annotate +0+0 "${QUOTE//%/%%}" "$WALLPAPER"
hyprctl hyprpaper wallpaper ",$WALLPAPER,cover" > /dev/null

# Vivaldi UI theme: replace any older waiter, then write once Vivaldi is closed
pkill -f 'colors\.sh --vivaldi$'
setsid -f bash "$DIR/colors.sh" --vivaldi > /dev/null 2>&1
vivaldi_running && echo "Vivaldi is open: its theme updates when you close it and start it again"

echo "Wrote colors.css, colors.rasi, Hyprland colors, tmux-colors.conf, swaync/style.css, swaync/config.json, css/newtab.html, css/teams.css (paste into Stylus), Equibop desktop-palette.theme.css, Obsidian desktop-palette.css, ~/.claude/themes/ansi-bright.json, kitty.conf Claude 256-color block, hyprpaper.conf, wallpapers/quote/${WALLPAPER##*/}"
