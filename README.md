# Dockerized Nginx web server

**Ambuj Mishra** · CodeAlpha DevOps · Task 4

![Docker](https://img.shields.io/badge/Docker-2496ED?logo=docker&logoColor=white)
![Nginx](https://img.shields.io/badge/Nginx-009639?logo=nginx&logoColor=white)
![Compose](https://img.shields.io/badge/Compose-8080%20%E2%86%92%2080-155e75)

I packaged a static website in an Nginx image, ran it with Docker, then moved the deployment to Docker Compose. I verified the site from two places. A request inside the Ubuntu VM returned HTTP 200, and a Windows browser loaded the page and its stylesheet through the VM’s private IP.

![Website rendered in the Windows browser](docs/screenshots/02-website-preview.webp)

## Run locally

You need Docker Engine, the Docker Compose plugin and a free port 8080. Run these commands from the repository root. Vagrant is optional.

```bash
docker compose config --quiet
docker compose up -d --build
docker compose ps
curl -I http://localhost:8080/
curl -fsS http://localhost:8080/ | grep -F 'Dockerized Web Server'
```

Look for `healthy` in the status column after the first successful probe, `HTTP/1.1 200 OK` in the headers and the page heading in the last command. The heading helps distinguish this page from the default Nginx welcome page.

Open [localhost:8080](http://localhost:8080/) on the Docker host. For my VirtualBox setup, I used `http://192.168.56.82:8080/` from Windows. Substitute your VM’s reachable address if it differs. Docker published port 8080 on all VM interfaces in this lab.

## Run without Compose

For a standalone test, first stop any Compose deployment of this project with `docker compose down`. Both approaches use the same container name and port.

```bash
docker build -t codealpha-webserver:v1.0.0 .
docker run -d --name codealpha-webserver -p 8080:80 codealpha-webserver:v1.0.0
docker ps
curl -I http://localhost:8080/
docker logs --tail 20 codealpha-webserver
```

When finished with the standalone test, release the name and port before returning to Compose.

```bash
docker stop codealpha-webserver
docker rm codealpha-webserver
```

## How it works

![Build and HTTP request paths through Windows, Ubuntu and Nginx](docs/architecture/deployment.svg)

- **Source files.** Vagrant shares the Windows folder `A:/CodeAlpha` at `/projects` in Ubuntu. I ran Docker commands in `/projects/CodeAlpha_DockerWebServer`.
- **Build.** The Dockerfile starts from `nginx:alpine` and copies `website/` to `/usr/share/nginx/html/`. After editing HTML or CSS, run `docker compose up -d --build` again. The running image contains a snapshot of the files.
- **Runtime.** The Compose service `webserver` runs the container `codealpha-webserver` on a project bridge network. Docker maps VM port 8080 to Nginx port 80.
- **Health.** The image runs a Wget probe against the container’s own HTTP endpoint every 30 seconds, with a 5-second timeout, a 5-second start period and three retries. The green badge in the HTML is static. Check Docker for live health.

## Deployment evidence

![Compose service healthy, bridge network listed and HTTP 200 response](docs/screenshots/10-compose-status.png)

The first build took 31.8 seconds. The later Compose build took 3.4 seconds and reported a cached copy step. The base image was already available locally. These timings describe two runs on my VM.

| Check | What I observed |
| --- | --- |
| [01 · Image build](docs/screenshots/01-docker-build.png) | Docker built and tagged `codealpha-webserver:v1.0.0`. |
| [02 · Browser](docs/screenshots/02-website-preview.webp) | Windows rendered the styled page at the private VM address. |
| [03 · Container](docs/screenshots/03-container-status.png) | The original container was healthy with port 8080 published. |
| [04 · Page content](docs/screenshots/04-curl-response.webp) | A GET request returned the custom HTML. |
| [05 · Response headers](docs/screenshots/05-http-response.webp) | Nginx 1.31.11 returned HTTP 200 and a content length of 969 bytes. |
| [06 · Resource snapshot](docs/screenshots/06-docker-stats.png) | Docker reported 3.379 MiB memory use and 0.00% CPU at sampling time. |
| [07 · Access logs](docs/screenshots/07-container-logs.png) | Wget probes and manual curl requests returned 200. |
| [08 · Lifecycle](docs/screenshots/08-container-lifecycle.png) | The manual container exited with code 0. Removing it left the image available. |
| [09 · Compose deployment](docs/screenshots/09-compose-deployment.png) | Compose built the image, created the bridge network and started the container. |
| [10 · Final checks](docs/screenshots/10-compose-status.png) | The Compose service was healthy and the VM received HTTP 200. |
| [11 · Compose logs](docs/screenshots/11-compose-logs.png) | Nginx started its workers, served health checks and validated cached browser files. |

## Reading the Compose logs

![Nginx worker startup, Wget checks, curl and Windows browser requests](docs/screenshots/11-compose-logs.png)

The Wget requests from `127.0.0.1` returned 200. The curl HEAD request also returned 200 with zero body bytes, as expected for HEAD. The Windows browser at `192.168.56.1` requested both `/` and `/style.css`. Nginx returned 304 for both, allowing the browser to reuse its cached files.

## Monitor and manage the service

```bash
docker compose logs --tail 20 webserver
docker inspect --format '{{.State.Health.Status}}' codealpha-webserver
docker stats --no-stream codealpha-webserver
```

For a planned interruption, use `docker compose stop` and `docker compose start`. Run `docker compose down` to remove the Compose container and project network when finished. The image remains available.

## Troubleshooting

| Symptom | First check | Action |
| --- | --- | --- |
| Container name or port already in use | Run `docker ps -a` and identify the owner. | When switching from my manual deployment, I stopped and removed only the old project container before starting Compose. |
| Old page still appears | Compare `website/index.html` with `curl -fsS http://localhost:8080/`. | Rebuild with `docker compose up -d --build` and refresh the browser. |
| VM responds but Windows cannot connect | Check `ip -br addr` and `docker compose ps`. | Use the reachable VM address and published port. Check the VirtualBox network adapter. |
| Docker reports unhealthy | Run `docker inspect --format '{{json .State.Health.Log}}' codealpha-webserver` and review the probe output. | Check the Nginx logs and run `docker compose exec webserver nginx -t`. The restart policy applies when the container exits. A failed health check alone does not restart it. |

## What I learned

The internal probe, the VM request and the Windows browser each test a different part of the deployment. If the probe passes but the browser fails, I can start by checking the published port and VM network before changing the application.

[GitHub profile](https://github.com/ambujmishra1997)
