# Docker vs ContainerD

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Docker-vs-ContainerD/page.md

> Summarizes Docker versus containerd history, CRI and dockershim changes, and compares CLIs ctr, nerdctl, and crictl with usage recommendations for Kubernetes

You’ll frequently see both Docker and containerd in modern container ecosystems. Older docs often treat Docker as the default Kubernetes runtime, while newer guides reference containerd and CRI-compatible runtimes. You may also encounter multiple CLI tools — `ctr`, `crictl`, and `nerdctl` — which can be confusing. This article clarifies the history, key differences, and when to use each tool.

## Early history and the rise of CRI

* Docker (and a few alternatives like rkt) dominated early container adoption because Docker’s developer experience made containers easy to use.
* Kubernetes was originally designed to orchestrate Docker, so the two were tightly coupled.
* As Kubernetes evolved, the need to support multiple runtimes led to the Container Runtime Interface (CRI), allowing any CRI-compatible runtime to integrate with Kubernetes.

## OCI (Open Container Initiative)

OCI defines two specifications that matter for runtime compatibility:

* Image spec — how container images are built and stored.
* Runtime spec — how a container runtime should behave.

Runtimes that adhere to OCI specs can be used by Kubernetes via the CRI, which decouples the orchestration layer from runtime implementations.

## Dockershim and the decoupling

* Docker predates CRI and was not originally built to implement it.
* Kubernetes implemented dockershim — a compatibility layer — to keep supporting Docker while CRI was adopted.
* Maintaining dockershim eventually became unnecessary overhead; Kubernetes removed dockershim in v1.24 and dropped direct support for Docker Engine as a node runtime.
* Crucially: images built with Docker remain compatible because Docker follows the OCI image spec. Those images still run on CRI-compliant runtimes such as containerd.

![A technical diagram showing container runtimes and their integration with Kubernetes — featuring logos and components for Docker (and dockershim), containerd, rkt, the Container Runtime Interface (CRI), and the Kubernetes wheel. The image maps connections between runtimes and Kubernetes with labeled blocks like CLI, API, imagespec, and runtimespec.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Docker-vs-ContainerD/kubernetes-container-runtimes-cri-diagram.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=364b6f8eeef36971523307d2fdefd37b)

## What is containerd?

* `containerd` began inside Docker but is now a standalone, graduated CNCF project.
* It implements container lifecycle operations and is CRI-compatible, so Kubernetes can use it directly without Docker.
* Install `containerd` if you do not need Docker’s higher-level features (CLI, build tooling, volume/auth management, etc.).

Installing containerd (example extraction)

```bash theme={null}
$ tar -C /usr/local -xzvf containerd-1.6.2-linux-amd64.tar.gz
bin/
bin/containerd-shim-runc-v2
bin/containerd-shim
bin/ctr
bin/containerd-shim-runc-v1
bin/containerd
bin/containerd-stress
```

## ctr — containerd’s low-level CLI

* `ctr` is a low-level CLI bundled with containerd.
* It’s primarily for debugging and low-level interactions; it exposes a narrower feature set than Docker.
* For routine tasks, `ctr` is less user-friendly than higher-level tooling.

![A presentation slide titled "CLI - ctr" with three bullet points: "ctr comes with containerD," "Not very user friendly," and "Only supports limited features." A small footer notes ctr is for debugging containerd and mentions the nerdctl tool as more user-friendly.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Docker-vs-ContainerD/ctr-containerd-limited-features-nerdctl.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=00a7130ff499af3d7ea6a6bac9b09567)

Basic ctr examples

```bash theme={null}
$ ctr                          # start ctr interactive help / list commands
$ ctr images pull docker.io/library/redis:alpine
$ ctr run --rm -t docker.io/library/redis:alpine redis /bin/sh
```

`ctr` is intended for debugging and internal use. It is not recommended for general-purpose container management in production environments.

## nerdctl — a Docker-like CLI for containerd

* `nerdctl` provides a Docker-compatible CLI that talks to containerd.
* It supports many Docker commands (including `docker-compose` in some setups) and adds modern features: encrypted images, lazy-pulling, P2P distribution, image signing/verifying, and Kubernetes namespaces.
* For many workflows, replacing `docker` with `nerdctl` is straightforward.

![A slide titled "CLI - nerdctl" listing that nerdctl provides a Docker-like CLI for containerd, supports docker-compose, and newer features such as encrypted container images, lazy pulling, P2P image distribution, image signing/verifying, and Kubernetes namespaces.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Docker-vs-ContainerD/nerdctl-cli-containerd-docker-compose-features.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=8744f3061643b4d9c56f60f54f7cfb8e)

Docker → nerdctl command mappings

| Docker CLI | nerdctl equivalent | Notes |
| - | - | - |
| `docker` | `nerdctl` | Base replacement — most commands map directly |
| `docker run --name redis redis:alpine` | `nerdctl run --name redis redis:alpine` | Equivalent behavior for running containers |
| `docker run --name webserver -p 80:80 -d nginx` | `nerdctl run --name webserver -p 80:80 -d nginx` | Port/publish flags and detach support are the same in most cases |

## crictl — CLI for CRI-compatible runtimes

