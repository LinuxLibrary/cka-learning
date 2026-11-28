# Lab Solution Pods optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Lab-Solution-Pods-optional/page.md

> Guide walking through kubectl pod operations including listing, inspecting, creating, troubleshooting image pull errors, and fixing pod container images in a Kubernetes lab.

In this lesson we walk through the solution for the Pods lab. This guide reinforces how to list, inspect, create, and troubleshoot Pods with `kubectl`. Follow the sequence below to match the lab tasks and expected outputs.

***

## How many pods exist on the system?

List Pods in the current namespace (the lab uses the `default` namespace):

```bash theme={null}
kubectl get pods
```

If there are no Pods in the namespace you will see:

```console theme={null}
$ kubectl get pods
No resources found in default namespace.
```

Namespaces are out of scope for this lab. If you need to check another namespace in the future, use `-n <namespace>` (for example `kubectl get pods -n kube-system`).

***

## Quick reference: common pod commands

| What to do | Command example |
| - | - |
| List pods | `kubectl get pods` |
| List pods with node info | `kubectl get pods -o wide` |
| Describe a pod | `kubectl describe pod <pod-name>` |
| Create a pod imperatively | `kubectl run <name> --image=<image>` |
| Delete a pod | `kubectl delete pod <pod-name>` |
| Generate pod YAML (dry run) | `kubectl run name --image=image --dry-run=client -o yaml` |
| Set container image on a pod | `kubectl set image pod/<pod-name> <container-name>=<image>` |

***

## Task: Create a pod running nginx

The simplest imperative way to create a Pod is:

```bash theme={null}
kubectl run <name> --image=<image>
```

You can check the exact syntax with:

```console theme={null}
$ kubectl run --help
Create and run a particular image in a pod.

Examples:
  # Start a nginx pod
  kubectl run nginx --image=nginx

  # Start a hazelcast pod and let the container expose port 5701
  kubectl run hazelcast --image=hazelcast/hazelcast --port=5701

  # Dry run; print the corresponding API objects without creating them
  kubectl run nginx --image=nginx --dry-run=client

Options:
  --annotations=[]: Annotations to apply to the pod.
  --attach=false: If true, wait for the Pod to start running, and then attach to the Pod as if...
  ...
```

Create the nginx Pod:

```bash theme={null}
kubectl run nginx --image=nginx
```

Expected output:

```console theme={null}
$ kubectl run nginx --image=nginx
pod/nginx created
```

List Pods again to verify:

```console theme={null}
$ kubectl get pods
NAME               READY   STATUS              RESTARTS   AGE
nginx              0/1     ContainerCreating   0          17s
newpods-llstt      0/1     ContainerCreating   0          11s
newpods-pnnx8      0/1     ContainerCreating   0          11s
newpods-k87fx      0/1     ContainerCreating   0          11s
```

In this example there are four Pods: `nginx` plus three `newpods-*` Pods (four total).

***

## Inspect a pod to find the image used

To inspect a Pod in detail use:

```bash theme={null}
kubectl describe pod <pod-name>
```

For example:

```bash theme={null}
kubectl describe pod newpods-llstt
```

Look for the `Containers:` section. Example excerpt:

```console theme={null}
Containers:
  busybox:
    Container ID:   containerd://b05cd692...
    Image:          busybox
    Image ID:       docker.io/library/busybox@sha256:...
    Command:
      sleep
      1000
    State:          Running
      Started:       ...
    Ready:          True
```

From this output you can see the container `busybox` uses the `busybox` image.

Answer: the image used to create the `newpods-*` Pod shown above is `busybox`.

***

## Which node is the pod placed on?

The `kubectl describe pod` output shows the Node where the Pod is scheduled:

```console theme={null}
Node: controlplane/172.25.0.47
```

You can also get node assignments in a more compact form with:

```bash theme={null}
kubectl get pods -o wide
```

Example:

```console theme={null}
$ kubectl get pods -o wide
NAME               READY   STATUS    RESTARTS   AGE   NODE
newpods-llstt      1/1     Running   0          2m    controlplane
...
```

In the example above all new Pods were scheduled on the `controlplane` node.

***

## How many containers are part of the pod `webapp`?

The `READY` column shown by `kubectl get pods` is `ready-containers/total-containers`. For more detail, run:

```bash theme={null}
kubectl describe pod webapp
```

Example `kubectl get pods` output:

```console theme={null}
$ kubectl get pods
NAME                    READY   STATUS              RESTARTS   AGE
newpods-pnnx8           1/1     Running             0          2m33s
newpods-llstt           1/1     Running             0          2m33s
newpods-k87fx           1/1     Running             0          2m33s
nginx                   1/1     Running             0          2m39s
webapp                  1/2     ImagePullBackOff    0          15s
```

`webapp` shows `1/2` meaning 1 container ready out of 2 containers total. `kubectl describe pod webapp` will list both container entries (for example `nginx` and `agentx`).

***

## What images are used in the `webapp` pod and what is the state of the `agentx` container?

