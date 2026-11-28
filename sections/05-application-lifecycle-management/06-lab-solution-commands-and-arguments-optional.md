# Lab Solution Commands and Arguments Optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Lab-Solution-Commands-and-Arguments-Optional/page.md

> Explains Kubernetes Pod commands and args, creating and fixing sleep Pods, immutable field updates, YAML quoting errors, and how Docker ENTRYPOINT and CMD map to Kubernetes command and args

This lesson walks through inspecting container commands in Kubernetes Pods, creating Pods that run `sleep`, troubleshooting common YAML issues, updating immutable Pod fields, and understanding how Docker `ENTRYPOINT` and `CMD` interact with Kubernetes `command` and `args`.

## Quick checks

1. How many pods exist on the system?

* Run:

```bash theme={null}
kubectl get pods
```

* In this environment there's a single pod.

2. What is the command used to run the Pod `ubuntu-sleeper`?

* Inspect the pod with:

```bash theme={null}
kubectl describe pod ubuntu-sleeper
```

Example (relevant excerpt):

```bash theme={null}
Name:         ubuntu-sleeper
Namespace:    default
...
Containers:
  ubuntu:
    Container ID:   containerd://6c27506bb09e96bbca115f2611b9cc93d26f9d85c9365543e8b6cdc1c1e6b82f
    Image:          ubuntu
    Command:
      sleep
      4800
    State:          Running
      Started:      Sat, 16 Apr 2022 22:13:15 +0000
    Ready:          True
    Restart Count:  0
...
```

* Interpretation: `kubectl describe` shows the container `Command:` as multiple lines. This corresponds to the array `["sleep", "4800"]`. Kubernetes expects each element in the `command` array to be a string.

When `kubectl describe` prints `Command:` on separate lines, read that as an array of strings (e.g. `["sleep", "4800"]`). Each element in `command` or `args` must be a string.

***

## Task: Create a Pod that sleeps for 5000 seconds (modify ubuntu-sleeper-2.yaml)

You are given a minimal Pod manifest. Add `command` and/or `args` so the container runs `sleep 5000`.

Initial minimal file:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: ubuntu-sleeper-2
spec:
  containers:
  - name: ubuntu
    image: ubuntu
```

Notes:

* Both `command` and `args` in Pod YAML are arrays of strings.
* `command` maps to the container entrypoint.
* `args` maps to arguments passed to that entrypoint.
* You can either set `command` and `args` separately, or put executable and its arguments together in `command`.

Option A — explicit `command` + `args`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: ubuntu-sleeper-2
spec:
  containers:
  - name: ubuntu
    image: ubuntu
    command: ["sleep"]
    args: ["5000"]
```

Option B — executable and argument together in `command`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: ubuntu-sleeper-2
spec:
  containers:
  - name: ubuntu
    image: ubuntu
    command: ["sleep", "5000"]
```

Create the Pod:

```bash theme={null}
kubectl create -f ubuntu-sleeper-2.yaml
# Example output:
# pod/ubuntu-sleeper-2 created
```

Verify with `kubectl describe`:

```bash theme={null}
kubectl describe pod ubuntu-sleeper-2
```

Relevant excerpt:

```bash theme={null}
Containers:
  ubuntu:
    Image:         ubuntu
    Command:
      sleep
    Args:
      5000
    State:          Running
      Started:      Sat, 16 Apr 2022 22:18:23 +0000
    Ready:          True
    Restart Count:  0
```

Both approaches are valid; pick whichever is clearer for your manifest.

***

## Task: Fix ubuntu-sleeper-3.yaml (numeric element must be a string)

Problematic file (numeric array element is unquoted):

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: ubuntu-sleeper-3
spec:
  containers:
  - name: ubuntu
    image: ubuntu
    command:
    - "sleep"
    - 1200
```

Why it fails:

* YAML parser treats `1200` as a number. Kubernetes expects `command` elements to be strings, so the API server returns an unmarshalling error.

Error example:

```bash theme={null}
kubectl create -f ubuntu-sleeper-3.yaml
# Error from server (BadRequest): error when creating "ubuntu-sleeper-3.yaml": Pod in version "v1" cannot be handled as a Pod: json: cannot unmarshal number into Go struct field Container.spec.containers.command of type string
```

Fix by quoting numeric-looking values so they become strings:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: ubuntu-sleeper-3
spec:
  containers:
  - name: ubuntu
    image: ubuntu
    command:
    - "sleep"
    - "1200"
