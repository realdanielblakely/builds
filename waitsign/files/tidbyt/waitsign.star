"""
Applet: Wait Sign
Summary: Disney ride waits + trip countdown
Description: Cycles through up to 6 rides with live standby waits from
ThemeParks.wiki, then a countdown to your trip. Waits are colored by length;
DOWN, CLOSED and REFURB are shown in words.
Powered by ThemeParks.wiki (https://themeparks.wiki).
"""

load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

API = "https://api.themeparks.wiki/v1/entity/"
TTL = 300  # seconds; the API updates about every 5 minutes

# Defaults: Magic Kingdom favorites. Override with config (see README).
DEFAULT_RIDES = [
    ("b2260923-9315-40fd-9c6b-44dd811dbe64", "SPACE MTN"),
    ("9d4d5229-7142-44b6-b4fb-528920969a2c", "7 DWARFS"),
    ("86a41273-5f15-4b54-93b6-829f140e5161", "PETER PAN"),
    ("2551a77d-023f-4ab1-9a19-8afec0190f39", "HAUNTED"),
    ("de3309ca-97d5-4211-bffe-739fed47e92f", "BIG THUNDR"),
    ("5a43d1a7-ad53-4d25-abfe-25625f0da304", "TRON"),
]

SIGN_BROWN = "#4A2C14"
CREAM = "#F5E6C4"
GOLD = "#E8B84A"
GREY = "#8A8A8A"

def wait_color(w):
    if w <= 20:
        return "#22C55E"
    if w <= 45:
        return "#FACC15"
    if w <= 75:
        return "#F97316"
    return "#EF4444"

def fetch_ride(ride_id):
    resp = http.get(API + ride_id + "/live", ttl_seconds = TTL)
    if resp.status_code != 200:
        return None
    data = resp.json()
    live = data.get("liveData") or []
    if len(live) == 0:
        return {"name": data.get("name", ""), "status": "CLOSED", "wait": None}
    r = live[0]
    wait = None
    queue = r.get("queue") or {}
    standby = queue.get("STANDBY") or {}
    if standby.get("waitTime") != None:
        wait = int(standby["waitTime"])
    return {"name": r.get("name", ""), "status": r.get("status", "UNKNOWN"), "wait": wait}

def header(text):
    return render.Box(
        width = 64,
        height = 9,
        color = SIGN_BROWN,
        child = render.Marquee(
            width = 62,
            align = "center",
            child = render.Text(text, font = "tb-8", color = CREAM),
        ),
    )

def ride_frame(label, info):
    if info == None:
        big = render.Text("?", font = "6x13", color = GREY)
        small = render.Text("no data", font = "tom-thumb", color = GREY)
    elif info["status"] == "DOWN":
        big = render.Text("DOWN", font = "6x13", color = "#EF4444")
        small = render.Text("temporarily", font = "tom-thumb", color = GREY)
    elif info["status"] == "CLOSED":
        big = render.Text("CLOSED", font = "6x13", color = GREY)
        small = render.Text("", font = "tom-thumb")
    elif info["status"] == "REFURBISHMENT":
        big = render.Text("REFURB", font = "6x13", color = GREY)
        small = render.Text("", font = "tom-thumb")
    elif info["wait"] == None:
        big = render.Text("OPEN", font = "6x13", color = "#22C55E")
        small = render.Text("no posted wait", font = "tom-thumb", color = GREY)
    else:
        big = render.Text(str(info["wait"]), font = "6x13", color = wait_color(info["wait"]))
        small = render.Text("min wait", font = "tom-thumb", color = CREAM)
    return render.Column(
        children = [
            header(label),
            render.Box(width = 64, height = 15, child = big),
            render.Box(width = 64, height = 8, child = small),
        ],
    )

def countdown_frame(trip_name, trip_date, tz):
    parts = trip_date.split("-")
    if len(parts) != 3:
        return None
    today = time.now().in_location(tz)
    start = time.time(year = today.year, month = today.month, day = today.day, location = tz)
    trip = time.time(year = int(parts[0]), month = int(parts[1]), day = int(parts[2]), location = tz)
    days = int((trip - start).hours / 24 + 0.5)
    if days < 0:
        big = render.Text("MAGICAL!", font = "6x13", color = GOLD)
        small = render.Text("set next trip", font = "tom-thumb", color = CREAM)
    elif days == 0:
        big = render.Text("TODAY!", font = "6x13", color = GOLD)
        small = render.Text("have fun!", font = "tom-thumb", color = CREAM)
    else:
        big = render.Text(str(days), font = "6x13", color = GOLD)
        small = render.Text("day to go" if days == 1 else "days to go", font = "tom-thumb", color = CREAM)
    return render.Column(
        children = [
            header(trip_name.upper()),
            render.Box(width = 64, height = 15, child = big),
            render.Box(width = 64, height = 8, child = small),
        ],
    )

def main(config):
    tz = config.get("$tz", "America/New_York")
    seconds_each = int(config.get("seconds_each", "2"))

    rides = []
    for i in range(6):
        n = str(i + 1)
        default_id, default_label = DEFAULT_RIDES[i]
        ride_id = config.get("ride" + n, default_id).strip()
        label = config.get("label" + n, default_label if ride_id == default_id else "")
        if ride_id == "" or ride_id == "none":
            continue
        rides.append((ride_id, label))

    frames = []
    for ride_id, label in rides:
        info = fetch_ride(ride_id)
        if label == "" and info != None:
            label = info["name"]
        frames.append(ride_frame(label.upper(), info))

    cd = countdown_frame(config.get("trip_name", "Disney World"), config.get("trip_date", "2027-06-01"), tz)
    if cd != None:
        frames.append(cd)

    # Small credit at the end, as ThemeParks.wiki asks.
    frames.append(render.Column(
        main_align = "center",
        cross_align = "center",
        expanded = True,
        children = [
            render.Text("waits by", font = "tom-thumb", color = GREY),
            render.Text("ThemeParks", font = "tb-8", color = CREAM),
            render.Text(".wiki", font = "tb-8", color = CREAM),
        ],
    ))

    # One image per screen, each held for seconds_each.
    return render.Root(
        delay = seconds_each * 1000,
        show_full_animation = True,
        child = render.Animation(children = frames),
    )

def get_schema():
    fields = []
    for i in range(6):
        n = str(i + 1)
        fields.append(schema.Text(id = "ride" + n, name = "Ride " + n + " ID", desc = "ThemeParks.wiki ride id, or blank", icon = "rocket", default = DEFAULT_RIDES[i][0]))
        fields.append(schema.Text(id = "label" + n, name = "Ride " + n + " label", desc = "Short name (about 10 letters)", icon = "tag", default = DEFAULT_RIDES[i][1]))
    fields.append(schema.Text(id = "trip_name", name = "Trip name", desc = "Shown on the countdown", icon = "plane", default = "Disney World"))
    fields.append(schema.Text(id = "trip_date", name = "Trip date", desc = "YYYY-MM-DD", icon = "calendar", default = "2027-06-01"))
    return schema.Schema(version = "1", fields = fields)
