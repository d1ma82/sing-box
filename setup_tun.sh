#!/bin/bash

# Настройки
INTERFACE="tun"
FWMARK=600
TABLE_ID=100

set -e

if [[ $EUID -ne 0 ]]; then
   echo "Ошибка: Запустите скрипт через sudo"
   exit 1
fi

# 1. Выдача прав на создание своего стека gVison
setcap cap_net_admin,cap_net_bind_service=+ep /opt/sing-box/sing-box
RULES_DIR="/run/polkit-1/rules.d"
RULE_FILE="$RULES_DIR/10-temp-sing-box.rules"
if [ ! -f "$RULE_FILE" ]; then
   mkdir -p "$RULES_DIR"
   cat <<EOF > "$RULE_FILE"

polkit.addRule(function(action, subject) {
    const allowedActions = [
        "org.freedesktop.resolve1.set-domains",
        "org.freedesktop.resolve1.set-default-route",
        "org.freedesktop.resolve1.set-dns-servers"
    ];

    // Проверяем только ID действия и имя пользователя
    if (allowedActions.indexOf(action.id) !== -1 && subject.user === "sing-box") {
        return polkit.Result.YES;
    }
});
EOF
chmod 644 "$RULE_FILE"
fi
# 2. Создаем TUN и передаем права текущему пользователю
ip tuntap add mode tun dev $INTERFACE user sing-box
ip link set dev $INTERFACE up

# 3. Создаем правило: если НЕТ метки 511, идти в таблицу 100
ip rule add to 192.168.0.0/16 lookup main priority 100
ip rule add not fwmark $FWMARK table $TABLE_ID  priority 104
ip rule add not fwmark $FWMARK ipproto udp dport 53 table $TABLE_ID  priority 102

# 4. В таблице 100 направляем всё в TUN
ip route add default dev $INTERFACE table $TABLE_ID

echo "TUN Ok"
