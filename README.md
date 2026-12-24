# Docker from Scratch to a Complete Application Stack

A hands-on course that takes you from your first container to hopefully a complete stack in a language AI will write out in the future either way.

There will be cases where you would need to understand docker and this is one of them so you dont accidentily deploy something that can hurt you, your company and its pockets.

## Prerequisites

- A computer.
- Password to your admin rights on it.
- `git`, to get this repository. Clone it over HTTPS:

  ```bash
  git clone https://github.com/urostripunovic/docker-kurs.git
  cd docker-kurs
  ```

- [Node.js](https://nodejs.org/) 24 or later, from Module 2 on. You run the course's application on your own machine once, everything else runs in containers.

## Layout

Each module has its own folder under `modules/`:

```
modules/
  00-setup/
    README.md    theory and walkthrough
    lab.md       exercises
    answers.md   answers to the lab, try the lab first
    verify.sh    automated check, where it makes sense
    AGENTS.md    guidance for AI assistants helping you with this module
    CLAUDE.md    for you acient claude users
```

Read the module README first, then do the lab.

## Modules

Modules 0 to 2 are the core of the course. You start from zero and end with a small API running in a container, from an image you built yourself. If that's all you need, you can stop there.

Module 3 and up are for when you want to go further, towards a complete application stack. New modules are added to the table as they are finished.

| # | Module |
|---|---|
| 0 | [Environment Setup](modules/00-setup/README.md) |
| 1 | [Why Containers?](modules/01-why-containers/README.md) |
| 2 | [Building Your First Image](modules/02-first-image/README.md) |

## Platforms

macOS and Linux are covered first. Windows will be added later.
