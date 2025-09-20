#!/bin/bash
# Конфигурация GRE туннеля на внешнем хосте (77.110.104.144)
# Этот скрипт настраивает GRE туннель от Noezde

echo "=== Настройка GRE туннеля на внешнем хосте ==="

# Включаем IP forwarding
echo 'net.ipv4.ip_forward=1' >> /etc/sysctl.conf
sysctl -p

# Создаем GRE туннель (используем ваши данные от Noezde)
ip tunnel add gre1 mode gre local 77.110.104.144 remote 5.230.205.35 ttl 255
ip addr add 172.30.13.222/30 dev gre1
ip link set gre1 up

# Добавляем внешний IP от Noezde
ip addr add 5.230.228.160/32 dev gre1

# Настраиваем маршрутизацию для GRE
ip rule add from 5.230.228.160 table 20 prio 1
ip route add default via 172.30.13.221 dev gre1 table 20

# Создаем bridge для WireGuard
ip link add name br-wg type bridge
ip link set br-wg up
ip addr add 10.0.0.1/24 dev br-wg

# Настраиваем iptables для роутинга внешнего IP через bridge
# Разрешаем трафик с внешнего IP идти через WireGuard клиентов
iptables -t nat -A POSTROUTING -s 10.0.0.0/24 -o gre1 -j SNAT --to-source 5.230.228.160
iptables -A FORWARD -i br-wg -o gre1 -j ACCEPT
iptables -A FORWARD -i gre1 -o br-wg -m state --state RELATED,ESTABLISHED -j ACCEPT

# Настраиваем DNAT для входящих соединений на внешний IP
iptables -t nat -A PREROUTING -d 5.230.228.160 -j DNAT --to-destination 10.0.0.2
iptables -A FORWARD -d 10.0.0.2 -j ACCEPT

# Сохраняем правила iptables
iptables-save > /etc/iptables/rules.v4

echo "GRE туннель настроен! IP: 5.230.228.160"
echo "Bridge для WireGuard создан: br-wg (10.0.0.1/24)"
echo "Локальный хост должен подключиться к WireGuard с IP 10.0.0.2"