```

After fixing:

```bash theme={null}
kubectl create -f ubuntu-sleeper-3.yaml
# pod/ubuntu-sleeper-3 created
```

Always represent `command` and `args` elements as strings in YAML. Quote numeric-looking values (e.g. `"1200"`) to avoid JSON/YAML type errors on the API server.

***

## Task: Change ubuntu-sleeper-3 to sleep for 2000 seconds

Why editing in place fails:

* Many Pod spec fields are immutable after creation. Attempting to edit `spec.containers[*].command` will give a forbidden error.

Example error when attempting to modify the Pod in-place:

```text theme={null}
# pods "ubuntu-sleeper-3" was not valid:
# * spec: Forbidden: pod updates may not change fields other than `spec.containers[*].image`, `spec.initContainers[*].image`, `spec.activeDeadlineSeconds`, `spec.tolerations` (only additions to existing tolerations) or `spec.terminationGracePeriodSeconds`
```

Options to update an immutable field:

* Recommended: edit your local manifest, then delete and recreate the Pod:
  * Update `ubuntu-sleeper-3.yaml` (change `"1200"` to `"2000"`).
  * Delete and recreate:
    ```bash theme={null}
    kubectl delete pod ubuntu-sleeper-3
    kubectl create -f ubuntu-sleeper-3.yaml
    ```
* Alternative: force replace:
  ```bash theme={null}
  kubectl replace --force -f ubuntu-sleeper-3.yaml
  ```
  This deletes and recreates the resource — useful in some scenarios but be aware it causes Pod termination and recreation.

Note on termination:

* Deleting a Pod triggers graceful shutdown. The container process receives a SIGTERM and may take time to exit depending on your application.

Pod spec fields such as container `command` are immutable. To change them, recreate the Pod (delete + create) or use `kubectl replace --force -f <file>`. Expect the Pod to be terminated and restarted.

***

## Inspect Dockerfiles to understand ENTRYPOINT vs CMD

1. Dockerfile example: `webapp-color/Dockerfile`

```bash theme={null}
cat /root/webapp-color/Dockerfile
```

Contents:

```dockerfile theme={null}
FROM python:3.6-alpine

RUN pip install flask

COPY . /opt/

EXPOSE 8080

WORKDIR /opt

ENTRYPOINT ["python", "app.py"]
```

* `ENTRYPOINT ["python", "app.py"]` defines the executable run at container start: `python app.py`.

2. Dockerfile with both ENTRYPOINT and CMD:

```bash theme={null}
cat /root/webapp-color/Dockerfile2
```

Contents:

```dockerfile theme={null}
FROM python:3.6-alpine

RUN pip install flask

COPY . /opt/

EXPOSE 8080

WORKDIR /opt

ENTRYPOINT ["python", "app.py"]

CMD ["--color", "red"]
```

* For this image the default runtime command becomes:
  * `python app.py --color red`
* `ENTRYPOINT` sets the executable (`python app.py`).
* `CMD` provides default arguments appended to the `ENTRYPOINT`.

3. Kubernetes Pod manifest that overrides the container command

Example files under `webapp-color-2`:

```bash theme={null}
ls webapp-color-2
# Dockerfile2  webapp-color-pod.yaml
```

`webapp-color-pod.yaml`:

```yaml theme={null}
# webapp-color-2/webapp-color-pod.yaml
apiVersion: v1
kind: Pod
metadata:
  name: webapp-green
  labels:
    name: webapp-green
spec:
  containers:
  - name: simple-webapp
    image: kodekloud/webapp-color
    command: ["--color", "green"]
```

Important behavior:

* Kubernetes `container.command` maps to Docker `ENTRYPOINT`. If `command` is provided in the Pod manifest, it replaces the image `ENTRYPOINT`.
* Kubernetes `container.args` maps to Docker `CMD`. If `args` are provided, they replace the image `CMD`.

In the `webapp-color-pod.yaml` example, `command: ["--color", "green"]` will cause Kubernetes to try to execute `--color` as the process (with `green` as argument), not `python app.py --color green`. That is likely unintended — to pass `--color green` to the existing entrypoint, set `args` instead of `command`.

Summary table (mapping Docker image vs Kubernetes fields)

| Docker image field | Purpose | Kubernetes manifest field |
| - | - | - |
| `ENTRYPOINT` | Defines the executable (entrypoint) | `command` (overrides ENTRYPOINT) |
| `CMD` | Provides default arguments (or full command if no ENTRYPOINT) | `args` (overrides CMD) |

Examples:

* To append arguments to an image with `ENTRYPOINT ["python", "app.py"]`:

```yaml theme={null}
command:      # not needed — leave ENTRYPOINT intact
args: ["--color", "green"]
```

* To fully replace what the image runs:

```yaml theme={null}
command: ["sleep", "5000"]
# This replaces the image's ENTRYPOINT entirely
```

***

## Key takeaways

* `kubectl describe pod` displays `Command` and `Args` as multi-line lists corresponding to arrays of strings.
* In Pod YAML, always represent `command` and `args` elements as strings (quote numeric-looking values).
* To change immutable Pod fields (like `command`), update the manifest and recreate the Pod or use `kubectl replace --force`.
* Docker `ENTRYPOINT` sets the executable; `CMD` sets default arguments. Kubernetes `command` overrides ENTRYPOINT and `args` overrides CMD. Use `args` when you want to pass additional arguments to the image's ENTRYPOINT.

Further reading:

* [Kubernetes Pods documentation](https://kubernetes.io/docs/concepts/workloads/pods/)
* [Dockerfile reference (ENTRYPOINT & CMD)](https://docs.docker.com/engine/reference/builder/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/0a7b1db3-e856-437c-8e41-736dd2612b2f)
