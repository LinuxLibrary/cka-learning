# Lab Solution Multiple Scheduler

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Lab-Solution-Multiple-Scheduler/page.md

> Adding a second kube-scheduler to an existing Kubernetes cluster and using it to schedule pods via a custom schedulerName

In this lab you'll add a second kube-scheduler to an existing Kubernetes cluster and use it to schedule a Pod. The overall flow:

* Inspect the control-plane kube-scheduler to determine the exact scheduler image version.
* Create a scheduler configuration (ConfigMap) for the new scheduler.
* Deploy a Pod that runs a second kube-scheduler process using the same scheduler image.
* Verify by creating a test Pod that requests the new scheduler via `schedulerName`.

Below are the step-by-step commands, manifests, and verification steps.

***

## 1) Locate the default kube-scheduler Pod and its image

List pods in the `kube-system` namespace and inspect the kube-scheduler Pod to discover the image tag used by the control-plane scheduler:

```bash theme={null}
# List pods in kube-system (or across all namespaces)
kubectl get pods -n kube-system

# Inspect the control-plane kube-scheduler Pod and extract the Image line
kubectl describe pod kube-scheduler-controlplane -n kube-system | grep Image
```

Example output (this is the image you should reuse for the custom scheduler):

```text theme={null}
Image: k8s.gcr.io/kube-scheduler:v1.23.0
```

Use the exact kube-scheduler image version used by the control-plane scheduler. Mismatched versions can cause incompatibilities between scheduler behavior and the control plane.

***

## 2) ServiceAccount and RBAC (verify before deploying)

This lab assumes a ServiceAccount and corresponding RBAC binding for the custom scheduler are already present in `kube-system`. Verify the ServiceAccount exists:

```bash theme={null}
kubectl get sa my-scheduler -n kube-system
```

Example output:

```text theme={null}
NAME         SECRETS   AGE
my-scheduler 1         26s
```

If the ServiceAccount or RBAC (ClusterRole/ClusterRoleBinding) for the scheduler is missing, the scheduler will not be able to watch pods or perform bindings. Ensure you create a ClusterRole that allows the scheduler to `list`, `watch`, and `get` pods, and a ClusterRoleBinding that binds it to your `my-scheduler` ServiceAccount.

***

## 3) Create the scheduler configuration ConfigMap

Prepare a kube-scheduler configuration file. Example contents (this file is provided at `/root/my-scheduler-config.yaml` in the lab environment):

```yaml theme={null}
apiVersion: kubescheduler.config.k8s.io/v1beta2
kind: KubeSchedulerConfiguration
profiles:
  - schedulerName: my-scheduler
leaderElection:
  leaderElect: false
```

Create a ConfigMap from that config file in the `kube-system` namespace:

```bash theme={null}
kubectl create configmap my-scheduler-config \
  --from-file=/root/my-scheduler-config.yaml -n kube-system
```

Verify the ConfigMap exists:

```bash theme={null}
kubectl get configmap my-scheduler-config -n kube-system
```

Example output:

```text theme={null}
NAME                 DATA   AGE
my-scheduler-config  1      17s
```

This ConfigMap will be mounted into the scheduler Pod and referenced via the kube-scheduler `--config` flag.

***

## 4) Deploy the additional scheduler Pod

A Pod manifest is provided at `/root/my-scheduler.yaml`. Update it to use the exact kube-scheduler image discovered in step 1.

Final `my-scheduler.yaml`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  labels:
    run: my-scheduler
  name: my-scheduler
  namespace: kube-system
spec:
  serviceAccountName: my-scheduler
  containers:
  - command:
    - /usr/local/bin/kube-scheduler
    - --config=/etc/kubernetes/my-scheduler/my-scheduler-config.yaml
    image: k8s.gcr.io/kube-scheduler:v1.23.0
    livenessProbe:
      httpGet:
        path: /healthz
        port: 10259
        scheme: HTTPS
      initialDelaySeconds: 15
    name: kube-second-scheduler
    readinessProbe:
      httpGet:
        path: /healthz
        port: 10259
        scheme: HTTPS
    resources:
      requests:
        cpu: "0.1"
    securityContext:
      privileged: false
    volumeMounts:
    - name: config-volume
      mountPath: /etc/kubernetes/my-scheduler
  hostNetwork: false
  hostPID: false
  volumes:
  - name: config-volume
    configMap:
      name: my-scheduler-config
