# Lab 1: Answers

Try the [lab](lab.md) first. Looking things up in `--help` and working them out is the point of the exercises, and the answers are much more useful once you have made an attempt.

## Contents

- [A web server in a container](#a-web-server-in-a-container)
- [Reading its logs](#reading-its-logs)
- [Inside a running container](#inside-a-running-container)
- [What a container sees](#what-a-container-sees)
- [What Docker knows about it](#what-docker-knows-about-it)

---

## A web server in a container

Without a flag, `docker run` keeps your terminal attached to the container. You see NGINX's output, and you can't type another command until the container stops. The `alpine` containers in Module 0 gave the terminal back because `echo` finished right away. A web server never finishes by itself.

`Ctrl+C` stopped NGINX, and with it the container, so the page no longer loads. Because of `--rm`, the container was removed as well, and `docker container ls -a` doesn't list it.

The flag is `-d` (`--detach`). It starts the container in the background and gives your terminal back right away, while the container keeps running:

```bash
docker run -d --name web -p 8080:80 nginx
```

The long line is the container's ID. `docker container ls` shows only its first 12 characters. The full ID, the short one and the name `web` all work in commands.

The command is `docker image inspect nginx`: `docker image --help` lists `inspect`. `Cmd` is `["nginx", "-g", "daemon off;"]`. It starts NGINX and tells it to stay in the foreground, so NGINX is the container's main process and the container keeps running for as long as NGINX does. Right above it you'll find `Entrypoint`, a setup script the image runs first, which then starts the command in `Cmd`.

In Module 0 you put `echo` after the image name. A command you give replaces the image's default command. With no command, the container runs the default.

---

## Reading its logs

Every time you reloaded the page, a new line was added at the end, such as:

```
172.17.0.1 - - [04/Dec/2026:16:16:12 +0000] "GET / HTTP/1.1" 200 896 "-" "Mozilla/5.0 ..."
```

That is NGINX's access log: who asked for which page, and the answer (`200` means OK). The address at the start is where the request came from, as the container sees it.

You will likely see `304` more often than `200`. It means the browser already had the page and NGINX told it nothing has changed. A `404` for `/favicon.ico` is the browser asking for an icon to show in the tab, which NGINX doesn't have.

The flag is `-f` (`--follow`): `docker logs -f web` keeps running and prints new lines as they arrive. `Ctrl+C` stops only `docker logs`. `web` keeps running: `docker logs` only reads what the container writes. It isn't part of the container.

---

## Inside a running container

`docker exec` runs a command inside a running container. `docker container --help` lists it as *Execute a command in a running container*:

```bash
docker exec web sed -i 's/Welcome to nginx/Hello from inside the container/' /usr/share/nginx/html/index.html
```

The flags are `-i` (`--interactive`), which keeps the input open so what you type reaches the shell, and `-t` (`--tty`), which gives the shell a terminal, so you get a prompt and readable output. You usually write them together:

```bash
docker exec -it web sh
```

Use `-it` when you want to type into a container. For a single command, like the `sed` one, you don't need them.

You will use both. When something is wrong and you don't know what yet, you open a shell with `-it` and look around. When you know exactly what to check, you run the one command, for example to read a config file, to check that the certificates are where the application expects them, or to collect output for an audit:

```bash
docker exec web cat /etc/nginx/nginx.conf
docker exec web ls -l /etc/ssl/certs
```

A single command also works in a script, where nobody is there to type.

Inside the container you are in Debian. `cat /etc/os-release` says so, even if your own machine runs Fedora, Ubuntu or macOS. The `nginx` image is built on Debian's files. `uname -a` still shows the same kernel you saw in [Which kernel?](../00-setup/answers.md#which-kernel): your own on Linux, Docker Desktop's VM kernel on macOS. The "operating system" in a container is only the files that came with its image, the programs and libraries a Debian system has. It doesn't run a Debian kernel of its own.

`web` is still running after `exit`. The shell was a second process that `docker exec` started next to NGINX. Leaving it ended only the shell. The container runs for as long as its main process, NGINX, does.

After `docker stop`, `docker container ls -a` lists `web` with a status such as `Exited (0) 5 seconds ago`. That is the `exited` state in the [container lifecycle](README.md#the-container-lifecycle): the container still exists, its main process doesn't run.

After `docker start`, your changed page is still there. `docker start` starts the same container again, with the same files, so nothing you changed in it is lost.

After `docker rm -f` and a new `docker run`, the NGINX welcome page is back. Your change was stored in the container's own space on top of the image, as the [module README](README.md#images-and-containers) describes, and removing the container removed that space with it. The image was never changed, so a new container from it starts with the original files.

That is how containers are meant to be used. You don't fix or change a running container, you replace it with a new one from the image. Nothing is lost, as long as everything the container needs comes from the image or from outside the container. So changing files in a running container, as you did with `sed`, is only a way to see this happen. To change what a container serves for real, you put the file in the image (Module 2), or share it from your machine with `-v` (Module 6).

---

## What a container sees

The hostname is the container's short ID, the same one `docker container ls` shows in the `CONTAINER ID` column. Docker gives every container a hostname of its own, and uses the ID unless you pick one.

`/run/nginx.pid` says `1`. Inside the container, NGINX is process 1: the container's list of processes starts with its main process, and none of the other processes on your machine are in it.

The command is `docker top web`. `docker container --help` lists `top` as *Display the running processes of a container*. It shows NGINX's main process (`nginx: master process`) and its worker processes, as your machine sees them. The main process has a much larger ID there, such as `49948`.

It is the same NGINX, numbered twice. The container numbers only its own processes, starting at 1. Your machine numbers all of its processes, and to your machine NGINX is just another one of them. On macOS, "your machine" here is Docker Desktop's Linux VM, where your containers run.

---

## What Docker knows about it

Status is under `State`, then `Status`, and says `running`. The start time is under `State`, then `StartedAt`. The port is under `NetworkSettings`, then `Ports`, where `80/tcp` maps to `HostPort` `8080`. You may have found it first under `HostConfig`, then `PortBindings`: that is the `-p 8080:80` you asked for, and `NetworkSettings` shows the mapping Docker actually set up. Both work as an answer. `docker port web` prints the same port mapping on its own.

```bash
docker inspect --format '{{.State.StartedAt}}' web
docker inspect --format '{{.Created}}' web
```

Before the restart, the two times are almost the same: you made `web` with `docker run` in [Inside a running container](lab.md#inside-a-running-container), and it started right away. After `docker restart`, only `StartedAt` has moved. `Created` is when `docker run` made the container, and it never changes. `StartedAt` is the last time the container started.
