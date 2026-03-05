#!/bin/bash

echo "Текущая директория: $(pwd)"

# Проверка наличия аргумента
if [ -z "$1" ]; then
    echo "Использование: $0 <код файла>"
    exit 1
fi

FILE="./url/$1.url"

# Проверка существования файла
if [ ! -f "$FILE" ]; then
    echo "Ошибка: Файл $FILE не найден."
    exit 1
fi

cat $FILE | qrencode -t png -o - | imv-wayland -
# qrencode -o "$1.png" -t png < $FILE

echo "Готово."
