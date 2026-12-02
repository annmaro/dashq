#!/usr/bin/env python3
import datetime
import json
import os
import sys
import time
import urllib.request

CACHE_DIR = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "dashq-weather")
LOC_CACHE = os.path.join(CACHE_DIR, "location.json")
LOC_TTL = 1800

WMO = {
    0: ("Clear sky", "󰖙", "󰖔"),
    1: ("Mainly clear", "󰖕", "󰼱"),
    2: ("Partly cloudy", "󰖕", "󰼱"),
    3: ("Overcast", "󰖐", "󰖐"),
    45: ("Fog", "󰖑", "󰖑"),
    48: ("Rime fog", "󰖑", "󰖑"),
    51: ("Light drizzle", "󰖗", "󰖗"),
    53: ("Drizzle", "󰖗", "󰖗"),
    55: ("Dense drizzle", "󰖗", "󰖗"),
    56: ("Freezing drizzle", "󰙿", "󰙿"),
    57: ("Freezing drizzle", "󰙿", "󰙿"),
    61: ("Light rain", "󰖗", "󰖗"),
    63: ("Moderate rain", "󰖖", "󰖖"),
    65: ("Heavy rain", "󰖖", "󰖖"),
    66: ("Freezing rain", "󰙿", "󰙿"),
    67: ("Freezing rain", "󰙿", "󰙿"),
    71: ("Light snow", "󰖘", "󰖘"),
    73: ("Moderate snow", "󰖘", "󰖘"),
    75: ("Heavy snow", "󰼶", "󰼶"),
    77: ("Snow grains", "󰖘", "󰖘"),
    80: ("Rain showers", "󰖗", "󰖗"),
    81: ("Rain showers", "󰖖", "󰖖"),
    82: ("Violent showers", "󰖖", "󰖖"),
    85: ("Snow showers", "󰖘", "󰖘"),
    86: ("Heavy snow showers", "󰼶", "󰼶"),
    95: ("Thunderstorm", "󰖓", "󰖓"),
    96: ("Thunderstorm + hail", "󰖓", "󰖓"),
    99: ("Thunderstorm + hail", "󰖓", "󰖓"),
}


def wmo_info(code, is_day=1):
    desc, day_icon, night_icon = WMO.get(int(code), ("Unknown", "󰖐", "󰖐"))
    return desc, (day_icon if is_day else night_icon)


def fetch_json(url):
    req = urllib.request.Request(url, headers={"User-Agent": "dashq-weather/1.0"})
    with urllib.request.urlopen(req, timeout=8) as resp:
        return json.loads(resp.read().decode("utf-8"))


def resolve_location(force=False):
    os.makedirs(CACHE_DIR, exist_ok=True)
    if not force and os.path.exists(LOC_CACHE):
        try:
            if time.time() - os.path.getmtime(LOC_CACHE) < LOC_TTL:
                with open(LOC_CACHE, "r", encoding="utf-8") as f:
                    cached = json.load(f)
                    if "lat" in cached and "lon" in cached:
                        return cached
        except Exception:
            pass

    loc = None
    try:
        d = fetch_json("https://ipwho.is/")
        if d.get("success"):
            loc = {
                "lat": d["latitude"],
                "lon": d["longitude"],
                "city": d.get("city", ""),
                "country": d.get("country", ""),
            }
    except Exception:
        pass

    if not loc:
        d = fetch_json("http://ip-api.com/json/")
        if d.get("status") == "success":
            loc = {
                "lat": d["lat"],
                "lon": d["lon"],
                "city": d.get("city", ""),
                "country": d.get("country", ""),
            }

    if not loc:
        raise RuntimeError("Failed to resolve location from IP")

    with open(LOC_CACHE, "w", encoding="utf-8") as f:
        json.dump(loc, f)
    return loc


def main():
    force = "--refresh" in sys.argv
    loc = resolve_location(force=force)
    url = (
        f"https://api.open-meteo.com/v1/forecast"
        f"?latitude={loc['lat']}&longitude={loc['lon']}&timezone=auto"
        f"&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day"
        f"&hourly=temperature_2m,weather_code,precipitation_probability,is_day&forecast_hours=6"
        f"&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&forecast_days=5"
    )
    data = fetch_json(url)
    cur = data["current"]
    cond, icon = wmo_info(cur["weather_code"], cur.get("is_day", 1))

    hourly_list = []
    h = data.get("hourly", {})
    h_times = h.get("time", [])
    for i in range(min(6, len(h_times))):
        _, h_icon = wmo_info(h["weather_code"][i], h.get("is_day", [1] * 6)[i])
        hourly_list.append({
            "time": h_times[i][11:16],
            "temp": round(h["temperature_2m"][i]),
            "icon": h_icon,
            "pop": h.get("precipitation_probability", [0] * 6)[i] or 0,
        })

    daily_list = []
    d = data.get("daily", {})
    d_times = d.get("time", [])
    for i in range(min(5, len(d_times))):
        dt = datetime.date.fromisoformat(d_times[i])
        day_name = "Today" if i == 0 else dt.strftime("%a")
        _, d_icon = wmo_info(d["weather_code"][i], 1)
        daily_list.append({
            "day": day_name,
            "min": round(d["temperature_2m_min"][i]),
            "max": round(d["temperature_2m_max"][i]),
            "icon": d_icon,
            "pop": d.get("precipitation_probability_max", [0] * 5)[i] or 0,
        })

    out = {
        "ok": True,
        "city": loc.get("city", ""),
        "country": loc.get("country", ""),
        "temp": round(cur["temperature_2m"]),
        "feels_like": round(cur["apparent_temperature"]),
        "humidity": round(cur["relative_humidity_2m"]),
        "wind": round(cur["wind_speed_10m"]),
        "condition": cond,
        "icon": icon,
        "hourly": hourly_list,
        "daily": daily_list,
    }
    print(json.dumps(out))


if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        print(json.dumps({"ok": False, "error": str(e), "icon": "󰖐", "temp": "--", "condition": "Unavailable"}))
