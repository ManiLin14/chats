# Пошаговая инструкция настройки GRE + WireGuard

## Схема сети:
```
Noezde GRE ←→ Внешний хост (77.110.104.144) ←→ WireGuard ←→ Локальный хост (bridge1) ←→ OpenWrt (WAN: 5.230.228.160/32)
```

## IP адреса:
- Внешний хост: 77.110.104.144
- GRE внешний IP: 5.230.228.160/32
- GRE туннель: 172.30.13.222/30 ↔ 172.30.13.221
- WireGuard сеть: 10.0.0.0/24
- WireGuard сервер: 10.0.0.1 (внешний хост)
- WireGuard клиент: 10.0.0.2 (локальный хост)
- Bridge1 на локальном хосте: 5.230.228.160/32 + 10.0.0.1/24
- OpenWrt WAN: 5.230.228.160/32 (gateway: 10.0.0.1)

## Шаг 1: Настройка внешнего хоста (77.110.104.144)

### 1.1 Запуск GRE конфигурации:
```bash
chmod +x 01-external-host-gre-setup.sh
sudo ./01-external-host-gre-setup.sh
```

### 1.2 Генерация ключей WireGuard:
```bash
# На внешнем хосте
cd /etc/wireguard
wg genkey | tee server_private.key | wg pubkey > server_public.key
```

### 1.3 Установка WireGuard:
```bash
# Ubuntu/Debian
sudo apt update && sudo apt install wireguard

# CentOS/RHEL
sudo yum install epel-release
sudo yum install wireguard-tools
```

### 1.4 Настройка WireGuard сервера:
```bash
# Копируем конфиг и подставляем реальные ключи
sudo cp 02-external-host-wireguard-server.conf /etc/wireguard/wg0.conf
sudo nano /etc/wireguard/wg0.conf  # Вставляем реальный PrivateKey

# Запускаем WireGuard
sudo systemctl enable wg-quick@wg0
sudo systemctl start wg-quick@wg0
```

## Шаг 2: Настройка локального хоста (за NAT)

### 2.1 Запуск скрипта настройки:
```bash
chmod +x 09-local-host-setup.sh
sudo ./09-local-host-setup.sh
```

### 2.2 Обмен ключами:
1. Скопируйте Public Key локального хоста из вывода скрипта
2. Добавьте его в файл `/etc/wireguard/wg0.conf` на внешнем хосте
3. Скопируйте Public Key сервера в конфиг локального хоста

### 2.3 Запуск WireGuard на локальном хосте:
```bash
sudo systemctl enable wg-quick@wg0
sudo systemctl start wg-quick@wg0
```

## Шаг 3: Настройка OpenWrt виртуалки

### 3.1 Подключение к bridge1:
1. В настройках виртуализации подключите интерфейс OpenWrt к bridge1 хоста
2. Убедитесь, что bridge1 создан после запуска WireGuard

### 3.2 Настройка WAN интерфейса:
```bash
# Подключаемся к OpenWrt по SSH
ssh root@192.168.1.1

# Выполняем скрипт настройки WAN
chmod +x 10-openwrt-wan-setup.sh
./10-openwrt-wan-setup.sh
```

## Шаг 4: Проверка соединения

### 4.1 Проверка WireGuard туннеля:
```bash
# На внешнем хосте
sudo wg show

# На локальном хосте
sudo wg show

# Проверка bridge1
ip addr show bridge1
```

### 4.2 Проверка на OpenWrt:
```bash
# Проверяем WAN интерфейс
ip addr show bridge1

# Проверяем маршруты
ip route show

# Проверяем интернет через внешний IP
curl ifconfig.me
# Должен показать 5.230.228.160
```

## Шаг 5: Настройка дополнительных IP (bridge1)

Теперь у вас есть рабочий bridge1 интерфейс на локальном хосте, к которому подключена OpenWrt виртуалка с внешним IP 5.230.228.160. Вы можете настроить дополнительные внешние IP адреса через ваши конфиги.

## Возможные проблемы и решения:

### Проблема: WireGuard не подключается на локальном хосте
**Решение:**
- Проверьте доступность внешнего хоста: `ping 77.110.104.144`
- Убедитесь, что порт 51820 открыт на внешнем хосте
- Проверьте правильность ключей

### Проблема: bridge1 не создается
**Решение:**
- Убедитесь, что WireGuard запущен: `systemctl status wg-quick@wg0`
- Проверьте логи: `journalctl -u wg-quick@wg0`
- Проверьте права на создание bridge: запуск от root

### Проблема: OpenWrt не видит внешний IP
**Решение:**
- Убедитесь, что виртуалка подключена к bridge1 хоста
- Проверьте настройки сети в гипервизоре
- Проверьте статус WAN интерфейса: `ifconfig bridge1`

## Автозапуск служб:

### На локальном хосте:
```bash
# WireGuard настроен через systemd
sudo systemctl enable wg-quick@wg0

# Bridge1 будет создаваться автоматически при запуске WireGuard
```

### На OpenWrt:
```bash
# Настройки сети сохраняются автоматически через UCI
# При перезагрузке все поднимется автоматически
```

Эта схема обеспечит стабильную работу внешнего IP через GRE + WireGuard с возможностью дальнейшего расширения.