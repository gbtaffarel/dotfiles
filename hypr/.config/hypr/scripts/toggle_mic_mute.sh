#!/usr/bin/env bash
set -euo pipefail

# Toggle the default audio source, then sync the resulting mute state
# across all ALSA input sources so both headset and built-in mics stay
# aligned and the kernel micmute LED (which tracks Dmic0) reflects it.
wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle

if wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -q '\[MUTED\]'; then
    mute_state=1
else
    mute_state=0
fi

while IFS= read -r src; do
    pactl set-source-mute "$src" "$mute_state"
done < <(pactl list short sources | awk '$2 ~ /^alsa_input\./ { print $2 }')
