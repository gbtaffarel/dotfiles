pragma Singleton

import Quickshell
import Quickshell.Services.Mpris
import QtQuick 6.10

Singleton {
    id: root

    // Filtered & deduplicated list of real MPRIS players (exclude playerctld proxy and kdeconnect)
    readonly property var rawList: Mpris.players.values
    readonly property var list: {
        const valid = [];
        const seenDbus = new Set();
        const seenSignature = new Set();

        for (let i = 0; i < rawList.length; i++) {
            const p = rawList[i];
            if (!p) continue;

            const dbus = (p.dbusName || "").toLowerCase();
            const id = (p.identity || p.desktopEntry || "").toLowerCase();

            // Exclude playerctld proxy (copies real player's identity!) and kdeconnect
            if (dbus.includes("playerctld") || dbus.includes("kdeconnect") ||
                id.includes("playerctld") || id.includes("kdeconnect")) {
                continue;
            }

            if (dbus && seenDbus.has(dbus)) continue;
            if (dbus) seenDbus.add(dbus);

            // Guard against duplicate entries pointing to the exact same player/track
            const sig = id + "|" + (p.trackTitle || "") + "|" + (p.trackArtist || "");
            if ((p.trackTitle || "").length > 0 && seenSignature.has(sig)) continue;
            if ((p.trackTitle || "").length > 0) seenSignature.add(sig);

            valid.push(p);
        }
        return valid;
    }

    property var manualActive: null
    property int selectedIndex: 0

    // Active player: manually selected (if still present), or first playing, or selectedIndex, or first available
    readonly property var active: {
        if (list.length === 0) return null;
        if (manualActive && list.includes(manualActive)) {
            return manualActive;
        }
        for (let i = 0; i < list.length; i++) {
            if (list[i]?.isPlaying) {
                return list[i];
            }
        }
        if (selectedIndex >= 0 && selectedIndex < list.length) {
            return list[selectedIndex];
        }
        return list[0] ?? null;
    }

    readonly property bool hasPlayer: active !== null
    readonly property bool isPlaying: active?.isPlaying ?? false
    readonly property string title: active?.trackTitle ?? ""
    readonly property string artist: active?.trackArtist ?? active?.trackArtists ?? ""
    readonly property string album: active?.trackAlbum ?? ""
    readonly property string trackArtUrl: active?.trackArtUrl ?? ""
    readonly property string identity: active?.identity ?? active?.desktopEntry ?? ""

    readonly property real position: active?.position ?? 0
    readonly property real length: active?.length ?? 0
    readonly property bool positionSupported: active?.positionSupported ?? false
    readonly property bool canSeek: active?.canSeek ?? false
    readonly property bool canTogglePlaying: active?.canTogglePlaying ?? false
    readonly property bool canGoNext: active?.canGoNext ?? false
    readonly property bool canGoPrevious: active?.canGoPrevious ?? false
    readonly property bool canRaise: active?.canRaise ?? false
    readonly property bool canQuit: active?.canQuit ?? false

    function iconForPlayer(player): string {
        const id = ((player?.identity ?? player?.desktopEntry ?? player?.dbusName ?? "") + "").toLowerCase();
        if (id.includes("spotify")) return "";
        if (id.includes("firefox") || id.includes("zen")) return "󰈹";
        if (id.includes("chrome") || id.includes("chromium")) return "";
        if (id.includes("mpv")) return "󰐹";
        if (id.includes("vlc")) return "󰕼";
        return "";
    }

    function nameForPlayer(player): string {
        if (!player) return "Sem player";
        return player.identity || player.desktopEntry || "Player";
    }

    function formatLength(seconds): string {
        if (seconds === undefined || seconds === null || isNaN(seconds) || seconds < 0) {
            return "--:--";
        }
        const total = Math.floor(seconds);
        const hours = Math.floor(total / 3600);
        const mins = Math.floor((total % 3600) / 60);
        const secs = (total % 60).toString().padStart(2, "0");
        if (hours > 0) {
            return `${hours}:${mins.toString().padStart(2, "0")}:${secs}`;
        }
        return `${mins}:${secs}`;
    }

    readonly property string playerIcon: iconForPlayer(active)
    readonly property string statusIcon: isPlaying ? "" : ""

    readonly property string trackLabel: {
        if (!active) return "";
        if (title && artist) return title + " - " + artist;
        if (title) return title;
        if (identity) return identity;
        return "Mídia desconhecida";
    }

    readonly property string formattedText: active ? (playerIcon + " " + trackLabel) : ""

    function selectPlayer(player): void {
        if (!player) return;
        manualActive = player;
        const idx = list.indexOf(player);
        if (idx >= 0) selectedIndex = idx;
    }

    function playPause(): void {
        if (active) {
            if (active.canTogglePlaying) {
                active.togglePlaying();
            } else if (active.isPlaying) {
                active.pause();
            } else {
                active.play();
            }
        }
    }

    function next(): void {
        if (active && active.canGoNext) {
            active.next();
        }
    }

    function previous(): void {
        if (active && active.canGoPrevious) {
            active.previous();
        }
    }

    function switchNext(): void {
        if (list.length <= 1) return;
        const currentIdx = Math.max(0, list.indexOf(active));
        const nextIdx = (currentIdx + 1) % list.length;
        selectedIndex = nextIdx;
        manualActive = list[nextIdx];
    }

    function switchPrev(): void {
        if (list.length <= 1) return;
        const currentIdx = Math.max(0, list.indexOf(active));
        const prevIdx = (currentIdx - 1 + list.length) % list.length;
        selectedIndex = prevIdx;
        manualActive = list[prevIdx];
    }

    function seek(seconds: real): void {
        if (active && active.canSeek) {
            const maxLen = active.length > 0 ? active.length : Number.MAX_SAFE_INTEGER;
            const newPos = Math.max(0, Math.min(maxLen, (active.position || 0) + seconds));
            active.position = newPos;
        }
    }

    function setPosition(seconds: real): void {
        if (active && active.canSeek) {
            const maxLen = active.length > 0 ? active.length : seconds;
            active.position = Math.max(0, Math.min(maxLen, seconds));
        }
    }

    function raise(): void {
        if (active && active.canRaise) {
            active.raise();
        }
    }

    function quit(): void {
        if (active && active.canQuit) {
            active.quit();
        }
    }
}