```

Create the Pod:

```bash theme={null}
kubectl create -f /root/my-scheduler.yaml
```

Verify the Pod is running in the `kube-system` namespace:

```bash theme={null}
kubectl get pods -n kube-system
```

Example output (the new scheduler Pod is present and Running):

```text theme={null}
NAME                                           READY   STATUS    RESTARTS   AGE
coredns-...                                    1/1     Running   0          11m
...
kube-scheduler-controlplane                     1/1     Running   0          11m
my-scheduler                                     1/1     Running   0          7s
```

Notes:

* The custom scheduler Pod runs the kube-scheduler binary and reads configuration from the mounted file `/etc/kubernetes/my-scheduler/my-scheduler-config.yaml`.
* The liveness/readiness probes target the scheduler health endpoint on port `10259` using HTTPS.

***

## 5) Create and schedule a Pod using the custom scheduler

To instruct Kubernetes to use the new scheduler for a Pod, set `schedulerName` in the Pod manifest to `my-scheduler`.

Example `nginx` Pod manifest:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: nginx-customsched
spec:
  schedulerName: my-scheduler
  containers:
  - name: nginx
    image: nginx:1.21
    ports:
    - containerPort: 80
```

Create the Pod:

```bash theme={null}
kubectl apply -f nginx-customsched.yaml
```

Verify scheduling and status:

```bash theme={null}
kubectl get pod nginx-customsched
kubectl describe pod nginx-customsched
```

If the custom scheduler has the required RBAC to bind pods and is functioning properly, the Pod should transition to the Running state. If it remains Pending:

* Check events: `kubectl describe pod nginx-customsched` (look for "Scheduled" or scheduling errors).
* Review the custom scheduler logs: `kubectl logs my-scheduler -n kube-system`.
* Confirm the scheduler Pod has access to the API and the necessary RBAC permissions.

***

## Quick reference table

| Step | Purpose | Key command / manifest |
| - | - | - |
| 1 | Determine control-plane kube-scheduler image | `kubectl describe pod kube-scheduler-controlplane -n kube-system \| grep Image` |
| 2 | Verify ServiceAccount/RBAC for custom scheduler | `kubectl get sa my-scheduler -n kube-system` |
| 3 | Create scheduler config ConfigMap | `kubectl create configmap my-scheduler-config --from-file=/root/my-scheduler-config.yaml -n kube-system` |
| 4 | Deploy additional scheduler Pod | `kubectl create -f /root/my-scheduler.yaml` |
| 5 | Schedule a Pod with the custom scheduler | Add `schedulerName: my-scheduler` to Pod manifest and `kubectl apply -f ...` |

***

## Troubleshooting tips

* If the custom scheduler Pod fails to start, check `kubectl describe pod my-scheduler -n kube-system` and `kubectl logs my-scheduler -n kube-system`.
* If pods requesting `schedulerName: my-scheduler` are stuck in Pending, inspect events and scheduler logs to determine if the scheduler is receiving bind requests or being blocked by RBAC.
* Ensure the scheduler image version matches the control-plane scheduler to avoid API/behavior mismatches.

***

## Links and references

* [Kubernetes Scheduler Concepts](https://kubernetes.io/docs/concepts/scheduling-eviction/kubernetes-scheduler/)
* [kube-scheduler Configuration Reference](https://kubernetes.io/docs/reference/config-api/kube-scheduler-config.k8s.io/v1beta2/)
* [Kubernetes RBAC Guide](https://kubernetes.io/docs/reference/access-authn-authz/rbac/)

That completes the lab steps to add a second scheduler and run a Pod using it.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/d23e904d-4172-4665-b776-57ed44964755)
