# Lab 0: Setup and Orientation

In this lab you run your first containers and learn to find answers with `--help` instead of searching the web. Along the way you will see which kernel a container really runs on, and how much of your machine it can reach.

Do the module README first, and make sure `verify.sh` passes before you start.

## Contents

- [Your first container](#your-first-container)
- [A container that stays behind](#a-container-that-stays-behind)
- [Which kernel?](#which-kernel)
- [What a container can read](#what-a-container-can-read)
- [Getting help](#getting-help)

---

## Your first container

```bash
docker run alpine echo "Hello from a container"
```

Docker created a new container from the image `alpine` (a very small Linux system), ran `echo` inside it, and the container exited when `echo` finished. Everything after the image name is the command to run inside the container.

You never downloaded `alpine`, yet the command worked. Look at the output above your message: where did the image come from?

Now find the image on your machine. Which command lists images? Start with `docker --help` and work your way down, see [Getting help](#getting-help).

Run the same `docker run` command again. Does Docker download the image this time? What does that tell you about where Docker looks for an image first?

The answers are in [answers.md](answers.md#your-first-container).

---

## A container that stays behind

List the containers on your machine:

```bash
docker container ls
```

Are your `alpine` containers in the list? Now add `-a`, which also shows containers that are not running:

```bash
docker container ls -a
```

What does the `STATUS` column say for your `alpine` containers? How many are there, and why does Docker keep a container after its command has finished?

Remove your `alpine` containers using their names or IDs from the list, and leave any other containers alone. You can give `docker container rm` more than one at a time:

```bash
docker container rm <name or id> <name or id>
```

Removing containers by hand after every `docker run` gets tedious. Use `docker run --help` to find the flag that removes a container automatically when it exits. Run the `docker run` command from [Your first container](#your-first-container) again with that flag, then check `docker container ls -a`. What changed?

The answers are in [answers.md](answers.md#a-container-that-stays-behind).

---

## Which kernel?

The [module README](README.md#why-mac-and-windows-need-docker-desktop) explains that containers need a Linux kernel. Here you can see which kernel your containers actually use.

> [!NOTE]
> From here on the labs use `--rm`, found in [A container that stays behind](#a-container-that-stays-behind), whenever a container is not needed afterwards.

`uname -a` prints information about the kernel it runs on. Run it inside a container:

```bash
docker run --rm alpine uname -a
```

Then run it directly on your own machine:

```bash
uname -a
```

Are the two kernels the same? Why, or why not?

The answer is in [answers.md](answers.md#which-kernel).

---

## What a container can read

`id` prints which user runs a command. Run it inside a container:

```bash
docker run --rm alpine id
```

Which user does the process inside the container run as?

The `-v` flag shares a folder from your machine with a container, so the container can read the files in it. It takes two paths separated by a colon, `-v /path/on/your/machine:/path/in/the/container`: first the folder on your machine, then where that folder shows up inside the container. Does being that user inside the container give it the same rights on your machine? Find out in the section for your platform.

### macOS

Docker Desktop runs your containers inside its Linux VM, and it shares some folders from your Mac with that VM, such as `/Users` and `/private`. `-v` can only share folders that are on that list. Try one that isn't:

```bash
docker run --rm -v /Applications:/host-apps alpine ls /host-apps
```

What does Docker say? Why does Docker Desktop need a list of shared folders at all?

`/etc/sudoers` controls who may use `sudo`, and only root can read it. Try to read it as yourself:

```bash
head -n 1 /etc/sudoers
```

Now try the same from a container. On a Mac, `/etc` is a shortcut to `/private/etc`, so share that folder as `/host-etc`:

```bash
docker run --rm -v /private/etc:/host-etc alpine head -n 1 /host-etc/sudoers
```

The container runs as root. Could it read the file? Why, or why not?

Now share your home folder with a container and list what is in it, hidden files included:

```bash
docker run --rm -v "$HOME":/host-home alpine ls -a /host-home
```

Which of these files would you not want a container from an unknown image to read?

### Linux

In [Run Docker without `sudo`](README.md#run-docker-without-sudo) you added yourself to the `docker` group, so you can run Docker without `sudo`. That convenience has a side effect. If you skipped that step and have been typing `sudo docker`, add yourself to the group now, because this exercise depends on it.

`/etc/shadow` stores the password hashes of every user on your machine, so only root can read it. The commands below use `cut -d: -f1`, which prints only the user names, so no password hashes end up on your screen. Try to list the user names as yourself:

```bash
cut -d: -f1 /etc/shadow
```

Now try the same from a container, sharing your `/etc` as `/host-etc`:

```bash
docker run --rm -v /etc:/host-etc alpine cut -d: -f1 /host-etc/shadow
```

Could you read the file? Could the container? Why the difference, and what does that mean for who you add to the `docker` group?

The answers are in [answers.md](answers.md#what-a-container-can-read).

---

## Getting help

Stuck on a command? Start with `docker <command> --help`. The [Getting help](README.md#getting-help) section of the module README shows how to search it, and where the online reference is.

If Docker gives you an error, check [Troubleshooting](README.md#troubleshooting) in the README. It covers the most common setup problems.
