# Lab 2: Answers

Try the [lab](lab.md) first. Looking things up in `--help` and working them out is the point of the exercises, and the answers are much more useful once you have made an attempt.

## Contents

- [Try the application first](#try-the-application-first)
- [Write the Dockerfile](#write-the-dockerfile)
- [Run it](#run-it)
- [What went into the image](#what-went-into-the-image)
- [Faster builds](#faster-builds)
- [Looking at the layers](#looking-at-the-layers)
- [Your image as a base image](#your-image-as-a-base-image)
- [Advanced: stopping a container](#advanced-stopping-a-container)
- [The finished Dockerfile](#the-finished-dockerfile)
- [Bonus: copy everything](#bonus-copy-everything)

---

## Try the application first

The application prints `Notes API listening on port 3000`, so it's at <http://localhost:3000>, and the notes are at <http://localhost:3000/notes>.

`npm ci` added the folder `node_modules`, with Express and everything else the application needs.

---

## Write the Dockerfile

```dockerfile
FROM node:26-alpine
WORKDIR /app
COPY . .
RUN npm ci
CMD ["node", "src/server.ts"]
```

Installing the packages is `RUN`: it happens once, while the image is built, and its result, `node_modules`, is saved in the image. Starting the application is `CMD`: it runs every time a container starts.

With `RUN node src/server.ts` the application would start during the build. It's a server, so it keeps running and waits for requests, and the build never gets past that step. If you try it, stop the build with `Ctrl+C`.

The other way around doesn't work either. Docker only uses the last `CMD` in a Dockerfile, so with `CMD ["npm", "ci"]` before the one that starts the application, `npm ci` would never run. The application might still start, but only because `COPY . .` copied the `node_modules` from your machine. If a colleague builds the same image without running `npm ci` first, it crashes because Express is missing.

```bash
docker build -t notes-api .
```

---

## Run it

The page doesn't load. Depending on your browser it says the connection was reset or that the page is empty.

`docker logs api` shows a single line:

```
Notes API listening on port 3000
```

Reloading the page adds nothing. The application prints a line such as `GET /` for every request, so none of your requests reached it. `-p 8080:80` sends port 8080 on your machine to port 80 in the container, and nothing listens on port 80 in there. The application listens on 3000, the same as on your own machine. The container port in `-p` has to be the port the application listens on, and the application's own startup line is the quickest way to find it.

The fix on the command line:

```bash
docker rm -f api
docker run -d --name api -p 8080:3000 notes-api
```

The fix in the Dockerfile: `src/server.ts` reads its port from the environment variable `PORT` and uses 3000 only when `PORT` isn't set. Set it with `ENV`, before `CMD`:

```dockerfile
ENV PORT=80
```

After you build again, the startup line says port 80, and `-p 8080:80` works.

Either fix works. What matters is that the two sides agree: the port the application listens on, and the container port in `-p`.

`docker exec` runs `env` inside the container, the same way you ran commands inside `web` in Lab 1:

```bash
docker exec api env
```

```
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
HOSTNAME=3f2a9c1b7d4e
NODE_VERSION=26.14.0
PORT=80
HOME=/root
```

`PORT=80` is the one you set. `NODE_VERSION` comes from the base image: the Dockerfile of `node:26-alpine` sets it with `ENV`, and your image gets it along with the files. `PATH`, the folders the system looks for programs in, comes from there too. Docker sets `HOSTNAME`, which is the container's ID, and `HOME`, the home folder of the user the container runs as.

`docker exec` runs a command as the same user as the application, unless you tell it otherwise:

```bash
docker exec api id
docker exec api head -n 1 /etc/shadow
```

`id` says `uid=0(root)`, and `head` prints the first line of the file, so yes, it can. `WORKDIR` decides where the application starts, not what it can reach. The file holds the password hashes of the system's users, and only root can read it. This is the container's own `/etc/shadow`, not the one on your machine. Still, someone who breaks into the application gets to read and change everything in the container, because the application runs as root. It doesn't need to: Module 4 gives it a user of its own.

---

## What went into the image

Yes, `.env` is in the image. Run `cat .env` instead of the image's default command, and it prints the password:

```bash
docker run --rm notes-api cat .env
```

`docker run --rm notes-api ls -a` shows the file next to the rest of the application. Without `-a`, `ls` leaves out files that start with a dot.

`docker exec api cat .env` says `No such file or directory`, but that doesn't mean the password is safe. The `api` container was started from the image you had before you created `.env`. Building a new image doesn't change containers that already exist, so to see what is in the new image you need a new container, which is what `docker run` gives you.

`COPY . .` copies everything in the build context, and Docker doesn't read `.gitignore`. Anyone who gets the image can read the password, the same way you just did. Once you push an image to a registry (Module 3), that is everyone who can pull it.

A `RUN rm .env` later in the Dockerfile wouldn't fix it. The file would be gone from the last layer, but it would still be in the layer `COPY . .` made, and the layers are part of the image. A file that shouldn't be in the image must never be copied in the first place.

Create a `.dockerignore` next to the Dockerfile, with one line in it:

```
.env
```

After the next build, `ls -a` no longer shows `.env`. The build matters: an image never changes once it's built, so the old one still has the password in it.

`docker image inspect notes-api` has `PORT=80` in `Config`, then `Env`. `docker history notes-api` shows it too, as `ENV PORT=80`. Everything you set with `ENV` is saved in the image's settings, readable by anyone who has the image, the same as a copied file. The same goes for build arguments (`ARG`), which show up in `docker history`. So a password never goes in `ENV` or `ARG`. It is handed to the container when it starts, and Module 6 shows how.

---

## Faster builds

You changed a file in the build context, so `COPY . .` copied something new and couldn't use its cached layer. From then on, [every step after it runs again](README.md#layers-and-the-build-cache), including `npm ci`, even though its own input hadn't changed.

Copy the two files `npm ci` needs first, install, and copy the rest after:

```dockerfile
FROM node:26-alpine
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
ENV PORT=80
CMD ["node", "src/server.ts"]
```

Now a change in `src/` only reaches the second `COPY`. `COPY package.json package-lock.json ./` and `npm ci` stay `CACHED`, and only the cheap steps after it run again. Packages are installed again only when `package.json` or `package-lock.json` change, which is when it is needed. The rule: things that change rarely go first, things that change often go last.

---

## Looking at the layers

In `docker history notes-api`, your instructions are at the top, from `CMD ["node" "src/server.ts"]` down to `WORKDIR /app`, all made a few seconds or minutes ago. Below them are the layers of `node:26-alpine`, made days or weeks ago, ending with Alpine itself at the bottom. The biggest of your layers is `RUN npm ci`, around 12 MB: Express, the packages it needs, and the TypeScript types for your editor. Most of the image's size comes from `node:26-alpine`: the layer that installs Node.js alone is over 170 MB.

`CMD`, `ENV` and `WORKDIR` are `0B`. `CMD` and `ENV` only change the image's settings and add no files. `WORKDIR` is a setting too, and all it adds is the empty folder `/app`. `COPY` and `RUN` are the ones that add files here, so they are where an image gets its size.

The `COPY . .` layer is around 7 MB, because it copied `node_modules`, the folder `npm ci` made on your machine. The image doesn't need it, since `RUN npm ci` already installs the packages. Add it to `.dockerignore`:

```
.env
node_modules
```

After the next build the layer is down to around 60 kB. There is still a `node_modules` in the image, the one `RUN npm ci` made. For `notes-api` it's a small difference, but in a big project `node_modules` can be hundreds of megabytes, and Docker has to send all of it to the daemon and copy it into the image.

`Dockerfile`, `.dockerignore` and `.gitignore` are in the image too. They are small and do no harm, but the application doesn't use them, so you can add them to `.dockerignore` as well.

---

## Your image as a base image

`notes-api` has no `curl`. `node:26-alpine` doesn't include it, and you never installed it:

```
OCI runtime exec failed: exec failed: unable to start container process: exec: "curl": executable file not found in $PATH
```

You can install it in the running container with `docker exec api apk add curl`, and then the command works. It only lasts until you replace the container, though, the same as the NGINX welcome page you changed in Lab 1. To have `curl` in every container, it has to be in an image.

The Dockerfile in `debug`:

```dockerfile
FROM notes-api
RUN apk add --no-cache curl
```

```bash
docker build -t notes-api-debug .
```

`FROM` takes any image, including one you built yourself. Docker finds `notes-api` on your machine, so there is nothing to download.

<http://localhost:8080> answers, and `docker logs api` says `Notes API listening on port 80`. `notes-api-debug` gets everything `notes-api` has: its files, and its settings `WORKDIR /app`, `ENV PORT=80` and `CMD`. An image gets all of its base image's settings, not only `CMD`, unless its own Dockerfile changes them. The `docker exec` command now prints the notes as JSON.

In `docker history notes-api-debug`, your new Dockerfile made only the top layer, `RUN apk add --no-cache curl`, around 5 MB. Below it are the layers of `notes-api`, from `CMD ["node" "src/server.ts"]` down to `WORKDIR /app`, and below those the layers of `node:26-alpine`. A base image can have a base image of its own, and the layers stack all the way down. The `notes-api` layers aren't stored twice: both images use the same ones.

You get the old message. `notes-api-debug` was built on top of the `notes-api` that existed then, and those layers are part of it. Building `notes-api` again makes a new image and moves the name `notes-api` to it, but an image built on the old one keeps the old layers. To get the new message, build `notes-api-debug` again, then remove the `api` container and run it again. Until you do, the old container keeps running from the old image. In this build `RUN apk add` doesn't say `CACHED`: the step before it, `FROM`, changed.

The same goes for every base image you use. When `node:26-alpine` gets a security fix, your images only get it when you build them again. Module 3 shows how to pin exactly which base image you build from.

---

## Advanced: stopping a container

`docker stop sleeper` and `docker stop api` both took about 10 seconds. `docker container ls -a` shows `Exited (137)` for both.

`docker stop --help` says `-t, --timeout`: *Seconds to wait before killing the container*. `docker stop` sends the stop signal, which is `SIGTERM` unless the image says otherwise, and waits up to 10 seconds for the main process to end. If it is still running after that, Docker kills it with `SIGKILL`, a signal no process can ignore. That is what happened to both containers. Neither of them stopped when asked.

Exit code 137 means that. When a process is killed by a signal, its exit code is 128 plus the signal's number, and `SIGKILL` is signal 9: 128 + 9 = 137. When you see 137, the process didn't end by itself, something killed it.

`docker kill` kills a container right away (`docker container --help` lists it). It sends `SIGKILL` without waiting, so `sleeper` gets exit code 137 again, immediately. `docker stop` ended with the same `SIGKILL`, it only waited 10 seconds first. Use `docker kill` when a container doesn't react to `docker stop`. It gives the application no chance to finish what it was doing.

`nginx` has `"StopSignal": "SIGQUIT"`. That is the signal NGINX uses to shut down gracefully: it finishes the requests it is answering and then exits, so `docker stop web` was over as soon as NGINX was done. `notes-api` has no `StopSignal`, so it gets the default, `SIGTERM`.

With the handler, `docker stop api` takes a fraction of a second. The logs end with `SIGTERM received, shutting down`, and the exit code is 0. The handler stops the server from taking new connections, lets the open ones finish, and exits.

That is what shutting down gracefully means: the application finishes what it has started before it exits. You want that because a killed application gets no chance to:

- **Answer the requests it is working on.** Someone who is waiting for a reply gets an error instead.
- **Finish what it is saving.** If it is killed between two steps that belong together, such as taking a payment and saving the order, only the first one has happened.
- **Clean up after itself**, such as closing its database connections.

It happens more often than you may think. Every time a container is replaced with a new version, the old one is stopped the same way `docker stop` does it. An application that ignores the signal makes every one of those stops take 10 seconds, and is then killed in the middle of whatever it was doing.

---

## The finished Dockerfile

```dockerfile
FROM node:26-alpine
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
ENV PORT=80
CMD ["node", "src/server.ts"]
```

With this `.dockerignore` next to it:

```
.env
node_modules
```

And the `SIGTERM` handler at the end of `src/server.ts`.

---

## Bonus: copy everything

You made the change yourself, by saving `first.txt`. The file is in the folder you build from, so on the next build `COPY . .` has something new to copy and can't use its cached layer. `date` comes after it, so it runs again too. With `COPY index.html .` that didn't happen, because `index.html` was the only file the step used.

`first.txt` is in the image because `COPY . .` copied it there, into the folder NGINX serves its pages from. Everything else in your folder is there too, so <http://localhost:8080/Dockerfile> works as well. On a real website, anyone could download those files.

One `.dockerignore` next to the Dockerfile in `hello-page` fixes both:

```
*.txt
Dockerfile
.dockerignore
```

The files are no longer part of the build context, so they don't end up in the image, and saving them doesn't change what `COPY . .` copies. Build and `diff` again, and the times are the same. Then replace the `hello` container, because the old one still runs the old image, and `first.txt` and `second.txt` no longer open in the browser. `built.txt` is still in the image: `RUN` makes it there during the build, so it never was in the build context. Docker still finds the Dockerfile when it's on the list, it only keeps `COPY` from copying it.

`COPY index.html .` would also fix it. When you only need a file or two, naming them is the simplest way to keep everything else out.
