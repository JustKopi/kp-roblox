"""Steal The XMas – Robux-termékek létrehozása Open Cloud API-kulccsal, ikonokkal.

Használat (PowerShell, a projekt gyökeréből):
    $env:ROBLOX_API_KEY = "<a kulcsod>"
    python tools/create_products.py

A kulcshoz kell: developer-product:write és game-pass:write jogosultság, az univerzum (10780514924) hozzáadva.
Amit létrehoz, azt beírja a GameConfig MarketplaceId mezőibe, és bekapcsolja a LivePurchasesEnabled-et.
Újrafuttatható: ami már kapott azonosítót (MarketplaceId ~= 0), azt kihagyja.
"""
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import uuid

UNIVERSE = 10780514924
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFIG = os.path.join(ROOT, "src", "ReplicatedStorage", "STXv2", "GameConfig", "init.luau")
ICONS = os.path.join(ROOT, "design", "art", "products")

LINE = re.compile(
    r'\["Id"\] = "(\w+)",\s*\["Type"\] = "(DeveloperProduct|GamePass)",[^{}]*?\["Name"\] = "([^"]*)",\s*'
    r'\["SuggestedRobux"\] = (\d+),\s*\["MarketplaceId"\] = (\d+),(?:[^{}]|\{[^{}]*(?:\{[^{}]*\}[^{}]*)*\})*?\["Description"\] = "([^"]*)"'
)


def multipart(fields, image_path):
    boundary = uuid.uuid4().hex
    out = []
    for k, v in fields.items():
        out.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode("utf-8"))
    if image_path and os.path.exists(image_path):
        with open(image_path, "rb") as f:
            data = f.read()
        out.append(
            f'--{boundary}\r\nContent-Disposition: form-data; name="imageFile"; filename="{os.path.basename(image_path)}"\r\n'
            f"Content-Type: image/png\r\n\r\n".encode("utf-8") + data + b"\r\n"
        )
    out.append(f"--{boundary}--\r\n".encode("utf-8"))
    return b"".join(out), f"multipart/form-data; boundary={boundary}"


def create(key, kind, name, desc, price, icon):
    if kind == "DeveloperProduct":
        url = f"https://apis.roblox.com/developer-products/v2/universes/{UNIVERSE}/developer-products"
    else:
        url = f"https://apis.roblox.com/game-passes/v1/universes/{UNIVERSE}/game-passes"
    body, ctype = multipart({"name": name, "description": desc, "price": str(price), "isForSale": "true"}, icon)
    for attempt in range(5):
        req = urllib.request.Request(url, data=body, method="POST", headers={"x-api-key": key, "Content-Type": ctype})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                res = json.loads(r.read().decode("utf-8"))
            return res.get("productId") or res.get("gamePassId") or res.get("id"), res
        except urllib.error.HTTPError as e:
            msg = e.read().decode("utf-8", "replace")
            if e.code == 429:
                time.sleep(3 * (attempt + 1))
                continue
            raise RuntimeError(f"HTTP {e.code}: {msg}")
    raise RuntimeError("túl sok 429-es válasz")


def main():
    key = os.environ.get("ROBLOX_API_KEY")
    key_file = os.path.join(ROOT, "tools", "api_key.txt")
    if os.path.exists(key_file):
        with open(key_file, "r", encoding="utf-8-sig") as f:
            key = f.read().strip()
    if not key:
        sys.exit("Tedd a kulcsot a tools/api_key.txt fájlba, vagy állítsd be a ROBLOX_API_KEY változót.")
    print(f"kulcs hossza: {len(key)} karakter")
    with open(CONFIG, "r", encoding="utf-8") as f:
        src = f.read()
    done, failed = [], []
    for m in LINE.finditer(src):
        pid, kind, name, price, mid, desc = m.groups()
        if mid != "0":
            print(f"kihagyva (már van azonosítója): {pid} = {mid}")
            continue
        icon = os.path.join(ICONS, pid + ".png")
        try:
            new_id, res = create(key, kind, name, desc, int(price), icon)
            if not new_id:
                raise RuntimeError(f"nincs azonosító a válaszban: {res}")
        except Exception as e:  # noqa: BLE001
            print(f"HIBA {pid}: {e}")
            failed.append(pid)
            continue
        print(f"kész: {pid} -> {new_id}")
        done.append((pid, new_id))
        # azonnal mentjük, hogy egy későbbi hiba se veszítse el a már létrehozott azonosítót
        src = re.sub(r'(\["Id"\] = "' + pid + r'",[^{}]*?\["MarketplaceId"\] = )0\b', r"\g<1>" + str(new_id), src, count=1)
        with open(CONFIG, "w", encoding="utf-8", newline="") as f:
            f.write(src)
        time.sleep(0.5)
    if not failed:
        src = src.replace('["LivePurchasesEnabled"] = false', '["LivePurchasesEnabled"] = true', 1)
        with open(CONFIG, "w", encoding="utf-8", newline="") as f:
            f.write(src)
    print(f"\nLétrehozva: {len(done)}, hiba: {len(failed)} {failed}")
    print("LivePurchasesEnabled:", "true" if not failed else "maradt false (javítsd a hibát, majd futtasd újra)")


if __name__ == "__main__":
    main()
