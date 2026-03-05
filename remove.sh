#!/bin/bash

echo "Текущая директория: $(pwd)"

# Проверка наличия аргумента
if [ -z "$1" ]; then
    echo "Использование: $0 <код файла>"
    exit 1
fi

PNG_FILE="./$1.png"
URL_FILE="./url/$1.url"
CONFIG_FILE="./configs/$1.json"

# Проверка существования файла
if [ -f "$PNG_FILE" ]; then
    rm -f $PNG_FILE
    echo "remove $PNG_FILE"
fi

if [ -f "$URL_FILE" ]; then
    rm -f $URL_FILE
    echo "remove $URL_FILE"	
fi

if [ -f "$CONFIG_FILE" ]; then
   rm -f $CONFIG_FILE
   echo "remove $CONFIG_FILE"
fi
