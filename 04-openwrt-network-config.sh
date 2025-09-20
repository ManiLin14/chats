#!/bin/sh
# Скрипт настройки сети OpenWrt для работы с WireGuard WAN

echo "=== Настройка OpenWrt для WireGuard WAN ==="

# Устанавливаем необходимые пакеты
opkg update
opkg install wireguard-tools kmod-wireguard luci-proto-wireguard

# Генерируем ключи WireGuard для OpenWrt
PRIVATE_KEY=$(wg genkey)
PUBLIC_KEY=$(echo $PRIVATE_KEY | wg pubkey)

echo "OpenWrt WireGuard ключи:"
echo "Private Key: $PRIVATE_KEY"
echo "Public Key: $PUBLIC_KEY"
echo ""
echo "Добавьте Public Key в конфиг сервера на внешнем хосте!"

# Настраиваем bridge1 для дополнительных IP
uci set network.bridge1=device
uci set network.bridge1.type='bridge'
uci set network.bridge1.name='br-additional'

uci set network.additional=interface
uci set network.additional.proto='static'
uci set network.additional.device='br-additional'
uci set network.additional.ipaddr='192.168.100.1'
uci set network.additional.netmask='255.255.255.0'

# Настраиваем WireGuard как WAN интерфейс
uci set network.wg_wan=interface
uci set network.wg_wan.proto='none'
uci set network.wg_wan.device='wg0'

# Настраиваем WireGuard устройство
uci set network.@device[-1].name='wg0'
uci set network.@device[-1].type='wireguard'
uci set network.@device[-1].private_key="$PRIVATE_KEY"
uci set network.@device[-1].listen_port='51821'
uci add_list network.@device[-1].addresses='10.10.10.2/24'

# Настраиваем peer (внешний хост)
uci add network wireguard_wg0
uci set network.@wireguard_wg0[-1].public_key='SERVER_PUBLIC_KEY_HERE'
uci set network.@wireguard_wg0[-1].endpoint_host='77.110.104.144'
uci set network.@wireguard_wg0[-1].endpoint_port='51820'
uci add_list network.@wireguard_wg0[-1].allowed_ips='0.0.0.0/0'
uci set network.@wireguard_wg0[-1].persistent_keepalive='25'
uci set network.@wireguard_wg0[-1].route_allowed_ips='1'

# Настраиваем firewall
uci add firewall zone
uci set firewall.@zone[-1].name='wg_wan'
uci add_list firewall.@zone[-1].network='wg_wan'
uci set firewall.@zone[-1].input='REJECT'
uci set firewall.@zone[-1].output='ACCEPT'
uci set firewall.@zone[-1].forward='REJECT'
uci set firewall.@zone[-1].masq='1'
uci set firewall.@zone[-1].mtu_fix='1'

uci add firewall forwarding
uci set firewall.@forwarding[-1].src='lan'
uci set firewall.@forwarding[-1].dest='wg_wan'

# Применяем изменения
uci commit
/etc/init.d/network reload
/etc/init.d/firewall reload

echo "OpenWrt настроен! Не забудьте обновить SERVER_PUBLIC_KEY_HERE в конфиге!"