# Lab 1: A Web Server in a Container

In this lab you run a web server in a container and keep it running through most of the lab while you look at it, from inside the container and from your machine.

Do the [module README](README.md) first.

## Contents

- [A web server in a container](#a-web-server-in-a-container)
- [Reading its logs](#reading-its-logs)
- [Inside a running container](#inside-a-running-container)
- [What a container sees](#what-a-container-sees)
- [What Docker knows about it](#what-docker-knows-about-it)
- [Getting help](#getting-help)

---

## A web server in a container

Start [NGINX](https://nginx.org/), a web server, in a container:

```bash
docker run --rm -p 8080:80 nginx
```

`-p 8080:80` makes port 80 inside the container reachable on port 8080 of your machine. Your machine's port comes first.

Open <http://localhost:8080> in your browser. You should see the NGINX welcome page.

Go back to your terminal. Can you type another command in it? Press `Ctrl+C` and reload the page in your browser. What happened to the container?

You want the web server to keep running while you use your terminal. How do you detach a container from the terminal? Look in `docker run --help`, then start NGINX again with that flag. Give it a name this time, so you can use `web` in commands instead of its ID. Running `docker container ls` every single time just to look up the ID gets annoying fast.

```bash
docker run <flag> --name web -p 8080:80 nginx
```

`docker run` printed one long line. What is it? Compare it with the `CONTAINER ID` column of `docker container ls`.

In Module 0 you gave `alpine` a command to run, `echo`. This time you gave `nginx` none, so the container runs the image's default command. How do you inspect an image? Start from `docker image --help`, the same way you found the command that lists images in [Lab 0](../00-setup/lab.md#your-first-container). Run it on `nginx` and look for `Cmd` in the output. What does the container run?

The answers are in [answers.md](answers.md#a-web-server-in-a-container).

---

## Reading its logs

```bash
docker logs web
```

Reload the page in your browser a few times, then run `docker logs web` again. What is new at the end?

Running `docker logs` after every reload gets old. How do you follow the logs, so new lines show up as they happen? Find the flag in `docker logs --help`, then reload the page and watch your terminal. Press `Ctrl+C` to get your terminal back. Is `web` still running?

The answers are in [answers.md](answers.md#reading-its-logs).

---

## Inside a running container

I'll give you a command that changes the welcome page. It replaces the text `Welcome to nginx` in the page's file:

```bash
sed -i 's/Welcome to nginx/Hello from inside the container/' /usr/share/nginx/html/index.html
```

But that file is inside the container, not on your machine. How do you get the command to run in there? You need to _execute_ it inside `web` somehow. Run it, then reload the page in your browser.

One command at a time gets slow when you want to look around. How do you open an interactive shell with a terminal (a TTY) inside the container? As usual, look in `docker exec --help`, then open `sh` inside `web`.

Which operating system are you in now?

Type `exit` to leave the shell. Is `web` still running? Why?

How about we stop `web` and look at it:

```bash
docker stop web
docker container ls -a
```

What does the `STATUS` column say for `web`? Where is that in the [container lifecycle](README.md#the-container-lifecycle)? Start it again, then reload the page:

```bash
docker start web
```

Is your changed page still there? Let's remove the container and run a new one from the same image, then reload the page:

```bash
docker rm -f web
docker run -d --name web -p 8080:80 nginx
```

Is your changed page still there? Where was your change stored, and what does that tell you about the image?

The answers are in [answers.md](answers.md#inside-a-running-container).

---

## What a container sees

The [module README](README.md#what-a-container-really-is) says a container has its own hostname and its own list of processes. NGINX writes the ID of its main process to `/run/nginx.pid`. Open a shell inside `web` again and run these:

```bash
hostname
cat /run/nginx.pid
```

Where have you seen that hostname before?

Type `exit`. How do you list the processes running in a container, as your machine sees them? Find the command in `docker container --help` and run it on `web`.

Which process ID does NGINX's main process have there? Why is it different from the one in `/run/nginx.pid`?

The answers are in [answers.md](answers.md#what-a-container-sees).

---

## What Docker knows about it

```bash
docker inspect web
```

Find these in the output:

- the container's status
- when it started
- which port on your machine leads to port 80 in the container

> [!NOTE]
> Docker shows times in UTC, which is what the `Z` at the end stands for. Depending on where you are, that can be an hour or more off from your clock.

`--format` picks out a single field. You write the path into the JSON with a dot before each field name:

```bash
docker inspect --format '{{.State.Status}}' web
```

The `{{ }}` marks the part Docker fills in with the field's value.

Print only the time `web` started. Then print `.Created`. Restart `web` and print both again. Which one changed, and why?

> [!TIP]
> Long JSON is easier to read with [jq](https://jqlang.org/download/), a small JSON tool. It isn't part of the course, but it is worth installing. `docker inspect web | jq` adds colors. `docker inspect` prints a list, even for one container, so `docker inspect web | jq '.[0].State'` picks the first item and shows only its `State`. `--format` handles the list for you.

That was the last exercise. Remove the container:

```bash
docker rm -f web
```

The answers are in [answers.md](answers.md#what-docker-knows-about-it).

---

## Getting help

Stuck on a command? Start with `docker <command> --help`. The [Getting help](README.md#getting-help) section of the module README lists where to look.

If Docker gives you an error, such as a name that is already in use or a port that is already allocated, check [Troubleshooting](README.md#troubleshooting) in the README.