* `crictl` is a kubelet-aware debugging and inspection tool maintained by the Kubernetes community.
* It talks to the CRI endpoint and works across CRI-compatible runtimes (containerd, CRI-O, etc.).
* Use `crictl` for inspecting or troubleshooting CRI-managed containers and pods; it’s not intended for general container lifecycle management outside Kubernetes because kubelet reconciles Pod state.

![A slide titled "CLI - crictl" that explains crictl is a separate CLI used to inspect and debug CRI-compatible container runtimes. A diagram shows crictl between the Container Runtime Interface and runtimes like rkt and containerd, with a Kubernetes logo beneath.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Docker-vs-ContainerD/crictl-cli-cri-runtimes-diagram.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=cccf16dc8d99fb3ba850c7f6f3ceb647)

Basic crictl examples

```bash theme={null}
$ crictl                      # interactive help / list commands
$ crictl pull busybox
$ crictl images
$ crictl ps -a
$ crictl exec -i -t 3e025dd50a72 /bin/ls
$ crictl logs 3e025dd50a72
$ crictl pods
```

Note: `crictl` is kubelet-aware — containers created by `crictl` outside of a Pod may be removed by kubelet because kubelet reconciles the node state to match the Pods it manages.

## Comparing Docker CLI and crictl

Many `docker` commands have equivalent `crictl` commands, but some options are unsupported or behave differently. Use `crictl` primarily for debugging and inspection.

| docker CLI | crictl | Description | Unsupported / different options |
| - | - | - | - |
| attach | attach | Attach to a running container | `--detach-keys`, `--sig-proxy` |
| exec | exec | Run a command in a running container | `--privileged`, `--user`, `--detach-keys` |
| images | images | List images | — |
| info | info | Display system-wide information | — |
| inspect | inspect | Return low-level information on a container/image | — |
| logs | logs | Fetch container logs | `--details` |
| ps | ps | List containers | — |
| stats | stats | Container resource usage | Columns: NET/BLOCK I/O, PIDs may differ |
| version | version | Show runtime version information | — |

For a complete mapping and up-to-date differences, see the Kubernetes reference:

* [https://kubernetes.io/docs/reference/tools/map-crictl-dockercli/](https://kubernetes.io/docs/reference/tools/map-crictl-dockercli/)

## crictl runtime endpoints and the Kubernetes 1.24 change

Prior to Kubernetes v1.24, many clusters relied on dockershim and default CRI socket endpoints such as:

* `unix:///var/run/dockershim.sock`
* `unix:///run/containerd/containerd.sock`
* `unix:///run/crio/crio.sock`
* `unix:///var/run/cri-dockerd.sock`

With removal of dockershim in Kubernetes v1.24, `cri-dockerd` and associated endpoints changed. You should explicitly set the CRI endpoint for `crictl` when needed.

Setting the runtime endpoint

```bash theme={null}
# Show or set endpoint explicitly
$ crictl --runtime-endpoint unix:///run/containerd/containerd.sock

# Or export an environment variable for convenience
$ export CONTAINER_RUNTIME_ENDPOINT=unix:///run/containerd/containerd.sock
$ crictl ps
```

These changes and rationale are discussed in the Kubernetes cri-tools repository:

* [https://github.com/kubernetes-sigs/cri-tools](https://github.com/kubernetes-sigs/cri-tools) (see [PR 869](https://github.com/kubernetes-sigs/cri-tools/pull/869) and [issue 868](https://github.com/kubernetes-sigs/cri-tools/issues/868)).

## Summary and recommendations

* `ctr`: low-level containerd CLI for debugging. Use for deep troubleshooting of containerd internals.
* `nerdctl`: Docker-compatible CLI for everyday container management on containerd. Best choice for replacing Docker CLI workflows.
* `crictl`: Kubernetes community tool for inspecting and debugging CRI-compatible runtimes; kubelet-aware and intended for diagnostics.
* `containerd`: a CRI-compatible runtime (formerly part of Docker, now a graduated CNCF project). Docker Engine is no longer a supported runtime in Kubernetes since v1.24, but Docker-built images remain compatible thanks to the OCI image spec.

![A diagram comparing container runtimes and CLI tools, showing the containerd logo with "ctr" and "nerdctl" and the Kubernetes logo with the Container Runtime Interface and "crictl". A small table below lists Purpose, Community, and Works With for each tool (debugging, general purpose, ContainerD, Kubernetes, and CRI-compatible runtimes).](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Docker-vs-ContainerD/containerd-ctr-nerdctl-kubernetes-crictl-diagram.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=8fe6238bdae3c1e3e757faf70fde6b72)

Quick tip: For day-to-day container work on nodes running containerd, prefer `nerdctl` for a Docker-like experience. Use `crictl` when troubleshooting CRI interactions with kubelet, and `ctr` only for low-level containerd debugging.

## Links and references

* Kubernetes documentation: [https://kubernetes.io/docs/](https://kubernetes.io/docs/)
* cri-tools (crictl): [https://github.com/kubernetes-sigs/cri-tools](https://github.com/kubernetes-sigs/cri-tools)
* Kubernetes removal of dockershim: [https://kubernetes.io/blog/2021/12/06/dockershim-faq/](https://kubernetes.io/blog/2021/12/06/dockershim-faq/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/24ffd1d7-4cfa-4ba0-a60b-678341b3eb27)
