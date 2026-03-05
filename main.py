#!/usr/bin/env python3
import sys
import json
import vless

def main():
    if len(sys.argv) < 2:
        print(json.dumps({"error": "No URI provided"}))
        sys.exit(1)

    uri = sys.argv[1]
    
    # Определяем протокол
    if uri.startswith("vless://"):
        result = vless.parse(uri)
    elif uri.startswith("vmess://"):
        # Здесь в будущем будет result = vmess.parse(uri)
        result = {"error": "Vmess not implemented yet"}
    else:
        result = {"error": "Unknown protocol"}

    # Выводим JSON для обработки через jq
    print(json.dumps(result, indent=4, ensure_ascii=False))

if __name__ == "__main__":
    main()
