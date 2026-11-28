# Lab Solution Init Containers Optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Lab-Solution-Init-Containers-Optional/page.md

> Hands-on lab demonstrating Kubernetes init containers, including identifying and inspecting pods and logs, adding init containers, and debugging and fixing failing init containers.

This lab demonstrates how init containers work in Kubernetes. You'll learn how to:

* Identify pods that include init containers
* Inspect init container states and logs
* Add an init container to an existing pod
* Debug and fix a failing init container

## 1) Identify which pod has an init container

List pods in the cluster:

```bash theme={null}
controlplane ~ ➜  k get pods
NAME     READY   STATUS    RESTARTS   AGE
red      1/1     Running   0          23s
green    2/2     Running   0          23s
blue     1/1     Running   0          23s
```

Note: `kubectl get pods` provides a concise summary but does not show init containers. To view init containers and their states, use `kubectl describe pod <pod-name>`.

`kubectl get pods` summarizes containers but does not show init containers. Use `kubectl describe pod <pod-name>` to inspect init containers and their states.

Describing the `blue` pod reveals an Init Containers section:

Example excerpt from `kubectl describe pod blue` (condensed):

```bash theme={null}
Status:       Running
IP:           10.42.0.11

Init Containers:
  init-myservice:
    Image:         busybox
    Command:
      sh -c sleep 5
    State:         Terminated
      Reason:      Completed
      Exit Code:   0
    Ready:         True

Containers:
  blue-container:
    Image:         busybox:1.28
    Command:
      sh -c echo The app is running! && sleep 3600
    State:         Running
```

Answer: the `blue` pod has an init container named `init-myservice`. Its image is `busybox` and its state shows `Terminated` with `Reason: Completed` and `Exit Code: 0`, indicating the init container ran successfully and exited before the main container started.

## 2) Inspecting a pod with multiple init containers

A pod `purple` shows `Init:0/2` in `kubectl get pods`:

```bash theme={null}
controlplane ~ ➜ k get pod purple
NAME     READY   STATUS     RESTARTS   AGE
purple   0/1     Init:0/2   0          11s
```

Describing `purple` shows two init containers and the pod remains in `Pending` until both init containers complete:

```bash theme={null}
controlplane ~ ➜ k describe pod purple
Status:       Pending
IP:           10.42.0.12

Init Containers:
  warm-up-1:
    Image:   busybox:1.28
    Command: sh -c sleep 600
    State:   Running
    Ready:   False

  warm-up-2:
    Image:   busybox:1.28
    Command: sh -c sleep 1200
    State:   Waiting
      Reason: PodInitializing
    Ready:   False

Containers:
  purple-container:
    Image:   busybox:1.28
    Command: sh -c echo The app is running! && sleep 3600
    State:   Waiting
      Reason: PodInitializing

Conditions:
  Initialized   False
  Ready         False
```

Because init containers run sequentially, the total delay before the application container starts equals the sum of the init containers' durations (in this example, 10 + 20 = 30 minutes), and the pod will show `Init:X/Y` until all init containers complete.

Quick reference — pod init summary:

| Pod | Init Containers | Status Notes |
| - | - | - |
| red | none | Running (no init containers) |
| green | none | Running (two regular containers) |
| blue | 1 (init-myservice) | Init container completed successfully |
| purple | 2 (warm-up-1, warm-up-2) | Pod Pending until both init containers finish |

## 3) Add an init container to an existing pod (red)

Task: update the `red` pod to include an init container that uses the `busybox` image and sleeps for 20 seconds.

Because many pod fields are immutable, the typical approach is to edit the pod manifest and recreate the pod. Add an `initContainers` section like this:

```yaml theme={null}
initContainers:
- name: busybox-init
  image: busybox
  imagePullPolicy: IfNotPresent
  command: ["sh", "-c", "sleep 20"]
```

Apply the updated manifest with your preferred workflow (for example, `kubectl apply -f red-pod.yaml` after deleting the old pod) and then verify:

* The pod restarts
* The init container runs and completes before the main application container starts
* `kubectl describe pod red` shows the init container as `Terminated` / `Completed` with `Exit Code: 0`

Some pod fields cannot be changed in-place. If you modify immutable fields (for example, container images in certain contexts), you may need to delete and recreate the pod or use `kubectl replace --force -f <file>` carefully. Always ensure this is safe for your environment.

## 4) Debug and fix a failing init container (orange)

A pod `orange` is stuck with `Init:CrashLoopBackOff`. First check the pod status:

```bash theme={null}
controlplane ~ ➜  k get pod orange
NAME     READY   STATUS                  RESTARTS   AGE
orange   0/1     Init:CrashLoopBackOff   1 (12s ago) 15s
```

Describe the pod to inspect the failing init container:

```bash theme={null}
controlplane ~ ➜  k describe pod orange
Status:    Pending
IP:        10.42.0.14

Init Containers:
  init-myservice:
    Image:   busybox
    Command:
      sh -c sleeeep 2;
    State:   Terminated
      Reason:    Error
      Exit Code: 127
    Last State:
      Reason: Error
      Exit Code: 127
```

Because the main container hasn't started, `kubectl logs orange` returns an error:

```bash theme={null}
controlplane ~ ➜ k logs orange
Error from server (BadRequest): container "orange-container" in pod "orange" is waiting to start: PodInitializing
```

Inspect the init container logs directly using the `-c` flag to specify the init container:

```bash theme={null}
controlplane ~ ➜  k logs orange -c init-myservice
sh: sleeep: not found
```

The logs show a typo: `sleeeep` instead of `sleep`. The shell returned "not found", causing the init container to exit with code 127 and enter CrashLoopBackOff.

Fix the typo by editing the pod manifest (or replacing the pod) and updating the init container command to `sleep 2;`:

```yaml theme={null}
initContainers:
- name: init-myservice
  image: busybox
  imagePullPolicy: Always
  command: ["sh", "-c", "sleep 2;"]
```

After applying the corrected manifest and recreating the pod, the init container completes and the application container starts:

```bash theme={null}
controlplane ~ ➜ k describe pod orange
Status:    Running
IP:        10.42.0.15

Init Containers:
  init-myservice:
    Image:   busybox
    Command: sh -c sleep 2;
    State:   Terminated
      Reason:    Completed
      Exit Code: 0

Containers:
  orange-container:
    Image:   busybox:1.28
    State:   Running

controlplane ~ ➜ k get pods orange
NAME     READY   STATUS    RESTARTS   AGE
orange   1/1     Running   0          27s
```

Summary: The init container failed due to a typo in the command. Correcting the command allowed the init container to exit with `Exit Code: 0`, after which the main application started normally.

## References

* [Kubernetes init containers concept](https://kubernetes.io/docs/concepts/workloads/pods/init-containers/)
* kubectl commands:
  * `kubectl describe pod <pod-name>`
  * `kubectl logs <pod-name> -c <container-name>`
  * `kubectl apply -f <manifest.yaml>`
  * `kubectl delete pod <pod-name>` (to recreate pods when necessary)

This concludes the init containers lab.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/e49fcabb-1859-4f44-aa0d-dabeadfeddd5)
