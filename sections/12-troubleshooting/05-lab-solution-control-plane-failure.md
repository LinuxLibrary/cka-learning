# Lab Solution Control Plane Failure

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Troubleshooting/Lab-Solution-Control-Plane-Failure/page.md

> Troubleshooting Kubernetes control plane failures by fixing static pod manifests for kube-scheduler and kube-controller-manager so scheduling and deployment scaling resume normally

In this lesson we troubleshoot a broken Kubernetes cluster where an application Deployment never becomes ready. We'll inspect control plane components (kube-scheduler and kube-controller-manager), correct errors in static Pod manifests, and verify the application can scale normally after fixes.

Tip: Create a short alias for kubectl and enable shell autocompletion to speed up commands while troubleshooting.

Quick setup for the shell:

```bash theme={null}
# Create a short alias
alias k=kubectl

# Enable kubectl autocompletion for bash in the current shell
source <(kubectl completion bash)

# Persist kubectl autocompletion for future shells (bash)
echo "source <(kubectl completion bash)" >> ~/.bashrc
complete -F __start_kubectl k

# For zsh users:
# source <(kubectl completion zsh)
```

Recommended references:

* Kubernetes concepts: [https://kubernetes.io/docs/concepts/overview/what-is-kubernetes/](https://kubernetes.io/docs/concepts/overview/what-is-kubernetes/)
* Static Pod manifests: [https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/](https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/)

***

## 1) Symptom: Application Pod is Pending (unscheduled)

Start by checking node and Deployment status:

```bash theme={null}
k get nodes
k get deploy
```

Example `kubectl get deploy` output (relevant lines):

```text theme={null}
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
app    0/1     1            0           4m34s
```

Describe the Deployment to view replica conditions and events:

```bash theme={null}
k describe deploy app
```

Key excerpt you might see:

```text theme={null}
Replicas:  1 desired | 1 updated | 1 total | 0 available | 1 unavailable
Conditions:
  Available   False  MinimumReplicasUnavailable
Events:
  Normal  ScalingReplicaSet  4m54s  deployment-controller  Scaled up replica set app-586bddbc54 to 1
```

Inspect the ReplicaSet and Pod that the Deployment created:

```bash theme={null}
k get rs
k describe rs app-586bddbc54
k get pods
k describe pod app-586bddbc54-hc779
```

If the Pod is `Pending` with `Node: <none>`, it means the Pod has not been scheduled — scheduling is kube-scheduler's responsibility.

Check the kube-system namespace for scheduler health:

```bash theme={null}
k get pods -n kube-system
```

Example problematic scheduler Pod:

```text theme={null}
NAME                                   READY   STATUS             RESTARTS   AGE
kube-scheduler-controlplane            0/1     CrashLoopBackOff   6          6m28s
```

Describe the scheduler Pod to find the crash reason:

```bash theme={null}
k describe pod kube-scheduler-controlplane -n kube-system
```

A common error in the container status:

```text theme={null}
Message: OCI runtime create failed: starting container process caused: exec: "kube-schedulerrr": executable file not found in $PATH: unknown
Exit Code: 127
```

This indicates the kube-scheduler static Pod manifest contains a typo in the `command` (executable name).

Static Pod manifests live on the host at:

```text theme={null}
/etc/kubernetes/manifests/kube-scheduler.yaml
```

Open that file and inspect the container `command`. Example incorrect manifest snippet:

```yaml theme={null}
# /etc/kubernetes/manifests/kube-scheduler.yaml  (incorrect)
containers:
- command:
  - kube-schedulerrrr
  - --authentication-kubeconfig=/etc/kubernetes/scheduler.conf
  - --authorization-kubeconfig=/etc/kubernetes/scheduler.conf
  - --bind-address=127.0.0.1
  - --kubeconfig=/etc/kubernetes/scheduler.conf
  - --leader-elect=true
  - --port=0
  image: k8s.gcr.io/kube-scheduler:v1.20.0
  name: kube-scheduler
  ...
```

Correct the typo (use `kube-scheduler`), save the file, and kubelet will automatically recreate the Pod from the updated manifest:

```yaml theme={null}
# /etc/kubernetes/manifests/kube-scheduler.yaml  (corrected)
containers:
- command:
  - kube-scheduler
  - --authentication-kubeconfig=/etc/kubernetes/scheduler.conf
  - --authorization-kubeconfig=/etc/kubernetes/scheduler.conf
  - --bind-address=127.0.0.1
  - --kubeconfig=/etc/kubernetes/scheduler.conf
  - --leader-elect=true
  - --port=0
  image: k8s.gcr.io/kube-scheduler:v1.20.0
  name: kube-scheduler
  ...
```

Verify the scheduler restarts cleanly:

```bash theme={null}
k get pods -n kube-system
k logs kube-scheduler-controlplane -n kube-system
```

Once kube-scheduler is `Running` and `Ready`, it will assign unscheduled Pods to nodes and the application Pod should transition out of `Pending`.

Warning: When editing static Pod manifests on control plane hosts, ensure syntax is valid YAML and paths match the node filesystem. kubelet will manage restarts automatically; a malformed file can prevent the component from coming back up.

***

## 2) Symptom: Scaling the Deployment does not add replicas

Attempting to scale the Deployment:

```bash theme={null}
k scale deployment app --replicas=2
k get deploy app
k get pods
```

But the Deployment still shows fewer Pods than desired:

```text theme={null}
NAME  READY  UP-TO-DATE  AVAILABLE
app   1/2    1          1
```

Scaling and ReplicaSet reconciliation are performed by the kube-controller-manager. Check its Pod status:

```bash theme={null}
k get pods -n kube-system
```

If the controller manager Pod is in `CrashLoopBackOff`, inspect it:

```bash theme={null}
k describe pod kube-controller-manager-controlplane -n kube-system
k logs kube-controller-manager-controlplane -n kube-system
```

A frequent error is a missing kubeconfig file:

```text theme={null}
stat /etc/kubernetes/controller-manager-XXXX.conf: no such file or directory
```

Open the static Pod manifest for the controller manager on the host:

```text theme={null}
/etc/kubernetes/manifests/kube-controller-manager.yaml
```

Check the `--kubeconfig` argument in the command args. Example incorrect line:

```yaml theme={null}
- --kubeconfig=/etc/kubernetes/controller-manager-XXXX.conf
```

If the actual kubeconfig file is `/etc/kubernetes/controller-manager.conf`, update the manifest to point to the correct file:

```yaml theme={null}
# /etc/kubernetes/manifests/kube-controller-manager.yaml (corrected)
- --kubeconfig=/etc/kubernetes/controller-manager.conf
```

Save the manifest; kubelet will restart the controller manager Pod. Watch its status:

```bash theme={null}
k get pods -n kube-system -w
```

When the kube-controller-manager reaches `Running` and `Ready`, it will process scaling operations and create new Pods for the Deployment.

***

## 3) Symptom: Controller manager still failing to reconcile (missing certs volume)

If the controller manager is still unable to reconcile objects despite fixing the kubeconfig, check its logs again:

```bash theme={null}
k logs kube-controller-manager-controlplane -n kube-system
```

You might see an error like:

```text theme={null}
unable to load client CA file "/etc/kubernetes/pki/ca.crt": open /etc/kubernetes/pki/ca.crt: no such file or directory
```

Verify the PKI file exists on the host:

```bash theme={null}
ls -l /etc/kubernetes/pki/ca.crt
```

If the host file exists but the controller manager Pod cannot access it, inspect the `volumeMounts` and `volumes` in `/etc/kubernetes/manifests/kube-controller-manager.yaml`. Example problematic configuration:

```yaml theme={null}
volumeMounts:
- mountPath: /etc/kubernetes/pki
  name: k8s-certs
  readOnly: true
- mountPath: /etc/kubernetes/controller-manager.conf
  name: kubeconfig
  readOnly: true
...
volumes:
- hostPath:
    path: /etc/kubernetes/WRONG-PKI-DIRECTORY
    type: DirectoryOrCreate
  name: k8s-certs
- hostPath:
    path: /etc/kubernetes/controller-manager.conf
    type: FileOrCreate
  name: kubeconfig
...
```

If you see an incorrect host path such as `/etc/kubernetes/WRONG-PKI-DIRECTORY` for the `k8s-certs` volume, correct it to the actual PKI directory on the host (`/etc/kubernetes/pki`):

```yaml theme={null}
# /etc/kubernetes/manifests/kube-controller-manager.yaml (corrected)
volumes:
- hostPath:
    path: /etc/kubernetes/pki
    type: DirectoryOrCreate
  name: k8s-certs
- hostPath:
    path: /etc/kubernetes/controller-manager.conf
    type: FileOrCreate
  name: kubeconfig
...
```

Save the manifest and let kubelet restart the controller manager. Confirm it reaches `Running` and `Ready`:

```bash theme={null}
k get pods -n kube-system
k logs kube-controller-manager-controlplane -n kube-system
```

Once the controller manager can read required certificates and kubeconfig, it will resume reconciling Deployments and ReplicaSets.

***

## 4) Verify the application now scales correctly

After fixing:

* kube-scheduler command typos,
* kube-controller-manager `--kubeconfig` path,
* any incorrect `hostPath` mounts for certificates,

verify the Deployment scales as expected:

```bash theme={null}
# Scale the deployment to 3 replicas
k scale deployment app --replicas=3

# Check status
k get deploy app
k get pods
k describe deploy app
```

Expected result: the Deployment reaches the desired replica count (for example, `3/3 READY`) and all Pods are in `Running` state.

***

## Troubleshooting checklist (summary)

| Area | Responsibility / Symptom | Checks & Fixes |
| - | - | - |
| Pod Pending (Node: \<none>) | Scheduling by kube-scheduler | `k get pods -n kube-system` → if scheduler CrashLoopBackOff, inspect `/etc/kubernetes/manifests/kube-scheduler.yaml` for wrong `command` or args |
| Deployment scaling not applied | kube-controller-manager reconciliation | `k get pods -n kube-system` → if controller CrashLoopBackOff, check `/etc/kubernetes/manifests/kube-controller-manager.yaml` `--kubeconfig` path and `volume` mounts |
| Missing cert files | Controller cannot authenticate to API | Verify host PKI files exist (`/etc/kubernetes/pki`) and static Pod `hostPath` volumes point to correct paths |
| Static Pod manifest edits | kubelet-managed static Pods | Edit manifests on control plane hosts; kubelet auto-recreates Pods on file change |
| General | Fast CLI tips | Use `alias k=kubectl` and enable shell completion for faster iteration |

***

Final notes

* Always inspect `kubectl describe` and `kubectl logs` for component-level errors.
* When editing static Pod manifests, prefer small, well-validated edits and monitor `kubectl get pods -n kube-system` until control plane components are healthy.
* If multiple control plane hosts exist, ensure files and mounts are consistent across all control plane nodes.

Relevant links:

* [Kubernetes Static Pods](https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/)
* [kube-scheduler reference](https://kubernetes.io/docs/reference/command-line-tools-reference/kube-scheduler/)
* [kube-controller-manager reference](https://kubernetes.io/docs/reference/command-line-tools-reference/kube-controller-manager/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/aff99955-65fd-443e-950f-3b25d3311bc2/lesson/fc5a8518-bca2-44b2-b36b-3b6e93524686)
