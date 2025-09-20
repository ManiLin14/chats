#!/bin/bash
# Скрипт для генерации WireGuard ключей

echo "=== Генерация ключей WireGuard ==="

# Проверяем наличие WireGuard
if ! command -v wg &> /dev/null; then
    echo "WireGuard не установлен! Установите его сначала."
    exit 1
fi

echo "Генерирую ключи для сервера (внешний хост)..."
SERVER_PRIVATE=$(wg genkey)
SERVER_PUBLIC=$(echo $SERVER_PRIVATE | wg pubkey)

echo "Генерирую ключи для клиента (локальный хост за NAT)..."
CLIENT_PRIVATE=$(wg genkey)
CLIENT_PUBLIC=$(echo $CLIENT_PRIVATE | wg pubkey)

echo ""
echo "=== КЛЮЧИ СЕРВЕРА (внешний хост) ==="
echo "Private Key: $SERVER_PRIVATE"
echo "Public Key:  $SERVER_PUBLIC"
echo ""
echo "=== КЛЮЧИ КЛИЕНТА (локальный хост за NAT) ===""
echo "Private Key: $CLIENT_PRIVATE"
echo "Public Key:  $CLIENT_PUBLIC"
echo ""

# Создаем готовый конфиг сервера
cat > wg0-server-ready.conf << EOF
[Interface]
PrivateKey = $SERVER_PRIVATE
Address = 10.0.0.1/24
ListenPort = 51820

PostUp = ip link set wg0 master br-wg
PostUp = ip link set wg0 up
PostDown = ip link set wg0 nomaster
PostDown = ip link set wg0 down

[Peer]
PublicKey = $CLIENT_PUBLIC
AllowedIPs = 10.0.0.2/32
PersistentKeepalive = 25
EOF

# Создаем готовый конфиг клиента для локального хоста
cat > wg0-client-ready.conf << EOF
[Interface]
PrivateKey = $CLIENT_PRIVATE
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
PublicKey = $SERVER_PUBLIC
Endpoint = 77.110.104.144:51820
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
EOF

echo "Готовые конфиги созданы:"
echo "- wg0-server-ready.conf (для внешнего хоста)"
echo "- wg0-client-ready.conf (для локального хоста за NAT)"
echo ""
echo "Скопируйте wg0-server-ready.conf в /etc/wireguard/wg0.conf на внешнем хосте"
echo "Скопируйте wg0-client-ready.conf в /etc/wireguard/wg0.conf на локальном хосте"
echo "После запуска WireGuard на локальном хосте будет создан bridge1 для OpenWrt"