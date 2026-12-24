# Module 1: Why Containers?

In Module 0 you got Docker running and started your first containers. In this module you look at what a container actually is and how to work with one while it runs.

## Contents

- [Why containers?](#why-containers)
- [Images and containers](#images-and-containers)
- [The container lifecycle](#the-container-lifecycle)
- [Looking into a running container](#looking-into-a-running-container)
- [What a container really is](#what-a-container-really-is)
- [Getting help](#getting-help)
- [Troubleshooting](#troubleshooting)

---

## Why containers?

An application never runs on its own. It needs a language runtime, maybe a set of libraries, or some configuration files, and often a few system tools, many maybes, I know. Over time you've installed all of these on your machine while developing, so the application works on your machine. On a colleague's laptop or on a server, the language versions could be off or missing, which leads to the classic "works on my machine" problem.

You could sync it by installing the same versions and tools on your machine, every coworker's machine and every server, but I don't think your coworkers would be too happy with you dictating what to install on their machine.

For a long time the answer was to give each application its own virtual machine. That gives every application the same setup wherever it runs, but every VM is a whole computer to install, update and pay for (using an Azure VM is mad expensive yo).

Containers solve this in a lighter way. The application is packaged together with everything it needs, so it runs the same everywhere, and each application runs in its own container, so they don't get in each other's way and nobody has to install anything but Docker on their machine.

---

## Images and containers

When you ran `hello-world` in Module 0, it printed the steps Docker took:

```
 1. The Docker client contacted the Docker daemon.
 2. The Docker daemon pulled the "hello-world" image from the Docker Hub.
 3. The Docker daemon created a new container from that image which runs the
    executable that produces the output you are currently reading.
 4. The Docker daemon streamed that output to the Docker client, which sent it
    to your terminal.
```

This module is about steps 2 and 3.

An **image** is a read-only template. It holds the files the application needs, such as the program, its runtime and its libraries, inside a small Linux system. It also holds a default command, which runs when you start a container from the image without giving it a command of your own. Once an image is built it never changes, so if you want something different you build a new image.

A **container** is what you get when you start an image. Docker gives it its own space to write to on top of the image's files and runs one command in it, the container's **main process**. That is the command you type after the image name, such as `echo` in `docker run alpine echo "Hello from a container"` from Module 0. If you don't type one, it's the image's default command. The image itself stays read-only, so you can start as many containers from it as you like, as you did with `alpine` in Module 0, and none of them touch each other.

---

## The container lifecycle

A container runs for as long as its main process does. When that process ends, the container stops. Here are its states and the commands that move it between them:

```
            docker run
  image ───────────────────►  running
                               │   ▲
      docker stop, or the main │   │ docker start
      process ends by itself   ▼   │
                              exited
                                │
                      docker rm │
                                ▼
                             removed
```

- `docker run` creates a new container from an image and starts it. Every `docker run` gives you a new container, even with the same image and command.
- `docker stop` asks the main process to shut down. A container also ends up in `exited` when its main process finishes by itself, as the `echo` containers in Module 0 did.
- `docker start` starts an exited container again. It runs the same command as the first time, in the same container.
- `docker rm` removes an exited container. `docker rm -f` stops and removes a running one in one go.

An exited container stays on your machine until you remove it, as you saw in [A container that stays behind](../00-setup/lab.md#a-container-that-stays-behind). `docker container ls -a` shows every container and its state in the `STATUS` column.

---

## Looking into a running container

You'll use these three commands in the [lab](lab.md), once you have a container running. Here is what each one does:

A container usually runs in the background, out of sight. `docker logs` shows what its main process, the command the container started with, has printed, both its normal output (*stdout*) and its errors (*stderr*). Docker keeps that output, so you can read it whenever you want:

```bash
docker logs <container>
```

To run something inside a container that is already running, use `docker exec`. It starts another command next to the main process, which is how you check a file or open a shell in there:

```bash
docker exec <container> cat /etc/os-release
```

And when you want to know how Docker itself sees a container, `docker inspect` prints everything it knows about it as JSON, from its state to its network settings. It's a lot of output, and the lab shows you how to pick out the parts you need.

```bash
docker inspect <container>
```

---

## What a container really is

Module 0 called a container a normal process with walls around it. The walls decide what the process can see. A container sees:

- its own list of processes, and none of the other processes on the machine
- its own network, with its own IP address
- its own hostname
- its own files, the ones from its image, instead of the host's

The process inside doesn't know anything exists outside its walls, but your machine sees it as just another process.

Every container on a machine shares the machine's kernel. A virtual machine has a kernel of its own, so the walls around a container are thinner than the walls around a VM. That is why the course keeps coming back to what a container can reach on your machine (unless AI has been able to do this too).

---

## Getting help

Most commands in this module belong to `docker container`, and its help lists them:

```bash
docker container --help
```

`docker run`, `docker stop`, `docker logs` and most of the others are short for `docker container run`, `docker container stop` and so on. `docker inspect` is the exception. It isn't short for `docker container inspect` and works on images too, while `docker image inspect` only looks at images. Add `--help` to any of them to see its flags.

`docker inspect` can print a single field instead of the whole JSON. `docker inspect --help` explains how, and <https://docs.docker.com/engine/cli/formatting/> has examples.

For how to search `--help` and where the online reference is, see [Getting help](../00-setup/README.md#getting-help) in Module 0.

---

## Troubleshooting

### `Conflict. The container name "/…" is already in use`

Container names are unique. A container with that name already exists, running or exited, and `docker container ls -a` shows it. If it is left over from a lab, remove it with `docker rm -f <name>`. If it is something else, leave it alone and pick another name for yours.

### `Bind for 0.0.0.0:8080 failed: port is already allocated`

You asked Docker to make a container reachable on a port of your machine (8080 in this example), and that port is already in use. It can be any program on your machine, often another container. If it is a container, `docker container ls` shows it in the `PORTS` column. Stop that program, or use a different port on your machine.

Docker created the new container before it found the problem, so the failed one is still there with the status `Created`, which means it was made but never started. Remove it before you try again, or the next attempt fails with the name conflict above.

---

## Next

Do the [lab](lab.md). Then continue to Module 2.
