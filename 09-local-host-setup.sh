#!/bin/bash
# Скрипт настройки локального хоста (за NAT) для работы с OpenWrt

echo "=== Настройка локального хоста для WireGuard и bridge1 ==="

# Проверяем права администратора
if [[ $EUID -ne 0 ]]; then
   echo "Этот скрипт должен запускаться с правами root!"
   exit 1
fi

# Включаем IP forwarding
echo 'net.ipv4.ip_forward=1' >> /etc/sysctl.conf
echo 'net.bridge.bridge-nf-call-iptables=1' >> /etc/sysctl.conf
sysctl -p

# Устанавливаем необходимые пакеты
if command -v apt &> /dev/null; then
    apt update
    apt install -y wireguard bridge-utils iptables-persistent
elif command -v yum &> /dev/null; then
    yum install -y epel-release
    yum install -y wireguard-tools bridge-utils iptables-services
fi

# Генерируем ключи WireGuard для локального хоста
LOCAL_PRIVATE=$(wg genkey)
LOCAL_PUBLIC=$(echo $LOCAL_PRIVATE | wg pubkey)

echo ""
echo "=== Ключи локального хоста ==="
echo "Private Key: $LOCAL_PRIVATE"
echo "Public Key:  $LOCAL_PUBLIC"
echo ""
echo "Добавьте Public Key в конфиг WireGuard сервера на внешнем хосте!"
echo ""

# Создаем конфиг WireGuard с реальным приватным ключом
cat > /etc/wireguard/wg0.conf << EOF
[Interface]
PrivateKey = $LOCAL_PRIVATE
Address = 10.0.0.2/24
DNS = 8.8.8.8, 1.1.1.1

PostUp = ip link add name bridge1 type bridge
PostUp = ip link set bridge1 up
PostUp = ip addr add 5.230.228.160/32 dev bridge1
PostUp = ip addr add 10.0.0.1/24 dev bridge1
PostUp = iptables -t nat -A POSTROUTING -s 10.0.0.0/24 -o %i -j MASQUERADE
PostUp = iptables -A FORWARD -i bridge1 -o %i -j ACCEPT
PostUp = iptables -A FORWARD -i %i -o bridge1 -m state --state RELATED,ESTABLISHED -j ACCEPT
PostUp = ip route add 5.230.228.160/32 dev bridge1

PostDown = ip link del bridge1
PostDown = iptables -t nat -D POSTROUTING -s 10.0.0.0/24 -o %i -j MASQUERADE
PostDown = iptables -D FORWARD -i bridge1 -o %i -j ACCEPT
PostDown = iptables -D FORWARD -i %i -o bridge1 -m state --state RELATED,ESTABLISHED -j ACCEPT

[Peer]
PublicKey = SERVER_PUBLIC_KEY_HERE
Endpoint = 77.110.104.144:51820
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
EOF

echo "Конфиг WireGuard создан: /etc/wireguard/wg0.conf"
echo ""
echo "ВНИМАНИЕ: Обновите SERVER_PUBLIC_KEY_HERE в /etc/wireguard/wg0.conf"
echo ""
echo "После обновления ключа запустите WireGuard:"
echo "systemctl enable wg-quick@wg0"
echo "systemctl start wg-quick@wg0"
echo ""
echo "После запуска WireGuard интерфейс bridge1 будет доступен для OpenWrt"
echo "Настройте в OpenWrt WAN интерфейс:"
echo "- IP: 5.230.228.160/32"
echo "- Gateway: 10.0.0.1"
echo "- Device: bridge1"