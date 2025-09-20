#!/bin/sh
# Скрипт настройки OpenWrt для использования внешнего IP через bridge1

echo "=== Настройка OpenWrt WAN через bridge1 ==="

# Настраиваем WAN интерфейс с внешним IP

# Удаляем старую конфигурацию WAN если есть
uci delete network.wan 2>/dev/null || true
uci delete network.wan6 2>/dev/null || true

# Создаем bridge1 device
uci set network.bridge1=device
uci set network.bridge1.name='bridge1'
uci set network.bridge1.type='bridge'

# Настраиваем WAN интерфейс со статическим внешним IP
uci set network.wan=interface
uci set network.wan.proto='static'
uci set network.wan.device='bridge1'
uci set network.wan.ipaddr='5.230.228.160'
uci set network.wan.netmask='255.255.255.255'
uci set network.wan.gateway='10.0.0.1'
uci set network.wan.dns='8.8.8.8 1.1.1.1'

# Дополнительный интерфейс для управления через bridge1
uci set network.bridge1_mgmt=interface
uci set network.bridge1_mgmt.proto='static'
uci set network.bridge1_mgmt.device='bridge1'
uci set network.bridge1_mgmt.ipaddr='10.0.0.3'
uci set network.bridge1_mgmt.netmask='255.255.255.0'

# Настраиваем firewall зоны
uci delete firewall.@zone[1] 2>/dev/null || true  # Удаляем старую WAN зону

uci add firewall zone
uci set firewall.@zone[-1].name='wan'
uci add_list firewall.@zone[-1].network='wan'
uci set firewall.@zone[-1].input='REJECT'
uci set firewall.@zone[-1].output='ACCEPT'
uci set firewall.@zone[-1].forward='REJECT'
uci set firewall.@zone[-1].masq='1'
uci set firewall.@zone[-1].mtu_fix='1'

# Добавляем зону для bridge1 управления
uci add firewall zone
uci set firewall.@zone[-1].name='bridge1_mgmt'
uci add_list firewall.@zone[-1].network='bridge1_mgmt'
uci set firewall.@zone[-1].input='ACCEPT'
uci set firewall.@zone[-1].output='ACCEPT'
uci set firewall.@zone[-1].forward='ACCEPT'

# Настраиваем forwarding
uci add firewall forwarding
uci set firewall.@forwarding[-1].src='lan'
uci set firewall.@forwarding[-1].dest='wan'

# Правило для входящего трафика на внешний IP
uci add firewall rule
uci set firewall.@rule[-1].name='Allow-External-IP'
uci set firewall.@rule[-1].src='wan'
uci set firewall.@rule[-1].dest_ip='5.230.228.160'
uci set firewall.@rule[-1].target='ACCEPT'

# Применяем изменения
uci commit network
uci commit firewall

# Перезапускаем сеть
/etc/init.d/network reload
/etc/init.d/firewall reload

echo ""
echo "=== OpenWrt настроен! ==="
echo "WAN интерфейс: bridge1"
echo "Внешний IP: 5.230.228.160/32"
echo "Gateway: 10.0.0.1"
echo "Управление: 10.0.0.3/24"
echo ""
echo "Теперь подключите интерфейс bridge1 в настройках виртуалки к bridge1 на хосте"
echo "После подключения WireGuard на хосте OpenWrt получит доступ к внешнему IP"