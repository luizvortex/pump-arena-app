#!/bin/bash

echo -e "\e[36mVerificando dispositivos conectados...\e[0m"

# Lê a saída do comando flutter devices
# Usa awk para filtrar linhas com "android" ou "ios", pega a segunda coluna (ID do dispositivo)
DEVICE_ID=$(flutter devices | awk -F '•' '/android|ios/ {gsub(/ /, "", $2); print $2}' | head -n 1)

if [ -n "$DEVICE_ID" ]; then
    echo -e "\e[32m📱 Dispositivo mobile encontrado: $DEVICE_ID\e[0m"
    echo -e "\e[36mIniciando Flutter no dispositivo...\e[0m"
    flutter run -d "$DEVICE_ID"
else
    echo -e "\e[33m🌐 Nenhum celular ou emulador conectado. Iniciando no Chrome...\e[0m"
    flutter run -d chrome
fi
