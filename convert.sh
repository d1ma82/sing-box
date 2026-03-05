#!/bin/bash

GREEN=$(tput setaf 2)
YELLOW=$(tput setaf 3)
RED=$(tput setaf 1)
RESET=$(tput sgr0)

BASE_CONFIG="base.json"
OUT_DIR="./configs"
URL_DIR="./url"
CONVERTER="./main.py"
TARGET_TAG="proxy"

# Создаем директорию для результатов, если её нет
mkdir -p "$OUT_DIR"
mkdir -p "$URL_DIR"

# Функция для обработки одной ссылки и сохранения в файл
process_url() {
    local url=$1
    local count=$2

    $CONVERTER "$url" | jq --slurpfile new_node /dev/stdin \
        --arg target "$TARGET_TAG" \
        'if .error then error(.error) else . end |
         ($new_node[0] | .tag = $target) as $final_node | 
         .outbounds |= map(if .tag == $target then $final_node else . end)' \
        "$BASE_CONFIG" > /dev/stdout
}

# Процедура тестирования
run_test() {
    local url=$1
    local count=$2
    
    # Проверка на root-права, необходимые для TUN
    if [[ $EUID -ne 0 ]]; then
       echo "[$count] Error: Test mode requires sudo/root privileges for TUN setup. Please run with sudo -E"
       exit 3
    fi

    echo "${YELLOW}[$count] Starting test for URL...${RESET}"
    
    # 1. Запуск настройки туннеля
    if [ -f "./setup_tun.sh" ]; then
        ./setup_tun.sh
    else
        echo "Error: setup_tun.sh not found"
        return 1
    fi

    # 2. Получаем конфиг (принудительно stdout)
    local config_content
    config_content=$(process_url "$url" "$count")

    if [ -z "$config_content" ]; then
        echo "Error: Failed to generate config content"
        return 1
    fi

    # 3. Запуск sing-box в фоне (используем временный файл для процесса)
    echo "$config_content" > /tmp/test_config.json
    if ./sing-box check -c /tmp/test_config.json > /dev/null 2>&1; then 
       ./sing-box run -c /tmp/test_config.json > /dev/null 2>&1 &
       local SB_PID=$!

       # Даем время на инициализацию
       sleep 3

       # 4. Проверка доступности YouTube и учет времени
       local start_time=$SECONDS
 
        # Параметры curl:
        # -sL: silent и следовать редиректам
        # --connect-timeout 5: ждать соединения не более 5 сек
        # --max-time 15: прервать всё через 15 сек (если "зависло")
        # --speed-limit 1000 --speed-time 5: стоп, если скорость < 1KB/s в течение 5 сек
       if curl -sL \
            --connect-timeout 5 \
            --max-time 15 \
            --speed-limit 1000 \
            --speed-time 5 \
            https://www.youtube.com -o /dev/null; then

          local duration=$(( SECONDS - start_time ))
          echo "${GREEN}[$count] Success! YouTube reached in ${duration}s${RESET}"
        
          # Сохранение конфига и URL
          echo "$config_content" > "$OUT_DIR/$count.json"
          echo "$url" > "$URL_DIR/$count.url"
          echo "[$count] Config saved to $OUT_DIR/$count.json"
       else
          echo "${RED}[$count] Failure: YouTube is unreachable.${RESET}"
       fi
    else
       echo "${RED}Validation error for [$count]${RESET}"
    fi

    # 5. Очистка
    kill $SB_PID 2>/dev/null
    rm -f /tmp/test_config.json
    if [ -f "./clean.sh" ]; then
        ./clean.sh
    fi
}

next_number() {
    local number="$1"
 
    # Увеличиваем число, пока существует файл ./config/$число.json
    while [[ -f "$OUT_DIR/${number}.json" ]]; do
        ((number++))
    done

    echo "$number"
    return 0
}

# --- Логика запуска ---

TEST_ENABLED=false

# Парсинг аргументов
while [[ "$#" -gt 0 ]]; do
    case $1 in
        clip) COMMAND="clip" ;;
        --test) TEST_ENABLED=true ;;
        *) echo "Unknown parameter: $1"; exit 1 ;;
    esac
    shift
done

if [ "$COMMAND" == "clip" ]; then
    if command -v wl-paste &> /dev/null; then
        CONTENT=$(wl-paste)
    else
        echo "Error: wl-paste not found."
        exit 1
    fi

    counter=$(next_number 1)
    
    while IFS= read -r line; do
        if [[ $line =~ ^(vless|vmess):// ]]; then
            if [ "$TEST_ENABLED" = true ]; then
                run_test "$line" "$counter"
            else
                process_url "$line" "$counter"
            fi
            counter=$(next_number "$counter")
        fi
    done <<< "$CONTENT"
else
    echo "Usage:"
    echo "  $0 clip                   - Process all URLs from clipboard"
    echo -e "  sudo -E  $0 clip --test   - Process and test each URL (YouTube check) \n \
                                    Require sudo previlegies"
    exit 1
fi
