# Commands and Arguments in Docker

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Commands-and-Arguments-in-Docker/page.md

> Explains how Docker CMD and ENTRYPOINT determine container main process, override behaviors, exec versus shell forms, and best practices for signal handling and defaults.

In this lesson we’ll examine how Docker images determine which process runs inside a container and how to control that behavior using `CMD` and `ENTRYPOINT`. This is a foundational topic for predictable container behavior—important for application reliability and signal handling—even if it’s not always covered in certification exams.

![A presentation slide titled "Commands and Arguments in Docker" with a stylized icon of a monitor displaying code on a dark curved background. The slide includes a small copyright notice for KodeKloud.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Commands-and-Arguments-in-Docker/docker-commands-arguments-slide.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=7e64191700c604933c0132e991cc14c0)

What runs inside a container?

* A container’s lifecycle is tied to its main process: when the main process exits, the container exits.
* Containers are typically designed to run a single service or job (for example, a web server, database server, or a short-lived batch task), not act as a full interactive OS.
* Many images declare a default process in their Dockerfile using `CMD` or `ENTRYPOINT`. Official images for services (nginx, MySQL, etc.) typically start the service daemon, while base images (like Ubuntu) often default to an interactive shell.

Example: running the plain Ubuntu image without attaching a terminal

```bash theme={null}
$ docker run ubuntu

$ docker ps
CONTAINER ID  IMAGE  COMMAND  CREATED  STATUS  PORTS

$ docker ps -a
CONTAINER ID  IMAGE   COMMAND     CREATED             STATUS                     PORTS
45aacca36850  ubuntu  "/bin/bash"  43 seconds ago      Exited (0) 41 seconds ago
```

Why did it exit? The default process in many Ubuntu images is a shell (e.g., `bash`). Since `bash` expects a TTY and Docker does not attach a TTY by default, the shell exits immediately and the container stops.

Common Dockerfile snippets

* Nginx (simplified): CMD specifies the default program to run:

```dockerfile theme={null}
# Define default command for nginx image
CMD ["nginx"]
```

* MySQL (simplified): often uses an entrypoint script plus CMD for the server:

```dockerfile theme={null}
COPY docker-entrypoint.sh /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
CMD ["mysqld"]
```

* Ubuntu base image example (defaults to a shell):

```dockerfile theme={null}
FROM ubuntu:14.04

RUN apt-get update && apt-get install -y \
    build-essential software-properties-common \
    byobu curl git htop man unzip vim wget \
    && rm -rf /var/lib/apt/lists/*

ENV HOME /root
WORKDIR /root

# Use the exec form so the container runs bash directly.
CMD ["bash"]
```

Because `bash` expects a TTY, running this image without a terminal attached results in an immediate exit.

![A dark teal illustration showing a circular, tech-style icon of stacked terminal windows labeled "Bash program." Above it is a small code-file icon and the caption "NO terminal attached by default."](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Commands-and-Arguments-in-Docker/bash-program-no-terminal-attached-icon.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=01cd01335a2bd4e48e813ce8e4885658)

Override the image default at runtime

* Appending a command to `docker run` replaces the image’s `CMD` (or is appended to `ENTRYPOINT`, see below).
* Example:

```bash theme={null}
# override the image default by providing a command
$ docker run ubuntu sleep 5
```

This runs `sleep 5` inside the container, so the container stays up for 5 seconds then exits.

Make the change permanent in a derived image

If you want a custom image that always runs a particular command by default, set `CMD` or `ENTRYPOINT` in a Dockerfile.

Two common forms for `CMD`:

* Shell form (runs via a shell):

```dockerfile theme={null}
CMD sleep 5
```

* Exec (JSON) form (recommended; no shell, executable receives signals directly):

```dockerfile theme={null}
CMD ["sleep", "5"]
```

Important: in JSON (exec) form, each element must be its own string. The first element is the executable and the rest are arguments. Do not use a single string like `["sleep 5"]` — that will not be parsed as an executable plus args.

Build and run a simple Ubuntu-based image that sleeps:

```bash theme={null}
# Dockerfile example (contents):
# FROM ubuntu
$ docker build -t ubuntu-sleeper .
$ docker run ubuntu-sleeper
# container sleeps for 5 seconds then exits
```

ENTRYPOINT vs CMD — behavior and use cases

* `CMD` defines a default command or default arguments; these can be completely overridden by arguments passed to `docker run`.
* `ENTRYPOINT` configures a fixed executable. Arguments provided on the `docker run` command line are appended to the `ENTRYPOINT` command.

Use cases and behavior summary (quick reference)

| Concept | Purpose | Runtime behavior / Example |
| - | - | - |
| `CMD` | Default command or default args | `CMD ["sleep","5"]` — `docker run image` runs `sleep 5`; `docker run image 10` runs `10` (replaces CMD) |
| `ENTRYPOINT` | Fixed executable that always runs | `ENTRYPOINT ["sleep"]` + `CMD ["5"]` → `docker run image` runs `sleep 5`; `docker run image 10` runs `sleep 10` |
| `--entrypoint` | Override the `ENTRYPOINT` at runtime | `docker run --entrypoint sleep2.0 image 10` runs `sleep2.0 10` |

Example Dockerfile using `ENTRYPOINT` + `CMD` (exec form — recommended):

```dockerfile theme={null}
FROM ubuntu
ENTRYPOINT ["sleep"]
CMD ["5"]
```

Example runtime behaviors:

```bash theme={null}
$ docker run ubuntu-sleeper
$ docker run ubuntu-sleeper 10
$ docker run --entrypoint sleep2.0 ubuntu-sleeper 10
# Started command: sleep2.0 10
```

Shell form caveat: If you write `ENTRYPOINT sleep` (shell form), Docker will invoke a shell to run that command. This changes signal propagation and argument handling. For reliable signal handling (so the executable receives signals like SIGTERM directly) and predictable argument behavior, prefer the exec/JSON form:

* Preferred:
  * `ENTRYPOINT ["executable", "arg1"]`
  * `CMD ["default", "args"]`

* Avoid:
  * `ENTRYPOINT executable arg1` (shell form)

Best practice: specify `ENTRYPOINT` and `CMD` in the exec/JSON form (for example, `ENTRYPOINT ["sleep"]` and `CMD ["5"]`) so the executable receives signals directly and arguments are handled predictably.

Quick checklist

* A container runs as long as its main process runs; when that process exits, the container exits.
* Use `CMD` to provide defaults that are easy to override at runtime.
* Use `ENTRYPOINT` to enforce a fixed executable and accept runtime arguments appended to it.
* Prefer the exec/JSON form to avoid shell layers and to get correct signal handling.

Links and references

* [Dockerfile reference: ENTRYPOINT and CMD](https://docs.docker.com/engine/reference/builder/#entrypoint)
* [Best practices for writing Dockerfiles](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/c62a2a06-dffd-4669-b5eb-b98b503e0c0a)
