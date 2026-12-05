pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick 6.10

Singleton {
    id: root
    
    // Pywal color properties matching ~/.cache/wal/colors.json
    property color background: "#0a0a17"
    property color foreground: "#c1c1c5"
    property color cursor: "#c1c1c5"
    
    // Individual color properties from pywal
    property color color0: "#0a0a17"
    property color color1: "#993D42"
    property color color2: "#925C77"
    property color color3: "#6B7886"
    property color color4: "#996385"
    property color color5: "#A97489"
    property color color6: "#3F958D"
    property color color7: "#c1c1c5"
    property color color8: "#59596d"
    property color color9: "#993D42"
    property color color10: "#925C77"
    property color color11: "#6B7886"
    property color color12: "#996385"
    property color color13: "#A97489"
    property color color14: "#3F958D"
    property color color15: "#c1c1c5"
    
    // Semantic tokens
    readonly property color primary: color1
    readonly property color secondary: color2
    readonly property color surface: background
    readonly property color surfaceContainer: color8
    readonly property color onSurface: foreground

    // Contrast-aware semantic tokens (updated deterministically in updateSemanticColors)
    property color accent: "#c79a9c"
    property color accentSoft: "#b890a0"
    property color primaryText: "#ffffff"
    property color pillText: "#ffffff"
    property color surfaceElevated: "#f20a0a17"
    property color surfaceVariant: "#1f1f30"
    property color borderSubtle: "#24ffffff"
    property color mutedText: "#adc1c1c5"
    readonly property color warning: "#f5a97f"
    readonly property color critical: "#e35149"

    function luminance(c) {
        if (!c) return 0;
        const lin = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
    }

    function contrastRatio(c1, c2) {
        const l1 = luminance(c1);
        const l2 = luminance(c2);
        return (Math.max(l1, l2) + 0.05) / (Math.min(l1, l2) + 0.05);
    }

    function ensureReadable(fg, bg, minRatio) {
        let cur = fg;
        let tries = 0;
        const bgDark = luminance(bg) < 0.5;
        while (contrastRatio(cur, bg) < minRatio && tries < 12) {
            cur = bgDark ? Qt.lighter(cur, 1.18) : Qt.darker(cur, 1.18);
            tries++;
        }
        if (contrastRatio(cur, bg) < minRatio) {
            return bgDark ? "#f5f5fa" : "#101014";
        }
        return cur;
    }

    function updateSemanticColors(): void {
        root.accent = ensureReadable(root.color1, root.background, 4.5);
        root.accentSoft = ensureReadable(root.color5, root.background, 4.0);
        if (contrastRatio(root.color0, root.color1) >= 4.5) {
            root.primaryText = root.color0;
        } else {
            root.primaryText = luminance(root.color1) > 0.35 ? "#101014" : "#f5f5fa";
        }
        root.pillText = luminance(root.color8) > 0.45 ? "#101014" : "#ffffff";
        root.surfaceElevated = Qt.rgba(root.background.r, root.background.g, root.background.b, 0.95);
        root.surfaceVariant = luminance(root.background) < 0.5 ? Qt.lighter(root.background, 1.65) : Qt.darker(root.background, 1.15);
        root.borderSubtle = luminance(root.background) < 0.5 ? Qt.rgba(1.0, 1.0, 1.0, 0.14) : Qt.rgba(0.0, 0.0, 0.0, 0.16);
        root.mutedText = Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.68);
    }
    
    function loadColors(text: string): void {
        if (!text || text.trim().length === 0) return;
        try {
            const data = JSON.parse(text);
            if (data.special) {
                if (data.special.background) root.background = data.special.background;
                if (data.special.foreground) root.foreground = data.special.foreground;
                if (data.special.cursor) root.cursor = data.special.cursor;
            }
            if (data.colors) {
                if (data.colors.color0) root.color0 = data.colors.color0;
                if (data.colors.color1) root.color1 = data.colors.color1;
                if (data.colors.color2) root.color2 = data.colors.color2;
                if (data.colors.color3) root.color3 = data.colors.color3;
                if (data.colors.color4) root.color4 = data.colors.color4;
                if (data.colors.color5) root.color5 = data.colors.color5;
                if (data.colors.color6) root.color6 = data.colors.color6;
                if (data.colors.color7) root.color7 = data.colors.color7;
                if (data.colors.color8) root.color8 = data.colors.color8;
                if (data.colors.color9) root.color9 = data.colors.color9;
                if (data.colors.color10) root.color10 = data.colors.color10;
                if (data.colors.color11) root.color11 = data.colors.color11;
                if (data.colors.color12) root.color12 = data.colors.color12;
                if (data.colors.color13) root.color13 = data.colors.color13;
                if (data.colors.color14) root.color14 = data.colors.color14;
                if (data.colors.color15) root.color15 = data.colors.color15;
            }
            root.updateSemanticColors();
        } catch (e) {
            console.error("Failed to parse pywal colors:", e);
        }
    }
    
    // Load colors from user's pywal cache
    FileView {
        id: pywalFile
        path: (Quickshell.env("HOME") || "/home/gabriel") + "/.cache/wal/colors.json"
        watchChanges: true
        onLoaded: root.loadColors(text())
        onFileChanged: root.loadColors(text())
    }
    
    Component.onCompleted: {
        root.updateSemanticColors();
        if (pywalFile.text()) {
            root.loadColors(pywalFile.text());
        }
    }
}