From `kubectl describe pod webapp` you might see:

```console theme={null}
Containers:
  nginx:
    Image: nginx
    State: Running
    Ready: True
  agentx:
    Image: agentx
    State: Waiting
    Reason: ErrImagePull
    Ready: False
```

* Images used: `nginx` and `agentx`.
* The `agentx` container is in the `Waiting` state with reason `ErrImagePull` — it is not Running and not Ready.

***

## Why is `agentx` in a Waiting/Error state?

Check the pod events in the `kubectl describe pod` output:

```console theme={null}
Events:
  Type     Reason          Age    From               Message
  ----     ------          ----   ----               -------
  Normal   Scheduled       ...    kubelet, controlplane  Successfully assigned default/webapp to controlplane
  Warning  Failed          ...    kubelet, controlplane  Failed to pull image "agentx": rpc error:...
  Warning  Failed          ...    kubelet, controlplane  Error: ErrImagePull
```

The error indicates Kubernetes failed to pull the image `agentx` from the registry (for example `docker.io/library/agentx`). The image `agentx` does not exist on the registry (Docker Hub or your configured registry), so the pull fails.

Image pull failures (e.g., `ErrImagePull` or `ImagePullBackOff`) typically mean the image name is wrong, the image does not exist in the registry, or there are registry authentication/network issues.

Correct answer: a Docker image named `agentx` does not exist in the registry, causing the image pull failure.

***

## What does the READY column indicate?

The `READY` column (for example `1/2`) shows the number of containers in the Pod that are Ready over the total number of containers in the Pod. A container is considered Ready when its readiness probe (if configured) indicates readiness; otherwise it is typically considered Ready once the container is running and available to serve traffic.

So `1/2` means 1 container is ready out of 2 containers in that Pod.

***

## Delete the `webapp` pod

Delete the Pod:

```bash theme={null}
kubectl delete pod webapp
```

Expected output:

```console theme={null}
$ kubectl delete pod webapp
pod "webapp" deleted
```

***

## Create a new pod named `redis` with a wrong image name (redis123) using a pod YAML

You can generate a Pod YAML using `kubectl run` with `--dry-run=client -o yaml`. Note: the older `--dry-run` without a value is deprecated — use `--dry-run=client`.

Generate YAML to stdout:

```bash theme={null}
kubectl run redis --image=redis123 --dry-run=client -o yaml
```

Example YAML output:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  creationTimestamp: null
  labels:
    run: redis
  name: redis
spec:
  containers:
  - image: redis123
    name: redis
    resources: {}
  dnsPolicy: ClusterFirst
  restartPolicy: Always
status: {}
```

Save to a file:

```bash theme={null}
kubectl run redis --image=redis123 --dry-run=client -o yaml > redis.yaml
```

Create the pod from the YAML:

```bash theme={null}
kubectl create -f redis.yaml
```

Expected:

```console theme={null}
$ kubectl create -f redis.yaml
pod/redis created
```

Because the image name `redis123` is invalid (it doesn't exist), the Pod will show an image pull error:

```console theme={null}
$ kubectl get pods
NAME                    READY   STATUS        RESTARTS   AGE
newpods-pnnx8           1/1     Running       0          8m16s
newpods-llstt           1/1     Running       0          8m16s
newpods-k87fx           1/1     Running       0          8m16s
nginx                   1/1     Running       0          8m22s
redis                   0/1     ErrImagePull  0          10s
```

***

## Fix the `redis` pod image to `redis` and get it running

You have several options to fix the image:

1. Update the Pod image imperatively:

```bash theme={null}
kubectl set image pod/redis redis=redis
```

This updates the container image on the single Pod.

2. Fix the YAML and reapply. Edit `redis.yaml` to use `redis` (instead of `redis123`):

redis.yaml (updated):

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  creationTimestamp: null
  labels:
    run: redis
  name: redis
spec:
  containers:
  - image: redis
    name: redis
    resources: {}
  dnsPolicy: ClusterFirst
  restartPolicy: Always
status: {}
```

Apply the change:

```bash theme={null}
kubectl apply -f redis.yaml
```

Or replace the Pod (delete & recreate):

```bash theme={null}
kubectl delete pod redis
kubectl create -f redis.yaml
```

After fixing the image, verify the Pod status:

```console theme={null}
$ kubectl get pods
NAME                    READY   STATUS    RESTARTS   AGE
newpods-pnnx8           1/1     Running   0          9m
newpods-llstt           1/1     Running   0          9m
newpods-k87fx           1/1     Running   0          9m
nginx                   1/1     Running   0          9m
redis                   1/1     Running   0          30s
```

Now the `redis` pod should be in the `Running` state with `1/1` ready.

***

This completes the lab. Hit the End Lab button when finished.

## Links and references

* [Kubernetes Documentation](https://kubernetes.io/docs/)
* [Kubectl Cheat Sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)
* [Docker Hub](https://hub.docker.com/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/b7461b35-9ba1-4d83-afb8-b2bf9db7d9ae)
