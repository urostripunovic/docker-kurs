# Lab 2: Building a Node.js Application

In this lab you build an image for a small TypeScript API, the backend you will keep working with for the rest of the course. You run it on your own machine, write its Dockerfile, get it running in a container, and then improve the image step by step. The first milestone is getting the list of notes from your container, in [Run it](#run-it).

Do the [module README](README.md) first.

The section marked *Advanced* is harder than the rest. Everything before it is the core of the module, so it's a good place to take a break.

## Contents

- [Try the application first](#try-the-application-first)
- [Write the Dockerfile](#write-the-dockerfile)
- [Run it](#run-it)
- [What went into the image](#what-went-into-the-image)
- [Faster builds](#faster-builds)
- [Looking at the layers](#looking-at-the-layers)
- [Your image as a base image](#your-image-as-a-base-image)
- [Advanced: stopping a container](#advanced-stopping-a-container)
- [Bonus: copy everything](#bonus-copy-everything)
- [Getting help](#getting-help)

---

## Try the application first

The application is in [`app`](app). Go there from the repository's root folder.

It is a TypeScript API that serves a short list of notes. Have a look at what is there:

- `src/server.ts`, the application
- `package.json` and `package-lock.json`, the packages it needs, such as Express, the web framework it uses
- `tsconfig.json`, the TypeScript settings for your editor

Before you put it in an image, run it on your own machine:

```bash
npm ci
node src/server.ts
```

`npm ci` installs the packages listed in `package-lock.json`, and `node src/server.ts` starts the application. Which port does it listen on? Open it in your browser, and then the list of notes at `/notes`.

Stop the application with `Ctrl+C`. What did `npm ci` add to the folder?

The answers are in [answers.md](answers.md#try-the-application-first).

---

## Write the Dockerfile

You are now going to create a `Dockerfile` in `app` from scratch that:

1. starts from `node:26-alpine`, which is Node.js 26 on Alpine
2. works in `/app`
3. copies the application into the image
4. installs the packages in the image, the same way you did on your machine
5. starts the application when a container starts, with `CMD` in exec form

Build it and call the image `notes-api`.

You install the packages with `RUN` and start the application with `CMD`. What would happen if you started the application with `RUN` instead?

The answers are in [answers.md](answers.md#write-the-dockerfile).

---

## Run it

Start it the way you started NGINX in Lab 1, and call the container `api`:

```bash
docker run -d --name api -p 8080:80 notes-api
```

Open <http://localhost:8080>. What happens?

The container is running, so read its logs. The application prints a line for every request it gets. Reload the page a few times and read the logs again. Did any of your requests reach it?

Find out what is wrong with the `docker run` command. Remove the `api` container and run it again with the command fixed.

The container starts right away, but the application inside it needs a moment before it can answer. Until then the page looks as broken as before. Wait for the application's startup line in `docker logs api`, then reload. If the page still doesn't load, the command is still wrong.

You can also leave the command alone and change the port the application listens on. Look at how `src/server.ts` picks its port, and set it in the Dockerfile so that `-p 8080:80` works. Then build the image again and replace the container:

```bash
docker build -t notes-api .
docker rm -f api
docker run -d --name api -p 8080:80 notes-api
```

The page should load now, and <http://localhost:8080/notes> shows the notes as JSON. That's the first milestone: your own image, running in a container.

You need the three commands above many times in this lab. From here on, **rebuild and rerun** means running them from `app`.

`env` prints the environment variables. Run it inside the `api` container and find the one you set. Where do you think `NODE_VERSION` comes from?

Your application works in `/app`. Which user does it run as? `/etc/shadow` is outside `/app` and holds the system's passwords in scrambled form. Can that user read it? Use `docker exec` to find out.

Keep this version of the Dockerfile. The rest of the lab runs `notes-api` with `-p 8080:80`.

The answers are in [answers.md](answers.md#run-it).

---

## What went into the image

Most projects have a `.env` file with settings for your own machine, often with passwords in it. Create one in `app`:

```bash
echo "DATABASE_PASSWORD=hunter2" > .env
```

The folder has a `.gitignore` that lists `.env`, so git never commits it.

Build `notes-api` again. How do you print the password from the new image with `docker run`?

Who could read that password if you shared this image?

Keep `.env` out of the image, build again and check that it's gone.

Your Dockerfile also sets an environment variable with `ENV`. Find it in `docker image inspect notes-api`. Why would `ENV` be a bad place for `DATABASE_PASSWORD`?

The answers are in [answers.md](answers.md#what-went-into-the-image).

---

## Faster builds

In `src/server.ts`, change the message that the `GET /` endpoint returns, and build again. You changed one line of TypeScript and no packages, but `npm ci` ran again. Why?

`npm ci` reads only `package.json` and `package-lock.json`. Change the Dockerfile so that a change to `src/` doesn't install the packages again. Build once with the new Dockerfile to fill the cache, then change the message and build again. Did `npm ci` run this time?

The answers are in [answers.md](answers.md#faster-builds).

---

## Looking at the layers

Look at the layers of your image:

```bash
docker history notes-api
```

The lines from your Dockerfile are at the top, and the ones from `node:26-alpine` are below them. Which of your layers is the biggest, and why are some of them `0B`?

The application's own files are less than 50 kB together, but the `COPY . .` layer is several megabytes. What did it copy that the image doesn't need?

Keep that out of the image, build again and compare the size of the layer.

> [!TIP]
> `docker history` works on any image, not only your own. Use it when an image is bigger than you expected, when you're curious how someone else's image was made, or to check that you didn't leave a password in `ENV` before you share an image.

The answers are in [answers.md](answers.md#looking-at-the-layers).

---

## Your image as a base image

Rebuild and rerun. Then try to reach the API from inside the container:

```bash
docker exec api curl http://localhost/notes
```

What happens?

You could add `curl` to `notes-api`, but the application doesn't need it, so everyone who runs the image would get a tool they never use. Put it in an image of its own instead, one you only use to look for problems.

Create a folder called `debug` in `modules/02-first-image`, next to `app`, with a Dockerfile that starts from `notes-api` and installs `curl`. Go into `debug`, build it and call the image `notes-api-debug`.

Your new Dockerfile has no `WORKDIR`, `ENV` or `CMD`. Remove the `api` container and run `notes-api-debug` as `api`, with `-p 8080:80`. Open <http://localhost:8080>. Why does it work without them?

Run the same `docker exec` command again. This time it prints the notes.

Look at `docker history notes-api-debug`. Which layers did your new Dockerfile make?

Go back to `app`. Change the message in `src/server.ts` again and build `notes-api`, but not `notes-api-debug`. Remove the `api` container and run `notes-api-debug` as `api` again. Which message do you get, and how do you get the new one?

That was the last of the core exercises. If you stop here, remove the `api` container.

The answers are in [answers.md](answers.md#your-image-as-a-base-image).

---

## Advanced: stopping a container

`docker stop` stops a container by sending its main process a **signal**, a message from the system that tells a process to stop. Rebuild and rerun, so `api` runs `notes-api` and not the debug image, then start a second container next to it:

```bash
docker run -d --name sleeper alpine sleep 1000
```

Stop both, and time how long it takes:

```bash
time docker stop sleeper
time docker stop api
```

How long did each one take, and which exit code does `docker container ls -a` show for them?

What did `docker stop` do to them in the end? Look for the timeout in `docker stop --help`.

How do you kill a container right away, without waiting? Remove `sleeper`, run it again and try it. Why does it get the same exit code as before?

`docker stop` sends the signal `SIGTERM`, unless the image asks for another one. `docker stop web` was quick in Lab 1. Which signal does `nginx` ask for? Look for `StopSignal` in `docker image inspect nginx`.

Your application has no code that reacts to `SIGTERM`. It has none for `Ctrl+C` either, which also sends a signal, and that stopped it at once on your own machine. The difference is that in the container it is process 1, as NGINX was in [What a container sees](../01-why-containers/lab.md#what-a-container-sees) in Lab 1. Normally the system ends a process that gets a signal like these and has no code for it. Process 1 is the exception: the system leaves it alone, and the signal does nothing. That is why both `sleep` and your application ignored `SIGTERM`.

So the application has to handle the signal itself. Add this to the end of `src/server.ts`:

```ts
process.on("SIGTERM", () => {
  console.log("SIGTERM received, shutting down");
  server.close(() => process.exit(0));
});
```

Rebuild and rerun, then time `docker stop api`. How long did it take, and what do its logs and exit code say now? And why would you normally want to shut down gracefully?

Remove the containers:

```bash
docker rm -f api sleeper
```

The answers are in [answers.md](answers.md#advanced-stopping-a-container).

---

## Bonus: copy everything

Go back to `hello-page`. Its Dockerfile should have the four steps from [Layers and the build cache](README.md#layers-and-the-build-cache). Change `COPY index.html .` to `COPY . .`, then make `first.txt` and `second.txt` again and `diff` them, without changing `index.html` in between. Why are the times different now?

Run `hello-page`:

```bash
docker run -d --name hello -p 8080:80 hello-page
```

Open <http://localhost:8080/first.txt>. What is it doing there, and what else from your folder can you open in the browser?

Fix both and keep `COPY . .`: the two times should be the same again, and neither `first.txt` nor `second.txt` should open in the browser.

Remove the `hello` container when you're done.

The answers are in [answers.md](answers.md#bonus-copy-everything).

---

## Getting help

Stuck on a command? Start with `docker <command> --help`. The [Getting help](README.md#getting-help) section of the module README lists where to look, including the Dockerfile reference.

If the build fails, check [Troubleshooting](README.md#troubleshooting) in the README. For errors when you run a container, such as a name that is already in use or a port that is already allocated, see [Troubleshooting](../01-why-containers/README.md#troubleshooting) in Module 1.
