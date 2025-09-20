# GRE + WireGuard Setup для проброса внешнего IP через bridge1

Этот набор конфигураций поможет настроить проброс внешнего IP от Noezde через GRE туннель на внешнем хосте, затем через WireGuard на локальный хост (за NAT), где будет создан bridge1 интерфейс для подключения OpenWrt виртуалки как обычного WAN с внешним IP.

## Файлы конфигурации:

1. **`01-external-host-gre-setup.sh`** - Скрипт настройки GRE туннеля на внешнем хосте
2. **`02-external-host-wireguard-server.conf`** - Конфиг WireGuard сервера
3. **`06-generate-keys.sh`** - Скрипт для генерации WireGuard ключей
4. **`07-local-host-wireguard-client.conf`** - Конфиг WireGuard для локального хоста
5. **`08-openwrt-wan-config.conf`** - Конфиг WAN интерфейса OpenWrt
6. **`09-local-host-setup.sh`** - Скрипт автоматической настройки локального хоста
7. **`10-openwrt-wan-setup.sh`** - Скрипт настройки WAN на OpenWrt
8. **`05-step-by-step-guide.md`** - Подробная пошаговая инструкция

## Быстрый старт:

### На внешнем хосте (77.110.104.144):
```bash
# 1. Настраиваем GRE
chmod +x 01-external-host-gre-setup.sh
sudo ./01-external-host-gre-setup.sh

# 2. Генерируем ключи
chmod +x 06-generate-keys.sh
./06-generate-keys.sh

# 3. Устанавливаем WireGuard
sudo apt install wireguard  # Ubuntu/Debian

# 4. Копируем готовый конфиг
sudo cp wg0-server-ready.conf /etc/wireguard/wg0.conf

# 5. Запускаем WireGuard
sudo systemctl enable wg-quick@wg0
sudo systemctl start wg-quick@wg0
```

### На локальном хосте (за NAT):
```bash
# 1. Настраиваем WireGuard клиент
chmod +x 09-local-host-setup.sh
sudo ./09-local-host-setup.sh

# 2. Обновляем публичный ключ сервера в /etc/wireguard/wg0.conf
# 3. Запускаем WireGuard (создается bridge1)
sudo systemctl enable wg-quick@wg0
sudo systemctl start wg-quick@wg0
```

### На OpenWrt виртуалке:
```bash
# 1. Подключаем виртуалку к bridge1 хоста
# 2. Настраиваем WAN интерфейс
chmod +x 10-openwrt-wan-setup.sh
./10-openwrt-wan-setup.sh
```

## Результат:
После настройки OpenWrt виртуалка будет иметь WAN интерфейс с внешним IP **5.230.228.160/32** через bridge1, как если бы у неё был прямой доступ к внешнему IP. Шлюз будет **10.0.0.1** на локальном хосте.

## Что дальше:
После успешной настройки базового bridge1 вы сможете настроить дополнительные внешние IP адресы для других сервисов согласно вашим конфигам.

Подробную инструкцию смотрите в файле `05-step-by-step-guide.md`