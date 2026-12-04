#!/usr/bin/env bash
set -euo pipefail

SAVEDIR="${HOME}/Imagens/hyprshot"
mkdir -p "${SAVEDIR}"
OUTFILE="${SAVEDIR}/$(date +'%Y-%m-%d-%H%M%S_hyprshot.png')"

ACTIVE_WS="$(hyprctl -j monitors | jq '[.[].activeWorkspace.id]')"
BOXES="$(
    hyprctl -j clients | jq -r --argjson ws "${ACTIVE_WS}" '
        [.[] | select(.mapped == true and .hidden == false and .workspace.id != null and (.workspace.id as $id | $ws | index($id)))]
        | .[]
        | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"
    '
)"

[ -z "${BOXES}" ] && exit 1

GEOM="$(printf '%s\n' "${BOXES}" | slurp -r || true)"
[ -z "${GEOM}" ] && exit 0

grim -g "${GEOM}" "${OUTFILE}"
wl-copy --type image/png < "${OUTFILE}"
notify-send "Screenshot saved" \
    "Image saved in <i>${OUTFILE}</i> and copied to the clipboard." \
    -t 5000 -i "${OUTFILE}" -a Hyprshot
