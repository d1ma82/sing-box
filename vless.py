import urllib.parse
import json
import sys

def parse(url):
    # Декодируем URL
    url = urllib.parse.unquote(url)
    parsed = urllib.parse.urlparse(url)
    qs = urllib.parse.parse_qs(parsed.query)
    params = {k: v[0] for k, v in qs.items()}
    
    # Базовая структура outbound
    outbound = {
        "type": "vless",
        "tag": params.get("remark", "proxy"),
        "server": parsed.hostname,
        "server_port": int(parsed.port) if parsed.port else 443,
        "uuid": parsed.username,
        "packet_encoding": params.get("packetEncoding", "xudp")
    }

    # Flow (Reality/Vision)
    if "flow" in params:
        outbound["flow"] = params["flow"]

    # Security
    security = params.get("security", "none").lower()
    if security in ["tls", "reality"]:
        outbound["tls"] = {
            "enabled": True,
            "server_name": params.get("sni", ""),
            "utls": {
                "enabled": True, 
                "fingerprint": params.get("fp", "chrome")
            }
        }
        if security == "reality":
            outbound["tls"]["reality"] = {
                "enabled": True,
                "public_key": params.get("pbk", ""),
                "short_id": params.get("sid", "")
            }
    
    # Обработка транспорта (Transport)
    t_type = params.get("type", "tcp").lower()
    h_type = params.get("headerType", "").lower()

    if t_type == "grpc":
        outbound["transport"] = {
            "type": "grpc", 
            "service_name": params.get("serviceName", "")
        }
    elif t_type == "ws":
        outbound["transport"] = {
            "type": "ws",
            "path": params.get("path", "/"),
            "headers": {"Host": params.get("host", "")} if params.get("host") else {}
        }
    elif h_type == "http" or t_type == "http":
        # Именно этот блок нужен для вашей ссылки
        outbound["transport"] = {
            "type": "http",
            "host": [params.get("host", "")] if params.get("host") else [],
            "path": params.get("path", "/")
        }

    return outbound

