#!/usr/bin/env bash
# Monitora a bateria e envia notificações críticas em 10% e 5%.

BAT_PATH="/sys/class/power_supply/BAT0"
notified_10=false
notified_5=false

# Evita múltiplas instâncias se recarregar o Hyprland
if pidof -o %PPID -x "$(basename "$0")" > /dev/null; then
    exit 0
fi

while true; do
    if [[ -r "$BAT_PATH/capacity" && -r "$BAT_PATH/status" ]]; then
        capacity=$(<"$BAT_PATH/capacity")
        status=$(<"$BAT_PATH/status")

        if [[ "$status" == "Discharging" ]]; then
            if (( capacity <= 5 )) && [[ "$notified_5" == false ]]; then
                notify-send -u critical -i battery-empty \
                    "Bateria crítica (${capacity}%)" \
                    "Conecte o carregador imediatamente para evitar o desligamento!"
                notified_5=true
                notified_10=true
            elif (( capacity <= 10 )) && [[ "$notified_10" == false ]]; then
                notify-send -u critical -i battery-caution \
                    "Bateria baixa (${capacity}%)" \
                    "Restam apenas ${capacity}% de bateria. Conecte o carregador."
                notified_10=true
            fi
        else
            notified_10=false
            notified_5=false
        fi
    fi

    sleep 30
done
