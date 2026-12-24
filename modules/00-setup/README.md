# Module 0: Environment Setup

In this module you get Docker running on your machine and check that it works. First, a short look at what you're installing.

## Contents

- [What is Docker?](#what-is-docker)
- [Install on macOS](#install-on-macos)
- [Install on Linux](#install-on-linux)
- [Install on Windows](#install-on-windows)
- [Verify your installation](#verify-your-installation)
- [Getting help](#getting-help)
- [Troubleshooting](#troubleshooting)

---

## What is Docker?

Docker lets you package an application together with everything it needs, such as its language runtime, libraries and configuration, as an **image**, and run it as a **container**. The image is the package, and a container is one running copy of it. You can start many containers from the same image. Because the image carries everything the application needs, it runs the same way on your laptop, a colleague's laptop and a server.

A container is not a virtual machine. A virtual machine pretends to be a whole computer: it has its own operating system and a slice of memory and CPU reserved for it. A container is just a normal process running on your computer, with some walls put around it so that it only sees its own files, its own network and its own list of processes. It uses your computer's resources directly, the same way any other program does, which is why a container starts in a second and costs almost nothing while it sits idle.

### The client and the daemon

Docker is split into two programs. The **client** is the `docker` command you type in the terminal. The **daemon** runs in the background and does the actual work of running containers (*daemon* is just the word for a program that runs in the background). The client only sends your request to the daemon. If it can't reach the daemon, nothing works, which is why most setup problems in [Troubleshooting](#troubleshooting) are about that connection.

> [!NOTE]
> You will also see the daemon called the **server** or the **Docker Engine**. `docker version` says *Server*, and error messages say *daemon*.

### Why Mac and Windows need Docker Desktop

Containers depend on features that only the Linux kernel has. That leads to a difference you need to know about:

- **On Linux** there is nothing extra to do. Containers run straight on your machine, so you only install Docker Engine: the client and the daemon.
- **On macOS and Windows** the operating systems have kernels of their own, and neither includes a Linux kernel, so containers cannot run directly on them. Docker Desktop solves this by creating a small Linux virtual machine in the background and running the daemon and your containers inside it. The client still runs on your Mac and talks to the daemon in the VM. The VM is a boundary between your computer and the containers, and crossing it adds a small amount of overhead that you do not get on Linux.

```
Linux:    docker (client) ──► daemon ──► containers

Mac:      docker (client) ──► Docker Desktop's Linux VM [ daemon ──► containers ]
```

You never have to manage that VM. It is simply the reason you install Docker Desktop on a Mac or Windows machine, while a Linux machine only needs the Engine.

---

## Install on macOS

Follow the official guide: <https://docs.docker.com/desktop/setup/install/mac-install/>. It asks which chip your Mac has: pick **Apple silicon** if **Apple menu > About This Mac** shows an M-series chip, otherwise **Intel chip**. Docker Desktop asks you to sign in when it first starts. You can skip that, the course does not need an account.

When the install is done, open **Docker** (Docker Desktop) from Applications. Docker Desktop has to be running whenever you use Docker, so keep it open while you work through the course. Then continue with [Verify your installation](#verify-your-installation).

---

## Install on Linux

Install **Docker Engine from Docker's own repository**. The packages in your distribution's default repositories (`docker.io` on Debian/Ubuntu, `moby-engine` on Fedora) are often outdated and may lack the Compose and Buildx plugins that later modules use. If you already have Docker installed from your distribution's packages, the official guides below start with how to remove it.

Docker Desktop for Linux exists, but on Linux the Engine alone is the normal choice and what you will meet on servers and in CI. This course uses the Engine.

### Ubuntu / Debian

Follow the official guide: <https://docs.docker.com/engine/install/ubuntu/> (or <https://docs.docker.com/engine/install/debian/>). The page offers several ways to install. Use **Install using the `apt` repository**.

### Fedora

Follow the official guide: <https://docs.docker.com/engine/install/fedora/>. The page offers several ways to install. Use **Install using the rpm repository**.

### Start the daemon (all distributions)

> [!IMPORTANT]
> On Fedora the service is not started automatically after the install, so do not skip this step.

```bash
sudo systemctl enable --now docker
```

`enable` starts it at every boot, `--now` starts it right away.

### Run Docker without `sudo`

By default only root can talk to the Docker daemon, so every command needs `sudo`. The usual fix is to add yourself to the `docker` group:

```bash
sudo usermod -aG docker $USER
```

Then **log out and back in** so the new group takes effect. Opening a new terminal window is not enough. If Docker still says `permission denied` after you log back in, restart your computer.

---

## Install on Windows

Coming later.

---

## Verify your installation

> [!IMPORTANT]
> Open a new terminal window first. One that was already open during the install may not find everything Docker added.

From the root of this repository, run the check script:

```bash
./modules/00-setup/verify.sh
```

It runs the checks below. Read through them even if the script passes, so you know what each one tells you.

```bash
docker version
```

You should see two sections, **Client** and **Server**: the two programs from [The client and the daemon](#the-client-and-the-daemon).

If the *Server* section is missing or shows an error, the client works but cannot reach the server, most often because Docker is not running. See [Troubleshooting](#troubleshooting).

```bash
docker run --rm hello-world
```

This downloads (*pulls*, in Docker terms) a tiny image from Docker Hub (a public library of images), runs it and prints a message that explains, step by step, what just happened.

```bash
docker compose version
docker buildx version
```

These confirm that the Compose and Buildx plugins are installed. Compose runs several containers together, and Buildx is the builder behind `docker build`. A missing plugin is easier to fix now than later.

Not in the script, but worth running once:

```bash
docker info
```

Prints details about the daemon: number of containers and images, storage driver, OS, CPU architecture, and more.

---

## Getting help

You will never remember every flag. Learn where to look:

```bash
docker --help                    # all top-level commands
docker container --help          # all commands for containers
docker container run --help      # every flag for one command
```

`docker run` is short for `docker container run`. Both work, and you will see the short form most often.

Tips:

- Pipe into `grep` to find a flag: `docker run --help | grep -i network`.
- Online reference: <https://docs.docker.com/reference/cli/docker/>. It has the same content as `--help`, with examples.
- `docker <command> --help` always matches **your installed version**, so it is the most reliable source.

---

## Troubleshooting

### `docker: command not found`

The terminal cannot find the `docker` command.

- **macOS:** open Docker Desktop from Applications and leave it running. Then open a **new** terminal window, because one that was already open will not pick up the change. If it is still missing, run `command -v docker`. If it prints nothing, open Docker Desktop's **Settings > Advanced**, set **CLI tools installation** to **System**, and open a new terminal window.
- **Linux:** Docker is not installed, or the install did not finish. Go back to [Install on Linux](#install-on-linux).

### `failed to connect to the docker API at unix://…`

The client works but there is no daemon to talk to.

- **macOS:** Docker Desktop is not running. Open it from Applications and leave it running.
- **Linux:** `sudo systemctl status docker`. If it is inactive, `sudo systemctl enable --now docker`. If it failed, read the reason with `sudo journalctl -u docker --no-pager | tail -n 30`.
- **Either:** if you have more than one Docker installed, the client may be talking to the wrong one. A context tells the client which daemon to use. Check `docker context ls`, and if the active context (marked `*`) points somewhere unexpected, switch with `docker context use default` (Linux) or `docker context use desktop-linux` (Docker Desktop).

### `permission denied while trying to connect to the docker API at unix:///var/run/docker.sock`

The daemon is running, but your user may not use it. This is Linux only.

- Run `groups $USER`. If `docker` is missing, add yourself with `sudo usermod -aG docker $USER`, then log out and back in.
- If `groups $USER` lists `docker` but plain `groups` does not, you are in the group, but your terminal still runs in a session from before you were added. Log out and back in. If that does not help, restart your computer.

### `hello-world` fails to download

The daemon is running, but it cannot download the image from Docker Hub. Run `docker run --rm hello-world` yourself and read the error.

- **`toomanyrequests`:** Docker Hub limits how many images can be downloaded without an account, counted per network address. Shared office networks hit the limit often. Wait a while, try another network, or sign in with a free Docker Hub account using `docker login`, which raises the limit.
- **`docker-credential-desktop`: executable file not found (macOS):** your terminal was open before Docker Desktop was installed. Open a new terminal window and try again.
- **A timeout, or an error mentioning `dial tcp`:** Docker cannot reach the internet. If your network uses a proxy, Docker has to be told about it. On macOS, set it in Docker Desktop's **Settings** under **Proxies**. On Linux, follow <https://docs.docker.com/engine/daemon/proxy/>.

---

## Next

Do the [lab](lab.md). Then continue to Module 1.
