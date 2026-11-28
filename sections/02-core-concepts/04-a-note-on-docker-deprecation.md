# A Note on Docker Deprecation

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/A-Note-on-Docker-Deprecation/page.md

> Clarifies Kubernetes dockershim deprecation versus Docker product, explains OCI image compatibility and recommends containerd, CRI-O and nerdctl alternatives.

Whenever Docker is mentioned, a common question arises: why are we still talking about Docker if it's deprecated? There is confusion about what "Docker deprecation" actually means. This article clarifies the distinction and explains why Docker remains relevant for development, CI/CD, and learning container concepts.

Historically, Docker was the original container runtime used with [Kubernetes](https://kubernetes.io/). To make Kubernetes pluggable with other runtimes, the [Container Runtime Interface (CRI)](https://kubernetes.io/docs/concepts/architecture/cri/) was introduced. Docker, as a product, is composed of several parts: the Docker CLI, Docker API, image build tools (for example [BuildKit](https://github.com/moby/buildkit)), image distribution and storage, volume management, authentication and security features, and low-level runtime components like [`runc`](https://github.com/opencontainers/runc).

Docker Engine historically relied on two core runtime pieces: `containerd` (which manages images and the container lifecycle) and `runc` (which creates and runs containers). Kubernetes only needs the container runtime portion to run workloads. With the CRI in place, Kubernetes communicates directly with CRI-compatible runtimes such as `containerd` or [CRI-O](https://cri-o.io/) and no longer requires Docker’s higher-level tooling.

Kubernetes used a small adapter called dockershim so the kubelet could talk to Docker Engine. Dockershim support was deprecated (announced in Kubernetes v1.20) and later removed (in v1.24). For details see the Kubernetes announcement: [https://kubernetes.io/blog/2020/12/02/dont-panic-kubernetes-and-docker/](https://kubernetes.io/blog/2020/12/02/dont-panic-kubernetes-and-docker/)

Now, that doesn't mean Docker is entirely gone.

![A diagram showing container runtimes — rkt, containerd, and a deprecated Docker box — connected to Kubernetes via the Container Runtime Interface (CRI). The Docker box highlights components like CLI, API, build, volumes, auth, and security.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/A-Note-on-Docker-Deprecation/rkt-containerd-deprecated-docker-cri-kubernetes.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=2c756b4c6b089adea982911f6f4c5387)

Key points to remember

| Topic | Explanation |
| - | - |
| Docker product vs runtime | Docker Desktop, Docker CLI, and Docker Build are developer-facing tools. Kubernetes needs only a CRI-compatible runtime on nodes. |
| Common node runtimes | Examples: `containerd`, `CRI-O`. These talk to Kubernetes directly via CRI. |
| Docker images | Docker-built images are [OCI](https://opencontainers.org/)-compliant, so images created with Docker run on other CRI runtimes like `containerd` and `CRI-O`. |
| Local CLI alternatives | On systems using `containerd` without Docker, `nerdctl` is a Docker-compatible CLI that can replace many Docker commands for local testing and debugging. |
| What "deprecation" meant | The deprecation referred to the dockershim adapter removal — not to Docker images or Docker as a build/developer tool. |

Docker being deprecated as a Kubernetes runtime refers to the removal of the dockershim adapter — not to Docker images or Docker as a developer tool. Docker images remain OCI-compatible and will work with other CRI runtimes.

Practical substitution examples

For learning and quick local development you can keep using Docker CLI commands. On Kubernetes nodes that run `containerd` directly, `nerdctl` often serves as a drop-in replacement for many Docker commands.

Examples:

```bash theme={null}
# Build an image with Docker
docker build -t my-app:latest .

# Run a container with Docker
docker run --rm -it my-app:latest /bin/sh
```

Equivalent commands when using `containerd` with `nerdctl`:

```bash theme={null}
# Build an image with nerdctl
nerdctl build -t my-app:latest .

# Run a container with nerdctl
nerdctl run --rm -it my-app:latest /bin/sh
```

Summary

* Docker (the product) is still widely used for development, CI/CD, and building images. You can continue using Docker Desktop, Docker CLI, and Docker Build for these workflows.
* Kubernetes requires a CRI-compatible runtime on cluster nodes; Docker Engine is not required on nodes. Popular CRI runtimes include `containerd` and `CRI-O`.
* Images built by Docker follow the OCI spec and run on other CRI runtimes without modification.
* If Docker is not available on your machine, use `nerdctl` for local development against `containerd`.

Links and references

* Kubernetes: [https://kubernetes.io/](https://kubernetes.io/)
* Container Runtime Interface (CRI): [https://kubernetes.io/docs/concepts/architecture/cri/](https://kubernetes.io/docs/concepts/architecture/cri/)
* Kubernetes dockershim announcement: [https://kubernetes.io/blog/2020/12/02/dont-panic-kubernetes-and-docker/](https://kubernetes.io/blog/2020/12/02/dont-panic-kubernetes-and-docker/)
* containerd: [https://containerd.io/](https://containerd.io/)
* CRI-O: [https://cri-o.io/](https://cri-o.io/)
* OCI (Open Container Initiative): [https://opencontainers.org/](https://opencontainers.org/)
* Docker Desktop: [https://www.docker.com/products/docker-desktop](https://www.docker.com/products/docker-desktop)
* nerdctl (containerd-compatible CLI): [https://github.com/containerd/nerdctl](https://github.com/containerd/nerdctl)
* BuildKit: [https://github.com/moby/buildkit](https://github.com/moby/buildkit)
* runc: [https://github.com/opencontainers/runc](https://github.com/opencontainers/runc)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/73b29769-5515-44f5-b6e8-2377a406ff2e)
