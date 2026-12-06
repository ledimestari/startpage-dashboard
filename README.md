# Homelab Dashboard

> [!NOTE]  
> This project was made using AI tools.

A self-hosted dashboard for your homelab: live server stats (via
[Beszel](https://github.com/henrygd/beszel)), a daily greeting, and a fully
editable list of services, all served by **one dependency-free Python
script**. No database, no build step, no accounts, no framework to keep
up to date.

<img width="1920" alt="image" src="https://github.com/user-attachments/assets/87b3bad3-eb48-4c4c-859b-1622e7e9f974" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/8c51a0fa-a5b1-4744-b359-9ef98ae46172" />


## Features

**Dashboard** (`/`)

- A clock, with 12h/24h format and timezone both configurable.
- A greeting pulled from `motd.txt`, with an optional custom heading.
- Live CPU / RAM / load stats for your servers, pulled from Beszel.
- A storage gauge read from a plain text file, so it works with any
  NAS or script that can write one line of text.
- An optional status list in the sidebar: backups, containers, services
  and custom checks with green / amber / red dots, configured in
  `status.json`.
- Your services, grouped into sections you define. Click a tile to
  open it in the same tab, middle-click (or cmd/ctrl-click) to open
  it in a new tab.
- Sections and individual services can each be toggled on/off without
  deleting them or losing their configuration.
- Light/dark theme follows your system setting, with a manual toggle
  in the bottom-left corner.
- Responsive layout: on desktop the sidebar stays put while the
  service list scrolls independently (no visible scrollbar); on
  narrow/mobile screens the greeting and sections come first and the
  sidebar becomes a footer at the bottom.

**Manage services** (`/manage.html`, via the gear icon)

- Add, rename, re-icon, reorder (drag the handle), or delete sections
  and services.
- Toggle any section or service on/off without deleting it.
- Pick any icon from the full [Material Design Icons](https://pictogrammers.com/library/mdi/)
  library via a searchable picker.
- Optionally set a custom highlight color per service, or leave it on
  the automatic, stable-per-service color.
- Every change saves immediately, with no separate "save" step,
  and shows up on the dashboard right away.

Everything is stored in plain files next to the script: `services.json`
for your layout, `motd.txt` for the greeting, `nas_disk.txt` for the
storage gauge. No database, and nothing to migrate between versions.

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/e67d48c4-391a-4b49-ba24-4ccd13560e54" />

## Requirements

- Python 3 (standard library only, no `pip install` needed).
- A [Beszel](https://github.com/henrygd/beszel) hub, if you want live
  server stats. The dashboard still works without one; your servers
  will just show as "down".
- A modern browser. No accounts, sessions, or auth. This is built for
  a trusted LAN, not the public internet.

## Quick start

1. Confirm Python 3 is available:

   ```bash
   python3 --version
   ```

2. Copy the example config and fill it in:

   ```bash
   cp config.env.example config.env
   nano config.env
   ```

   At minimum, set `BESZEL_URL`, `BESZEL_EMAIL`, `BESZEL_PASSWORD`, and
   `DASHBOARD_SERVERS` so the sidebar can show real stats. A **read-only**
   Beszel user is recommended, since this script only ever reads stats, never
   manages anything in Beszel. See the [configuration reference](#configuration-reference)
   below for every available setting.

3. Write your greeting into `motd.txt` (see [The greeting](#the-greeting-motdtxt)).

4. Copy `nas_disk.txt.example` to `nas_disk.txt` and fill in your real
   used/total storage (see [Storage gauge](#storage-gauge)). Skipping
   this just hides the gauge, and nothing else is affected.

5. Run it:

   ```bash
   chmod +x serve_dashboard   # first time only
   ./serve_dashboard
   ```

   You should see:

   ```
   homelab dashboard serving on http://0.0.0.0:2954 (Ctrl+C to stop)
   ```

6. From any device on your LAN, visit `http://<server-ip>:2954/`
   (or whatever `HOST`/`PORT` you configured).

7. Click the gear icon in the bottom-left corner to open **Manage
   services** and replace the example services (Home Assistant,
   Immich, Sonarr, etc.) with your own.

## Running with Docker

The repo includes a `Dockerfile` and `compose.yaml`. The container uses
the same `config.env`, `motd.txt`, `services.json` and `nas_disk.txt`
as a normal install, so you can switch between the two without
changing any files.

1. Set up `config.env` (and optionally `motd.txt` and `nas_disk.txt`)
   in the project folder, as in the [quick start](#quick-start).

2. Check who owns the folder:

   ```bash
   ls -ln
   ```

   If the owner isn't `1000:1000`, create a `.env` file next to
   `compose.yaml` with the right IDs, so the container can write
   `services.json`:

   ```
   PUID=1001
   PGID=1001
   ```

3. Build and start it:

   ```bash
   docker compose up -d --build
   ```

4. Visit `http://<server-ip>:2954/`.

How it fits with your config:

- **Data folder.** The project folder is mounted at `/data` in the
  container, and everything in `config.env` is read from there.
  Relative paths (`MOTD_PATH=motd.txt` and so on) work unchanged.
  Absolute paths outside the project folder (such as
  `MOTD_PATH=/srv/motd/motd.txt`) need an extra volume in
  `compose.yaml` that mounts that file's folder at the same path.
- **Port.** Inside the container the server always listens on
  `0.0.0.0:2954`, and `HOST`/`PORT` in `config.env` are ignored there.
  To use a different port on the host, change the left side of
  `"2954:2954"` in `compose.yaml`.
- **Beszel on the same machine.** `127.0.0.1` inside a container means
  the container itself, not the host. If `BESZEL_URL` points at
  `127.0.0.1` or `localhost`, change it to the host's LAN IP, or to
  `http://host.docker.internal:8090` (already mapped in
  `compose.yaml`). That address doesn't work outside Docker, so use
  the LAN IP if you want one `config.env` for both ways of running.
- **Time.** The host's `/etc/localtime` is mounted read-only, so a
  blank `TIMEZONE` still follows the host's local time.
- **Updating `motd.txt` and `nas_disk.txt`.** Scripts on the host keep
  writing to the same files; the container reads them on each request.

Updating after a `git pull`:

```bash
docker compose up -d --build
```

## Configuration reference

All settings live in `config.env`, read once at startup (changes need
a restart, since nothing here is hot-reloaded).

Two environment variables, set by the Docker image, change where these
settings come from. You don't need either for a normal install.

| Variable | Description |
|---|---|
| `STARTPAGE_DATA_DIR` | Folder to read `config.env` from, and to resolve its relative paths against. Defaults to the script's own folder. |
| `STARTPAGE_HOST` / `STARTPAGE_PORT` | When set, these replace `HOST` and `PORT` from `config.env`. |

| Setting | Default | Description |
|---|---|---|
| `HOST` | `0.0.0.0` | Bind address for the dashboard's own server. `0.0.0.0` makes it reachable from other devices on your LAN. |
| `PORT` | `2954` | Port for the dashboard's own server. |
| `DASHBOARD_NAME` | (none) | Name used in the automatic "Good afternoon, `<name>`" greeting. |
| `MOTD_PATH` | `motd.txt` | Path to the greeting file. `serve_dashboard` only reads it. Something else (a cron job, a script) is expected to write it. |
| `SERVICES_PATH` | `services.json` | Path to the sections/services file that "Manage services" reads and writes. Created automatically on first run. |
| `BESZEL_URL` | `http://127.0.0.1:8090` | Base URL of your Beszel hub, no trailing slash. |
| `BESZEL_EMAIL` | (none) | Login for a Beszel user. A read-only user is recommended. |
| `BESZEL_PASSWORD` | (none) | Password for the Beszel user above. |
| `DASHBOARD_SERVERS` | (none) | Comma-separated Beszel system names to show in the sidebar, in display order. Must match Beszel's names exactly. |
| `VAULT_SYSTEM_NAME` | (none) | Label shown above the storage gauge (e.g. "HassiVault storage"). Leave blank to just show "Storage". Purely cosmetic, it doesn't need to match a Beszel system. |
| `STATUS_PATH` | `status.json` | Path to the optional [status list](#status-list-optional) definition. No file = no list. Only read, never written. |
| `NAS_DISK_PATH` | `nas_disk.txt` | Path to the plain-text `<used>/<total>` (GB) file behind the storage gauge. Gauge is hidden if the file is missing or unparsable. `serve_dashboard` only reads it. Something else (a cron job, a script) is expected to write it. |
| `CLOCK_FORMAT` | `auto` | `auto` follows the browser's locale; `12` or `24` forces that format. |
| `TIMEZONE` | (none) | IANA zone name (e.g. `Europe/Helsinki`) for the clock and greeting. Leave blank to use the server's local system time. |

## Managing services and sections

Open **Manage services** from the gear icon. From there you can:

- **Add a section:** give it a name and an icon, and choose whether
  it goes to the top or bottom of the dashboard. Like services, a
  section has an on/off toggle, both in the editor and as a switch
  next to its name in the list, so you can hide an entire section
  (and everything in it) without deleting anything.
- **Add a service:** name, address (the URL the tile opens), an icon
  (search the full icon library), an optional custom highlight color,
  which section it belongs to, and whether it's active. Inactive
  services stay in the list here but are hidden from the dashboard,
  which is handy for services you're not ready to show yet.
- **Highlight color:** by default, each service's icon color is
  picked automatically and stays stable across reloads. Pick a color
  in the service editor to override it, or click "Use automatic" to
  revert.
- **Reorder:** drag a service by its handle to move it within its
  section; use the up/down arrows next to a section's name to
  reorder sections.
- **Edit or delete:** use the pencil and trash icons on any row or
  section. Deleting a section also deletes the services inside it
  (you'll be asked to confirm).

Every action saves immediately to `services.json`. There's no
separate "save" step, and no login is required (this is meant for a
trusted LAN only, same as the rest of the dashboard).

## The greeting (`motd.txt`)

`motd.txt` supports two formats:

- **One line:** shown as the message under the automatic "Good
  morning/afternoon/evening, `<DASHBOARD_NAME>`" heading.
- **Two (or more) lines:** the first line replaces the heading
  entirely (shown verbatim), and every line after it is joined
  together as the message underneath. Use this if a script should
  write a fully custom heading instead of the automatic one.

An empty or missing `motd.txt` falls back to the automatic heading
with no message, same as a fresh install. `serve_dashboard` only
*reads* this file. Writing it (by hand, or from a script/cron job)
is up to you.

## Storage gauge (optional)

The sidebar's storage gauge reads a plain text file (`NAS_DISK_PATH`,
`nas_disk.txt` by default) containing a single line like:

```
50/257
```

That's `<used>/<total>`, in GB. Keeping it up to date is up to you, whether by a
cron job, a small script on your NAS, or whatever's convenient;
`serve_dashboard` only ever reads it. If the file is missing or
doesn't parse, the gauge is simply hidden and the rest of the
dashboard is unaffected. `VAULT_SYSTEM_NAME` is just the label shown
above the gauge and doesn't need to match a Beszel system name.

## Status list (optional)

The sidebar can show a **Status** list under your servers: one line per
check, `name ........ ●`, with a green / amber / red dot. Problems sort
to the top of each group, the rest is alphabetical, and hovering a line
shows its detail ("Up 3 days", the time of the last backup...). The list
scrolls when there are more lines than fit, and clicking the heading
collapses it to just the summary (remembered per browser). It's off until you create
`status.json` (or whatever `STATUS_PATH` points to):

```sh
cp status.json.example status.json
nano status.json
```

The file defines groups of checks (each group gets a small heading in the
list when there is more than one). Each check becomes one or more lines.

| `type` | What it checks | Options |
|---|---|---|
| `file_age` | Age of the newest file under `path` (or of `path` itself) | `pattern` (glob, default `*`), `warn_hours`, `bad_hours` |
| `command` | Runs a program: exit code 0 = OK, 1 = warning, anything else = problem; the first line of output is shown | `command` (list or string), `timeout` (seconds, default 20) |
| `http` | GET request returns the expected status | `url`, `expect` (default 200), `timeout` (default 5) |
| `docker` | One line per container from `docker ps -a`: unhealthy / restarting / stopped = problem, starting or exited cleanly = warning | `ignore` (container names) |
| `systemd` | One line per unit, OK when `systemctl is-active` says `active` | `units`: `"name.service"` or `{"name", "unit", "user": true}` |

Group options: `title`. Top level: `title` (the list's heading, default
"Status"), `refresh_seconds` (default 60, also the server-side cache
time), `sort_problems_first` (default `true`, affects the API order).

`command` follows the Nagios plugin convention, so existing check scripts
work, and anything you can test in a few lines of shell can become a
check. Results are cached for `refresh_seconds`, so a busy page doesn't
re-run the checks on every load.

**Security:** `status.json` is only read from disk; nothing in the web UI
can change it. `command` checks run as the user the dashboard runs as, so
keep the file (and the scripts it points to) writable only by you.

**Docker install:** `docker` and `systemd` checks need the host's tools,
which aren't inside the dashboard container. `file_age` (with the folder
mounted into the container), `http` and `command` checks work there.

## Clock

`CLOCK_FORMAT` controls the sidebar clock:

- `auto` (default): follows the browser's own locale.
- `12` or `24`: forces that format regardless of locale.

`TIMEZONE` (an IANA zone name like `Europe/Helsinki`) controls what
time the clock and the greeting are calculated in. Leave it blank
to use the server's own local system time.

## API reference

`serve_dashboard` exposes a small JSON API, used by the dashboard and
management pages (and available for your own scripts/automations):

| Method | Path | Description |
|---|---|---|
| `GET` | `/api/motd` | `{"name", "greeting", "header", "message", "clock_format", "timezone"}` |
| `GET` | `/api/stats` | `{"servers": [...], "vault": {...}\|null}`. Live Beszel stats, cached 10s. `vault` comes from `NAS_DISK_PATH`, not Beszel. |
| `GET` | `/api/health` | `{"enabled": false}` without a status file, otherwise `{"enabled": true, "title", "refresh_seconds", "groups": [{"title", "items": [{"name", "state", "detail"}]}]}`. `state` is `ok`, `warn` or `bad`. Cached for `refresh_seconds`. |
| `GET` | `/api/config` | `{"sections": [...]}`, the full dashboard layout. |
| `POST` | `/api/sections` | Create a section. |
| `PATCH` | `/api/sections/<id>` | Rename / re-icon / reorder / toggle a section. |
| `DELETE` | `/api/sections/<id>` | Delete a section and its services. |
| `POST` | `/api/services` | Create a service. |
| `PATCH` | `/api/services/<id>` | Edit / move / toggle a service. |
| `DELETE` | `/api/services/<id>` | Delete a service. |
| `POST` | `/api/reorder/sections` | `{"order": [id, ...]}` |
| `POST` | `/api/reorder/services` | `{"section_id": id, "order": [id, ...]}` |

No authentication is required or supported. Treat this the same way
you'd treat any other unauthenticated LAN-only service.

## Project structure

```
startpage-dashboard/
├── serve_dashboard        # the web server (Python 3, standard library only)
├── config.env.example     # copy to config.env and fill in your values
├── motd.txt               # the greeting shown at the top of the dashboard
├── nas_disk.txt.example   # copy to nas_disk.txt and keep it updated
├── services.json          # your sections/services (created automatically)
├── status.json.example    # optional status list checks; copy to status.json
├── Dockerfile             # container image
├── compose.yaml           # runs the container on port 2954
└── static/                # front end (HTML/CSS/JS) + bundled icon library
```

- `serve_dashboard`: the whole backend: HTTP server, config loading,
  Beszel polling, and the JSON API above.
- `config.env.example`: copy to `config.env`; see the
  [configuration reference](#configuration-reference).
- `motd.txt`: the greeting file; see [above](#the-greeting-motdtxt).
  `serve_dashboard` only reads it.
- `nas_disk.txt.example`: copy to `nas_disk.txt` (or wherever
  `NAS_DISK_PATH` points); see [Storage gauge](#storage-gauge).
- `status.json.example`: copy to `status.json` to turn on the
  [status list](#status-list-optional).
- `services.json`: your sections and services, created automatically
  on first run with example services so the dashboard isn't empty.
  This is what "Manage services" reads and writes; plain JSON if you
  ever want to edit it directly.
- `Dockerfile`, `compose.yaml`: see [Running with Docker](#running-with-docker).
- `static/`: the dashboard's front end and the bundled icon library
  (Material Design Icons, with a small legacy fallback set so icons
  chosen before this pack was added never go blank). Nothing here
  needs editing for normal use.

## Troubleshooting

- **A server shows "down" with no stats:** check that its name in
  `DASHBOARD_SERVERS` exactly matches its name in Beszel, and that
  Beszel is reachable at `BESZEL_URL` from this machine.
- **Storage gauge is missing:** check that the file at
  `NAS_DISK_PATH` (`nas_disk.txt` by default) exists next to
  `serve_dashboard` and contains a line like `50/257`.
- **Port already in use:** another process is already using the
  configured port; stop it or change `PORT` in `config.env`.
- **Changes made in "Manage services" don't show up:** the dashboard
  re-checks for changes every 30 seconds; a full page reload also
  picks them up immediately.
- **Icons look broken after an update:** clear your browser's HTTP
  cache (not just cookies/site data): in Chrome,
  `chrome://settings/clearBrowserData` → check only "Cached images
  and files" → Clear data, then reload.
