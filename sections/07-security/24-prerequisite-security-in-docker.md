# Prerequisite Security in Docker

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Prerequisite-Security-in-Docker/page.md

> Primer on Docker security explaining namespaces, user IDs, capabilities, seccomp, and LSMs, and recommending nonroot containers and minimal privileges

This lesson covers core Docker security concepts you should understand before securing containers on Kubernetes. If you already know Docker-level security (namespaces, UIDs, capabilities, seccomp, LSMs), you can skip ahead. Otherwise, this primer explains how containers are isolated from the host, how user IDs are handled, and which kernel controls limit container privileges.

## Process isolation and Linux namespaces

Containers share the host kernel rather than running a separate guest kernel. Linux namespaces provide the isolation: each container gets its own set of namespaces (PID, mount, network, IPC, UTS, user, etc.), so processes inside a container see only that container’s view of system resources.

Example workflow to observe PID namespace isolation:

* Start an Ubuntu container that sleeps for an hour (detached so we can inspect it from the host):

```bash theme={null}
docker run -d --name sleeper ubuntu sleep 3600
```

* List processes from inside the container:

```bash theme={null}
docker exec -it sleeper ps aux
```

Typical output inside the container shows the sleep process as PID 1:

```text theme={null}
USER       PID %CPU %MEM    VSZ   RSS TTY      STAT START   TIME COMMAND
root         1  0.0  0.0   4528   828 ?        Ss   03:06   0:00 sleep 3600
```

* On the Docker host, the same container process appears as a regular host process (with a different PID because of the separate PID namespace). For example:

```bash theme={null}
ps aux | grep sleep
```

Typical host output (showing the container process with a host PID):

```text theme={null}
root      3816  0.0  0.0   4528   828 ?        Ss   06:06   0:00 sleep 3600
```

Key point: container processes are real host processes but are isolated via namespaces. This PID separation is how Docker implements process isolation.

## Users and UIDs inside containers

A container image contains its own view of users (files like `/etc/passwd` and `/etc/group`), but by default Docker runs container processes as UID 0 (root) inside the container unless you specify otherwise.

Ways to run container processes as a non-root UID:

* Provide a UID at runtime with `--user`:

```bash theme={null}
docker run -d --name sleeper-uid --user=1001 ubuntu sleep 3600

# inspect process inside the container
docker exec -it sleeper-uid ps aux
```

Output inside the container will show the process running as UID 1001:

```text theme={null}
USER       PID %CPU %MEM    VSZ   RSS TTY      STAT START   TIME COMMAND
1001        1  0.0  0.0   4528   828 ?        Ss   03:06   0:00 sleep 3600
```

Note: if the numeric UID has no corresponding username in the image’s `/etc/passwd`, tools inside the container will display the numeric UID instead of a username.

* Bake the user into the image with a `Dockerfile` using the `USER` instruction:

```dockerfile theme={null}
# Dockerfile
FROM ubuntu
USER 1000
```

Build and run:

```bash theme={null}
docker build -t my-ubuntu-image .
docker run -d --name my-sleeper my-ubuntu-image sleep 3600

# inside the container, the process runs as UID 1000
docker exec -it my-sleeper ps aux
```

Running container processes as non-root is a recommended best practice to limit the impact of a potential compromise.

If your application depends on specific usernames, ensure the image includes the appropriate `/etc/passwd` entries. Otherwise, the system will display numeric UIDs instead of names.

## Is container root the same as host root?

A process running as UID 0 inside a container is root from the container’s perspective, but Docker—and the kernel—limit what that root can do on the host. Docker uses several kernel-level controls to reduce the blast radius of a compromised container:

* Linux capabilities: split the all-powerful root privileges into fine-grained permissions (for example, `CAP_NET_BIND_SERVICE`, `CAP_SYS_TIME`, `CAP_SYS_ADMIN`).
* Seccomp: syscall filtering to block dangerous system calls by default.
* LSMs (Linux Security Modules): AppArmor or SELinux profiles can further restrict container behavior where available.

By default Docker drops many high-risk capabilities. You can adjust capability grants at runtime:

* Add a capability:

```bash theme={null}
docker run --cap-add=NET_ADMIN ubuntu ...
```

* Drop a capability:

```bash theme={null}
docker run --cap-drop=SYS_TIME ubuntu ...
```

* Grant nearly unrestricted host access (strongly discouraged) with:

```bash theme={null}
docker run --privileged ubuntu ...
```

Table: Common runtime privilege controls

| Command | Effect | Typical use case |
| - | - | - |
| `--cap-add=<CAP>` | Adds the named Linux capability to the container | Give only the specific capability an app needs (e.g., `NET_ADMIN` for advanced networking) |
| `--cap-drop=<CAP>` | Removes the named capability from the container | Reduce privileges by dropping capabilities not required by the workload |
| `--privileged` | Grants a broad set of capabilities and disables many confinement mechanisms | Use only for specialized cases that truly require host-level access |

For a full reference on Linux capabilities, see [man 7 capabilities](https://man7.org/linux/man-pages/man7/capabilities.7.html).

Avoid running containers with `--privileged` unless absolutely necessary. Instead, grant only the specific capabilities your workload requires using `--cap-add` and `--cap-drop`.

## Summary

* Containers share the host kernel; isolation relies on Linux namespaces (PID, network, mount, etc.).
* By default, container processes run as UID 0 inside the container. Use `--user` or `USER` in a `Dockerfile` to run as a non-root UID.
* Docker reduces container privileges using Linux capabilities, seccomp filters, and LSMs (AppArmor/SELinux). Prefer granting minimal capabilities over using `--privileged`.

Understanding these Docker-level controls is essential for securing containers on Kubernetes, because Kubernetes builds on the same kernel primitives and adds orchestration-level security policies.

References and further reading

* Docker documentation — [https://docs.docker.com/](https://docs.docker.com/)
* Kubernetes documentation — [https://kubernetes.io/docs/](https://kubernetes.io/docs/)
* Linux capabilities — [https://man7.org/linux/man-pages/man7/capabilities.7.html](https://man7.org/linux/man-pages/man7/capabilities.7.html)
* Seccomp overview — [https://www.kernel.org/doc/html/latest/userspace-api/seccomp\_filter.html](https://www.kernel.org/doc/html/latest/userspace-api/seccomp_filter.html)

![A slide titled "Security – Users" showing a host diagram on the left with nested namespaces and a Docker icon, and two user silhouette icons spaced on the right.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Security/Prerequisite-Security-in-Docker/security-users-host-namespaces-docker-icons.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=8f0b878419810f8120d9040207bb905c)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/82494a7a-ceb4-4198-b9a3-57d236f749a0)
