# Demo Pods With YAML

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Demo-Pods-With-YAML/page.md

> Guide showing how to write and apply a Kubernetes Pod YAML manifest, inspect Pod status and troubleshoot common states using kubectl

In this lesson we'll create a Pod by writing a YAML manifest and applying it with `kubectl` instead of using `kubectl run`. Using a manifest gives you a reproducible, versionable definition you can store in source control.

![A presentation slide showing a turquoise video-camera icon on the left and a dark curved panel on the right with the title "Demo — Pod Using YAML."](https://mintcdn.com/kodekloud-c4ac6d9a/-XczbL3T0rqckZCZ/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Demo-Pods-With-YAML/demo-pod-yaml-slide-video-icon.jpg?fit=max\&auto=format\&n=-XczbL3T0rqckZCZ\&q=85\&s=5b4a026b36296cfebe9e1077d5f0a4ee)

What you'll do:

1. Author a Pod manifest in YAML.
2. Apply it with `kubectl apply -f pod.yaml`.
3. Inspect the Pod with `kubectl get` and `kubectl describe`.

Editors: you can use any plain-text editor — Notepad / Notepad++ on Windows, or `vim`/`vi`/`nano` on Linux. An editor with YAML syntax highlighting helps avoid indentation errors.

YAML is whitespace-sensitive. Use consistent indentation (commonly two spaces) and avoid tabs. A linting tool or editor with YAML support can catch mistakes before you apply the manifest.

Below is the manifest we'll save as `pod.yaml`. It uses the four required top-level keys for a basic Pod: `apiVersion`, `kind`, `metadata`, and `spec`.

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: nginx
  labels:
    app: nginx
    tier: frontend
spec:
  containers:
  - name: nginx
    image: nginx
```

Top-level keys explained:

| Key | Purpose | Example |
| - | - | - |
| `apiVersion` | Indicates the API group and version to use when creating the object. | `v1` |
| `kind` | The object type (case-sensitive). | `Pod` |
| `metadata` | Names and labels for identifying and selecting the object. | `name: nginx` / `labels:` |
| `spec` | Desired state specification for the Pod, including containers. | `containers:` list with `name` and `image` |

Notes on fields in this example:

* `apiVersion: v1` and `kind: Pod` are case-sensitive and must match the API object you want to create.
* `metadata.name` uniquely identifies the Pod in the namespace.
* `metadata.labels` are key/value tags used for grouping and selectors.
* `spec.containers` is a YAML sequence (`-`) containing container definitions. Each container must have a unique `name` within the Pod and an `image`.
* To use a private or non-Docker Hub registry, supply the full image path (for example, `myregistry.example.com/myimage:tag`). See Docker Hub and registry docs for authentication details.

Do not use tabs in YAML files — only spaces. Tabs will cause parsing errors. Also remember `kubectl create -f` will fail if the object already exists; `kubectl apply -f` is idempotent and is preferred for declarative workflows.

Saving tips:

* In `vim`: press Escape, then type `:wq` to save and exit.
* Validate indentation visually or with a YAML linter before applying.

Create the Pod with:

```bash theme={null}
kubectl apply -f pod.yaml
```

Example output:

```bash theme={null}
admin@ubuntu-server:~/kubernetes-for-beginners# kubectl apply -f pod.yaml
pod/nginx created
```

Check Pod status. Immediately after creation you may see a transient `ContainerCreating` state while the image is pulled and the container is set up:

```bash theme={null}
admin@ubuntu-server:~/kubernetes-for-beginners# kubectl get pods
NAME    READY   STATUS              RESTARTS   AGE
nginx   0/1     ContainerCreating   0          7s
```

A short time later it should transition to `Running` once the image is pulled and the container starts:

```bash theme={null}
admin@ubuntu-server:~/kubernetes-for-beginners# kubectl get pods
NAME    READY   STATUS    RESTARTS   AGE
nginx   1/1     Running   0          9s
```

Common Pod STATUS values:

| STATUS | Meaning |
| - | - |
| `Pending` | Pod accepted but containers not yet running (e.g., pulling image). |
| `ContainerCreating` | Kubelet is creating container resources or pulling images. |
| `Running` | Pod has been bound to a node and all containers are running (or some completed for Jobs). |
| `CrashLoopBackOff` | Container repeatedly failing and restarting. |
| `Completed` | Container finished successfully (typical for batch jobs). |
| `Failed` | Container terminated with a failure and will not restart. |

To inspect details (conditions, volumes, events, container statuses), run:

```bash theme={null}
kubectl describe pod nginx
```

A trimmed example of the important sections from `kubectl describe` (conditions, volumes, QoS, tolerations, and events) might look like this:

```bash theme={null}
Initialized        True
Ready              True
ContainersReady    True
PodScheduled       True
Volumes:
  default-token-f5ntk:
    Type:        Secret (a volume populated by a Secret)
    SecretName:  default-token-f5ntk
    Optional:    false
QoS Class:       BestEffort
Node-Selectors:  <none>
Tolerations:     node.kubernetes.io/not-ready:NoExecute for 300s
                 node.kubernetes.io/unreachable:NoExecute for 300s

Events:
  Type     Reason     Age   From                    Message
  ----     ------     ----  ----                   -------
  Normal   Scheduled  21s   default-scheduler      Successfully assigned default/nginx to minikube
  Normal   Pulling    20s   kubelet, minikube      Pulling image "nginx"
  Normal   Pulled     14s   kubelet, minikube      Successfully pulled image "nginx"
  Normal   Created    14s   kubelet, minikube      Created container nginx
  Normal   Started    14s   kubelet, minikube      Started container nginx
```

Resources and further reading:

* [Kubernetes Basics](https://kubernetes.io/docs/concepts/overview/what-is-kubernetes/)
* [Kubernetes Documentation — Pods](https://kubernetes.io/docs/concepts/workloads/pods/)
* [Docker Hub](https://hub.docker.com/)

That covers creating a Pod from a YAML manifest. Next, you can explore adding ports, environment variables, resource requests/limits, and probes to the Pod spec to make it production-ready.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/94035645-87a0-4b78-a5f8-e66a3f3c228c)
