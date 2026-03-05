#!/bin/bash

INTERFACE="tun"
FWMARK=600
TABLE_ID=100

# Удаляем правила маршрутизации
ip rule del to 192.168.0.0/16 lookup main priority 100
ip rule del not fwmark $FWMARK table $TABLE_ID priority 104
ip rule del not fwmark $FWMARK ipproto udp dport 53 table $TABLE_ID priority 102

# Удаляем маршруты из таблицы 100
ip route flush table $TABLE_ID

# Удаляем интерфейс
ip link set dev $INTERFACE down
ip tuntap del mode tun dev $INTERFACE

# Удалить права
setcap -r /opt/sing-box/sing-box

echo "Система возвращена в исходное состояние."
