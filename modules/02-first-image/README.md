# Module 2: Building Your First Image

So far you have only run images other people built. In this module you build your own: you write a Dockerfile, build an image from it and run it.

> [!IMPORTANT]
> The lab starts with running the application on your own machine. Install [Node.js](https://nodejs.org/) 24 or later before you start the lab. `node --version` shows which version you have.

## Contents

- [Your first image](#your-first-image)
- [Dockerfile instructions](#dockerfile-instructions)
- [RUN and CMD](#run-and-cmd)
- [The build context](#the-build-context)
- [Layers and the build cache](#layers-and-the-build-cache)
- [Getting help](#getting-help)
- [Troubleshooting](#troubleshooting)

---

## Your first image

In Module 1 you changed NGINX's welcome page inside a running container, and the change was gone as soon as you replaced the container. To change what a container serves for real, you put the file in the image.

The folder [`hello-page`](hello-page) has two files. `index.html` is a small web page, and `Dockerfile` is the recipe for the image. Right now it has one line:

```dockerfile
FROM nginx
```

A **Dockerfile** is a list of instructions that Docker runs from top to bottom to make an image. `FROM` says which image to start from. This one starts from `nginx` and changes nothing.

From the repository's root folder, go into `hello-page` and build the image:

```bash
cd modules/02-first-image/hello-page
docker build -t hello-page .
```

`-t hello-page` gives the image a name, so you don't have to use its ID. The `.` at the end is the folder Docker builds from, here the folder you are in. [The build context](#the-build-context) explains why it matters.

When it's done, your image is listed next to the ones you pulled:

```bash
docker image ls
```

Run it the same way you ran `nginx` in Module 1:

```bash
docker run -d --name hello -p 8080:80 hello-page
```

Open <http://localhost:8080>. It's the NGINX welcome page: an image that only has `FROM nginx` is `nginx` under another name. Remove the container:

```bash
docker rm -f hello
```

Now put your page in the image. Add this line to the Dockerfile, under `FROM`:

```dockerfile
COPY index.html /usr/share/nginx/html/index.html
```

`COPY` copies `index.html` from your folder into the image, over the welcome page you changed in Module 1. Build again with the same `docker build` command. `docker build` prints a numbered step for each instruction, and this time there is one for `COPY`: `[2/2] COPY index.html /usr/share/nginx/html/index.html`.

Run the container again and open <http://localhost:8080>. You get your own page, and every container you start from `hello-page` serves it. Remove the container when you're done:

```bash
docker rm -f hello
```

---

## Dockerfile instructions

You used `FROM` and `COPY` in `hello-page`. The lab uses these and a few more. Each one goes on its own line, and the instruction is written in capitals by convention.

`FROM` picks the image you start from, the **base image**. `nginx` is the base image of `hello-page`. Every Dockerfile starts with `FROM`. You get all of the base image's files, and your instructions add to them.

`WORKDIR` sets the folder that the instructions after it work in, and creates it if it doesn't exist. A container from the image starts in that folder too:

```dockerfile
WORKDIR /app
```

Without it, your files end up in `/`, mixed in with the system's own. `WORKDIR` is only a starting point, though: it doesn't stop the application from reaching files outside that folder.

`COPY` copies files into the image. The first path is in the folder you build from, the second one is in the image. A relative path in the image, such as `.`, is relative to `WORKDIR`:

```dockerfile
COPY . .
```

This copies everything in the folder you build from into the `WORKDIR`. With `WORKDIR /app`, the file `src/server.ts` in your folder becomes `/app/src/server.ts` in the image.

`ENV` sets an environment variable. It is set during the rest of the build and in every container started from the image:

```dockerfile
ENV PORT=8000
```

Many applications read settings such as their port from environment variables, so you can change them without touching the code.

`RUN` and `CMD` both run commands, at very different times. They get a section of their own.

---

## RUN and CMD

`RUN` runs a command **while the image is built**. Whatever the command changes, such as installed packages or compiled files, is saved in the image:

```dockerfile
RUN apk add --no-cache curl
```

This runs Alpine's package manager once, during `docker build`, and `curl` is then part of the image. Starting a container doesn't run it again. `--no-cache` is an `apk` flag that keeps its package list out of the image.

`CMD` runs nothing during the build. It sets the image's default command: the container's main process when you don't give a command of your own, as you saw in [Images and containers](../01-why-containers/README.md#images-and-containers) in Module 1. This is the `CMD` from the `nginx` image, which you found in Lab 1:

```dockerfile
CMD ["nginx", "-g", "daemon off;"]
```

An image gets its base image's `CMD` unless its Dockerfile sets its own. `hello-page` has no `CMD`, so its containers start NGINX with this command.

`CMD` can be written in two ways:

```dockerfile
CMD ["node", "src/server.ts"]
CMD node src/server.ts
```

The first is the **exec form**: a JSON list in double quotes, with the program first and each argument as its own string. Docker starts the program directly. The second is the **shell form**: Docker starts a shell and hands it the line, as `/bin/sh -c "node src/server.ts"`. `RUN` takes both forms too.

Use the shell form for `RUN`, since build steps often need `&&` or `>`, which only work in a shell. Use the exec form for `CMD`. With the shell form, the shell can end up as the container's main process instead of your application, and then your application never gets the signal from `docker stop`.

---

## The build context

The `.` at the end of `docker build -t hello-page .` is the **build context**: the folder Docker builds the image from, subfolders included. `COPY` can only copy files that are in it.

The reason is where the build happens. It runs in the daemon, the program from [The client and the daemon](../00-setup/README.md#the-client-and-the-daemon) in Module 0, not in your terminal. The daemon doesn't look around your computer for files. It only gets what the `docker` client sends it, and the client only sends files from the build context.

You can't get out of the build context with `../` either. Docker ignores a `../` at the start of the path, so `COPY ../notes.txt .` looks for `notes.txt` in the build context itself, not in the folder above it.

To leave files out of the build context, list them in a file called `.dockerignore` in the folder you build from. Docker never sends them, so `COPY . .` can't copy them:

```
.git
*.log
```

Each line is a file or folder name, or a pattern such as `*.log`.

---

## Layers and the build cache

An image is made of **layers**. Each layer holds the files that one instruction added or changed, and the image is all of its layers stacked on top of each other, the base image's layers at the bottom.

Layers are shared. `hello-page` uses the same layers as `nginx`, so the NGINX files are stored only once, and your image adds only the layer `COPY` made.

`docker history` lists an image's layers, newest first, with the instruction that made each one and its size. It's the first place to look when an image is bigger than you expected:

```bash
docker history hello-page
```

Most rows say `<missing>` in the `IMAGE` column. That's normal: only the image itself has an ID. The rows under it are steps from how it was built, and they don't have IDs of their own.

Layers also make builds fast. Docker keeps every layer it builds in its **build cache**. On the next build, if an instruction and the files it uses are the same as last time, Docker reuses the layer instead of running the instruction again, and the build output says `CACHED` for that step. As soon as one step has changed, that step and **every step after it** run again, even the ones that haven't changed themselves. Each layer is built on top of the ones before it, so when one is replaced, the ones above it have to be made again.

To see it happen, give `hello-page` a few more steps. Change its Dockerfile to this:

```dockerfile
FROM nginx
WORKDIR /usr/share/nginx/html
COPY index.html .
RUN date > built.txt
```

The last step saves the time of the build in a file inside the image. Build the image, and save a copy of that file on your machine as `first.txt`:

```bash
docker build -t hello-page .
docker run --rm hello-page cat built.txt > first.txt
```

Build again without changing anything, save the file as `second.txt` this time, and compare the two:

```bash
docker build -t hello-page .
docker run --rm hello-page cat built.txt > second.txt
diff first.txt second.txt
```

Steps 2 to 4 say `CACHED`, and `diff` prints nothing: the two times are the same, because `date` never ran again.

Now change the text in `index.html` and run the same three commands once more. This is what happens to each step:

```
[2/4] WORKDIR /usr/share/nginx/html    CACHED
[3/4] COPY index.html .                runs again, because index.html changed
[4/4] RUN date > built.txt             runs again, because the step before it did
```

This time `diff` shows two different times, even though you didn't touch the `RUN` line.

---

## Getting help

The commands in this module work on images, and `docker image --help` lists them:

```bash
docker image --help
docker build --help
```

`docker build` and `docker history` are short for `docker image build` and `docker image history`, the same way `docker run` is short for `docker container run`. `docker build --help` shows its usage as `docker buildx build`, which is the same command.

Every Dockerfile instruction, with all of its options, is in the Dockerfile reference: <https://docs.docker.com/reference/dockerfile/>.

For how to search `--help` and where the online reference is, see [Getting help](../00-setup/README.md#getting-help) in Module 0.

---

## Troubleshooting

### `'docker buildx build' requires 1 argument`

The build context is missing. Add the folder to build from at the end, usually `.` for the folder you are in:

```bash
docker build -t hello-page .
```

### `failed to read dockerfile: open Dockerfile: no such file or directory`

There is no file called `Dockerfile` in the folder you build from. Check that you are in the right folder, such as `hello-page`, `app` or `debug`, and that the file is called exactly `Dockerfile`, without an extension such as `.txt`.

### `failed to calculate checksum of ref …: "/index.html": not found`

A `COPY` names a file that isn't in the build context. Check that you run `docker build` from the right folder, that the path is spelled right, and that the file isn't listed in `.dockerignore`. A `../` at the start of the path doesn't help: Docker ignores it and looks in the build context anyway, see [The build context](#the-build-context).

### `pull access denied, repository does not exist or may require authorization`

`FROM` names an image that isn't on your machine, so Docker tries to download it, and there is no image by that name to download either. Check the name for typos, and if it's an image you build yourself, such as `notes-api`, that you have built it.

### I can't see what a `RUN` step printed

`docker build` folds a step's output away once the step succeeds. `--progress=plain` prints all of it:

```bash
docker build --progress=plain -t hello-page .
```

---

## Next

Do the [lab](lab.md). Then continue to Module 3.
