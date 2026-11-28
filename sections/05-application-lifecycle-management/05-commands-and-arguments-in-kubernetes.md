# Commands and Arguments in Kubernetes

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Commands-and-Arguments-in-Kubernetes/page.md

> Explains how Dockerfile ENTRYPOINT and CMD map to Kubernetes Pod manifest command and args and how to override container startup behavior.

In this lesson we focus on how container commands and arguments (ENTRYPOINT and CMD from a Dockerfile) map into Kubernetes Pod manifests using the `command` and `args` fields. Understanding this mapping helps you control how containers start and what parameters they receive when running in a cluster.

![A presentation slide titled "Application – Commands and Arguments" with the text on the left and a white list/icon set against a dark blue curved panel on the right. The slide includes a small "© Copyright KodeKloud" notice in the bottom-left.](https://mintcdn.com/kodekloud-c4ac6d9a/gJFNfF5mIbzp1GWe/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Commands-and-Arguments-in-Kubernetes/application-commands-arguments-slide.jpg?fit=max\&auto=format\&n=gJFNfF5mIbzp1GWe\&q=85\&s=940b6bd728bba69b2e4df698ab7a409a)

Earlier we built a simple Docker image named `ubuntu-sleeper`. That image runs a `sleep` command for a default number of seconds (5 seconds in the original example). When you run the image locally with Docker, any extra tokens you append to `docker run` are passed as arguments to the container process.

Example Docker runs:

```bash theme={null}
# Use the image's default behavior
docker run --name ubuntu-sleeper ubuntu-sleeper

# Override the default CMD by passing "10" as a runtime argument
docker run --name ubuntu-sleeper ubuntu-sleeper 10
```

Anything appended after the image name on `docker run` becomes the container's command-line arguments. In Kubernetes Pod manifests, the equivalent is the `args` field (an array of strings).

Example Pod manifest that overrides the image's default CMD by providing an argument of `10`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: ubuntu-sleeper-pod
spec:
  containers:
    - name: ubuntu-sleeper
      image: ubuntu-sleeper
      args: ["10"]
```

How Dockerfile instructions relate to Kubernetes fields

* In a Dockerfile:
  * `ENTRYPOINT` defines the executable that runs when the container starts.
  * `CMD` defines default parameters for the `ENTRYPOINT` (or, if no `ENTRYPOINT` is set, `CMD` can be a command to run).

* In a Kubernetes Pod manifest:
  * `command` corresponds to Dockerfile `ENTRYPOINT`. Setting `command` in the manifest replaces the image's `ENTRYPOINT`.
  * `args` corresponds to Dockerfile `CMD`. Setting `args` in the manifest replaces the image's `CMD`.

You can also view this mapping in a compact table:

| Dockerfile | Kubernetes field | Effect |
| - | - | - |
| `ENTRYPOINT` | `command` | Replaces image ENTRYPOINT; defines the container executable |
| `CMD` | `args` | Replaces image CMD; provides default arguments to the ENTRYPOINT |

Tip: Use arrays for `command` and `args` (e.g. `["sleep", "10"]`) to avoid shell interpretation differences. Kubernetes expects lists of strings for these fields and will not perform shell expansion unless you intentionally run a shell executable like `["/bin/sh", "-c", "echo hello"]`.

If you need to override both ENTRYPOINT and CMD (for example, replace the ENTRYPOINT with a hypothetical `sleep2.0` command and pass `10` as its argument), include both `command` and `args`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: ubuntu-sleeper-pod
spec:
  containers:
    - name: ubuntu-sleeper
      image: ubuntu-sleeper
      command: ["sleep2.0"]
      args: ["10"]
```

Mapping summary:

* Pod `command` overrides Dockerfile `ENTRYPOINT`.
* Pod `args` overrides Dockerfile `CMD`.

Resources and further reading:

* Kubernetes: Pod lifecycle and containers — [https://kubernetes.io/docs/concepts/workloads/pods/](https://kubernetes.io/docs/concepts/workloads/pods/)
* Docker: ENTRYPOINT vs CMD — [https://docs.docker.com/engine/reference/builder/#entrypoint](https://docs.docker.com/engine/reference/builder/#entrypoint)

Practice by inspecting Pod YAMLs and experimenting with different `command` and `args` combinations to see how they change container startup behavior.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/ade38026-5294-40ba-bf2e-8cb09f793b83)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/5d42a689-ba40-4aaa-9407-6677a622b2f4)
