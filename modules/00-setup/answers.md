# Lab 0: Answers

Try the [lab](lab.md) first. Reading `--help` and working things out is the point of the exercises, and the answers are much more useful once you have made an attempt.

## Contents

- [Your first container](#your-first-container)
- [A container that stays behind](#a-container-that-stays-behind)
- [Which kernel?](#which-kernel)
- [What a container can read](#what-a-container-can-read)

---

## Your first container

The first time, the output starts with `Unable to find image 'alpine:latest' locally` followed by lines about pulling from `library/alpine`. Docker did not have the image, so it downloaded it from Docker Hub before running your command.

To list your images, use `docker image ls`. You find it with `docker --help`, which lists `image` as a command, and then `docker image --help`, which lists `ls`. `docker images` is a shorter way to write the same thing. Images are stored on your machine, so `alpine` shows up there.

The second run printed only your message. Docker looks for the image on your machine first and only downloads what is missing.

How a short name like `alpine` maps to an image on Docker Hub, and what the `:latest` part means, is covered in Module 3.

---

## A container that stays behind

Without `-a` your `alpine` containers are not listed. With `-a` they show up with `Exited (0)` in the `STATUS` column, where `0` is the exit code of `echo` and means it succeeded. There are two, one for each time you ran `docker run` in [Your first container](lab.md#your-first-container).

A container only runs for as long as its command does. The `echo` command finished almost immediately, so the container exited by itself, but Docker does not delete a container when it exits. It keeps it, so you can still look at its logs and exit status.

`docker container ls` only shows running containers, and `-a` (`--all`) shows the exited ones as well. `docker ps` is a shorter way to write `docker container ls`, and you will see it often.

The flag is `--rm`. You can find it with `docker run --help | grep -i remove`. With `--rm` the container is deleted when it exits, so `docker container ls -a` shows no new container.

---

## Which kernel?

On macOS your Mac reports `Darwin`, its own kernel, while the container reports a Linux kernel whose version ends in `-linuxkit`. LinuxKit is what Docker builds Docker Desktop's small Linux VM with. The container runs inside that VM, so it sees the VM's kernel, not your Mac's.

On Linux both commands report the same kernel. Compare the version number (the field after the name, such as `6.x.y-…`). The lines still differ in other places: the second field is the hostname, which inside a container is the container ID, and Alpine ends the line with `Linux` where many distributions print `GNU/Linux`. Neither is about the kernel. A container is not a virtual machine with its own kernel. It is a process on your machine that uses your machine's kernel.

---

## What a container can read

`id` prints `uid=0(root)`, so the process inside the container runs as root. User ID 0 is root on every Linux system. Whether that root can do anything on your machine depends on how your files reach the container, and that differs between macOS and Linux.

A shared folder can be changed from inside the container, not only read. Add `:ro` (read-only) at the end, as in `-v /path/on/your/machine:/path/in/the/container:ro`, and the container can read the files but not change them. It can still read everything in the folder, so be careful what you share.

### macOS

Sharing `/Applications` fails with `mounts denied`, and the error points you to Docker Desktop's file sharing settings. Your containers run inside Docker Desktop's Linux VM, not on your Mac, so they can't see any of your Mac's files unless Docker Desktop passes them into the VM. The list of shared folders decides which ones it passes. That is the boundary the [module README](README.md#why-mac-and-windows-need-docker-desktop) describes. Linux has no VM and no such list, so the daemon can share any folder on the machine, as the [Linux answer](#linux) shows.

Both `head` commands fail with `Permission denied`, while listing your home folder works. Docker Desktop reads the files you share from your Mac with your own permissions, not root's. The process inside the container is root in the VM, but on your Mac it can only do what your user can do. You cannot read `sudoers` yourself, so neither can the container.

If macOS asked whether Docker may access a folder, that is another layer on top of the shared-folder list: macOS itself decides whether Docker may open that folder.

Your own permissions still reach a lot. Everything in your home folder belongs to you, so a container you share it with can read it, and change it. Files and folders like `.ssh` (your SSH keys), `.aws` or `.kube` (cloud and cluster credentials) and `.zsh_history` are exactly what you would not want an unknown image to read. Share only the folder a container needs, never your whole home folder.

### Linux

The Docker daemon runs as root. With `-v /etc:/host-etc` you asked the daemon to share your `/etc` with the container, and because it runs as root, it can. The process inside the container runs as root too. File permissions don't stop root, so the container can read `/etc/shadow` even though you can't.

You never needed `sudo` for any of this. Being in the `docker` group lets you start containers, and starting containers lets you do anything root can do on the machine. Only add users to the `docker` group that you would trust with root. Module 11 shows how to run Docker without handing this out.
