# MongoDB Schema Builder

A visual tool for designing MongoDB/Mongoose schemas with live code preview and export.

## Features

- **Model configuration** — set model name and generate Mongoose code on the fly
- **Field editor** — add fields with name, data type, and constraints (required, unique)
- **Data types** — String, Number, Boolean, Date, ObjectId, Array, Object
- **Enums** — define allowed values for String fields (comma-separated)
- **References** — set `ref` model for ObjectId fields
- **Arrays** — define item type for Array fields
- **Defaults** — set default values for fields
- **Live preview** — see generated Mongoose code in real time
- **Export** — copy to clipboard or download a `.js` model file

## Supported operating systems

| Platform | Docker required | Node.js fallback |
|----------|-----------------|------------------|
| Windows 10/11 | Docker Desktop | Yes (optional) |
| Linux (Ubuntu/Debian preferred) | Docker Engine | Yes (optional) |
| macOS | Docker Desktop | Yes (optional) |

## Prerequisites

The recommended way to run the app is **Docker** (Docker Desktop on Windows/macOS,
Docker Engine on Linux). This builds a production image with nginx serving the
static React application — no local Node.js installation is needed.

- **Windows**: install [Docker Desktop](https://www.docker.com/products/docker-desktop)
- **Linux**: install Docker Engine (Ubuntu/Debian)
- **macOS**: install [Docker Desktop](https://www.docker.com/products/docker-desktop/)

For the manual fallback you need Node.js 20+ and npm.

## Quick start

### Windows (PowerShell)

Open PowerShell in the project directory and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

### Linux / macOS (Bash)

```bash
bash scripts/install.sh
```

The installation script:

1. Checks whether Docker CLI, the Docker daemon and Docker Compose are available
2. Creates `.env` from `.env.example` if it does not already exist
3. Builds the Docker image
4. Starts the application via Docker Compose
5. Waits for the service to become healthy
6. Prints the URL where the application can be reached

After installation finishes, open:

```
http://localhost:8080
```

## Management scripts

All scripts are in `scripts/` and exist for both Windows (`.ps1`) and Linux/macOS (`.sh`).

| Script | Windows | Linux/macOS | Description |
|--------|---------|-------------|-------------|
| Install | `install.ps1` | `install.sh` | First-time setup: builds and starts |
| Start | `start.ps1` | `start.sh` | Start the running application |
| Stop | `stop.ps1` | `stop.sh` | Stop the application (preserves data) |
| Restart | `restart.ps1` | `restart.sh` | Restart the application |
| Logs | `logs.ps1` | `logs.sh` | View application logs |
| Status | `status.ps1` | `status.sh` | Check application health |
| Update | `update.ps1` | `update.sh` | Rebuild image and restart |

Windows PowerShell scripts require `-ExecutionPolicy Bypass` the first time
because they are not signed.

Example on Linux:
```bash
bash scripts/start.sh
bash scripts/stop.sh
bash scripts/logs.sh --follow
bash scripts/status.sh
bash scripts/update.sh --pull
```

Example on Windows:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\start.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\stop.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\logs.ps1 -Follow
powershell -ExecutionPolicy Bypass -File .\scripts\status.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\update.ps1 -Pull
```

On Linux you may need to make scripts executable before running them:

```bash
chmod +x scripts/*.sh
./scripts/install.sh
```

## Configuration & environment variables

Configuration lives in `.env`. Copy it from `.env.example` (installation scripts
do this automatically). An existing `.env` is **never** overwritten.

| Variable | Example | Description |
|----------|---------|-------------|
| `APP_PORT` | `8080` | Host port exposed by Docker Compose (maps to port 80 in the container) |
| `IMAGE_TAG` | `local` | Tag for the locally built Docker image |
| `COMPOSE_PROJECT_NAME` | `schema-builder` | Keeps container/network names stable |

Edit `.env`, then run `./scripts/restart.sh` (or `.\scripts\restart.ps1`) to
apply changes.

No passwords, API keys or secrets are required by this application — it is a
static frontend that generates Mongoose code locally in the browser.

## How the installation works

1. `Dockerfile` — multi-stage build: Node 20 installs dependencies and builds
   the React app with Vite; nginx:alpine serves the `dist/` directory on port 80.
2. `compose.yaml` — defines one service (`app`), builds the image, publishes
   `${APP_PORT}:80`, restarts unless stopped, and includes an nginx healthcheck
   on `http://127.0.0.1/`.
3. `.env` / `.env.example` — configuration values consumed by Docker Compose.

The image serves a static production build — there is no backend database to
run. MongoDB/Mongoose code is generated client-side by the application itself.

## Manual installation (fallback)

If you cannot use Docker:

```bash
# 1. Install dependencies
npm ci

# 2. Start the development server (http://localhost:5173)
npm run dev

# 3. Build for production
npm run build

# 4. Preview the production build (http://localhost:4173)
npm run preview
```

## Troubleshooting

### "Docker daemon is not running"

Start Docker Desktop (Windows/macOS) or Docker Engine (Linux), then re-run the
installation script.

- Linux: `sudo systemctl start docker`
- macOS: `open -a Docker`
- Windows: start Docker Desktop from the Start menu

### "Permission denied accessing the Docker daemon"

Add your user to the `docker` group and log out/back in:

```bash
sudo usermod -aG docker "$USER"
```

Then re-run the installation script.

### Port 8080 is already in use

Change `APP_PORT` in `.env` to a free port, then run:

```bash
./scripts/restart.sh
```

Or on Windows:
```powershell
.\scripts\restart.ps1
```

### Healthcheck stays "starting" or "unhealthy"

```bash
docker compose logs -f
```

Common causes: Docker Desktop not fully started, port conflict, or nginx unable
to bind. Check available ports and restart Docker Desktop if needed.

### Clean rebuild after source changes

```bash
./scripts/update.sh --pull
```

This rebuilds the Docker image from source and restarts the container.

### "Scripts not recognized" on Windows

Run PowerShell as a normal user (not Administrator) and use the full invocation:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

Security notes: installation scripts never run automatically when you clone the
repository, never overwrite an existing `.env` file, and never download or
execute unverified scripts.

## Project structure

```
src/
├── App.jsx           # Main app: state, fields list, model config, export actions
├── main.jsx          # React entry point
├── index.css         # Global styles + Tailwind directives
├── components/
│   └── FieldItem.jsx # Individual field editor row
└── utils/
    └── codeGenerator.js  # Mongoose code generation + syntax highlighting

scripts/
├── install.ps1 / install.sh   # automated setup (build + start)
├── start.ps1 / start.sh       # start the application
├── stop.ps1 / stop.sh         # stop the application
├── restart.ps1 / restart.sh   # restart the application
├── logs.ps1 / logs.sh         # follow logs
├── status.ps1 / status.sh     # check health
├── update.ps1 / update.sh     # rebuild + restart
└── lib.ps1 / lib.sh           # shared helpers

compose.yaml     # Docker Compose configuration
Dockerfile       # production image (Vite build + nginx)
.env.example     # configuration template
```

## Tech stack

- React (Vite)
- Tailwind CSS
- Lucide React (icons)
- JavaScript

## License

MIT