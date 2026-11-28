# Lab Solution Imperative Commands optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Lab-Solution-Imperative-Commands-optional/page.md

> Hands-on lab teaching imperative kubectl commands to create and expose Pods, Deployments, Services and Namespaces for quick Kubernetes resource management.

This lab walks through practical, imperative kubectl commands to create and expose Kubernetes objects quickly. Follow the tasks in order to practice creating Pods, Deployments, Services, and Namespaces using kubectl’s imperative subcommands.

Note: The behavior of `kubectl run` has changed across versions. Some kubectl releases create a Deployment by default; others create a Pod. If your `kubectl` creates a Deployment but you need a Pod, add `--restart=Never`. To explicitly create a Deployment, omit `--restart` or use `kubectl create deployment`. See the Kubernetes docs for version-specific behavior.

***

Quick reference — commands used in this lab:

| Task | Resource created | Example command |
| - | - | - |
| Create a Pod | Pod | `kubectl run nginx-pod --image=nginx:alpine` |
| Pod with label | Pod | `kubectl run redis --image=redis:alpine --labels="tier=db"` |
| ClusterIP Service | Service | `kubectl expose pod redis --port=6379 --name=redis-service` |
| Deployment with replicas | Deployment | `kubectl create deployment webapp --image=kodekloud/webapp-color --replicas=3` |
| Pod with containerPort | Pod | `kubectl run custom-nginx --image=nginx --port=8080` |
| Namespace | Namespace | `kubectl create namespace devns` |
| Namespaced Deployment | Deployment (namespace) | `kubectl create deployment redis-deploy --image=redis --replicas=2 -n devns` |
| Pod + ClusterIP Service (single step) | Pod + Service | `kubectl run httpd --image=httpd:alpine --port=80 --expose=true` |

For more background on kubectl command patterns and object types, see: [Kubernetes Concepts — Workloads and Services](https://kubernetes.io/docs/concepts/).

***

## 1) Create a Pod named nginx-pod using the nginx:alpine image

Command:

```bash theme={null}
kubectl run nginx-pod --image=nginx:alpine
```

Expected output:

```text theme={null}
pod/nginx-pod created
```

Explanation: This creates a Pod resource named `nginx-pod` that runs the `nginx:alpine` container image.

***

## 2) Deploy a Redis pod using the redis:alpine image with label tier=db

Use `--labels` to attach labels at creation time:

```bash theme={null}
kubectl run redis --image=redis:alpine --labels="tier=db"
```

Expected output:

```text theme={null}
pod/redis created
```

Explanation: The Pod receives the label `tier=db`, which is useful as a Service selector to route traffic to this Pod.

***

## 3) Create a ClusterIP Service named redis-service that exposes port 6379

A Service can be created with `kubectl create service` or `kubectl expose`. `kubectl expose` is convenient because it can automatically use the Pod labels to set the Service selector.

Command:

```bash theme={null}
kubectl expose pod redis --port=6379 --name=redis-service
```

Expected output:

```text theme={null}
service/redis-service exposed
```

Verify the Service:

```bash theme={null}
kubectl get svc redis-service
```

Sample output:

```text theme={null}
NAME            TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)     AGE
redis-service   ClusterIP   10.43.56.187    <none>        6379/TCP    12s
```

Describe the Service to confirm the selector and endpoints:

```bash theme={null}
kubectl describe svc redis-service
```

Sample (abridged) output:

```text theme={null}
Name:              redis-service
Namespace:         default
Selector:          tier=db
Type:              ClusterIP
IP:                10.43.56.187
Port:              <unset>  6379/TCP
TargetPort:        6379/TCP
Endpoints:         10.42.0.10:6379
Session Affinity:  None
Events:            <none>
```

Explanation: `kubectl expose` detected the Pod’s `tier=db` label and used it as the Service selector. The Service endpoints show the Pod IP(s) that match the selector.

Reminder: The `--port` flag (used with `kubectl run` or `kubectl expose`) sets the container's `containerPort` in the Pod spec — it does not automatically publish the port outside the cluster. To make a Service route traffic, you must create or expose a Service that targets that port.

***

## 4) Create a Deployment named webapp with 3 replicas

Create the Deployment:

```bash theme={null}
kubectl create deployment webapp --image=kodekloud/webapp-color --replicas=3
```

Expected output:

```text theme={null}
deployment.apps/webapp created
```

Check the Deployment status:

```bash theme={null}
kubectl get deploy webapp
```

Sample output (after pods are up):

```text theme={null}
NAME     READY   UP-TO-DATE   AVAILABLE   AGE
webapp   3/3     3            3           30s
```

Tip: If you see `0/3` initially, wait a few seconds and re-run `kubectl get deploy webapp` until pods become `READY`.

***

## 5) Create a Pod named custom-nginx using nginx and set container port 8080

Use `--port` to populate the Pod's `containerPort` field:

```bash theme={null}
kubectl run custom-nginx --image=nginx --port=8080
```

Expected output:

```text theme={null}
pod/custom-nginx created
```

Explanation: The `--port` flag sets the `containerPort` in the Pod spec. That alone does not create a Service — use `kubectl expose` or `kubectl create service` to route traffic to this port.

***

## 6) Create a namespace named devns

Command:

```bash theme={null}
kubectl create namespace devns
```

Expected output:

```text theme={null}
namespace/devns created
```

Explanation: Namespaces provide logical separation for resources in the cluster.

***

## 7) Create a Deployment named redis-deploy in the devns namespace with 2 replicas

Target the `devns` namespace using `-n` or `--namespace`:

```bash theme={null}
kubectl create deployment redis-deploy --image=redis --replicas=2 -n devns
```

Expected output:

```text theme={null}
deployment.apps/redis-deploy created
```

Verify:

```bash theme={null}
kubectl get deployment -n devns
```

Sample output:

```text theme={null}
NAME           READY   UP-TO-DATE   AVAILABLE   AGE
redis-deploy   2/2     2            2           12s
```

Explanation: This creates the Deployment inside the `devns` namespace rather than `default`.

***

## 8) Create a Pod named httpd (httpd:alpine) and create a ClusterIP Service of the same name targeting port 80, using as few steps as possible

You can create a Pod and a matching ClusterIP Service in one step with `kubectl run` plus `--expose` (requires `--port`):

```bash theme={null}
kubectl run httpd --image=httpd:alpine --port=80 --expose=true
```

Expected output (both created):

```text theme={null}
pod/httpd created
service/httpd exposed
```

Verify the Pod and Service:

```bash theme={null}
kubectl get pods httpd
kubectl get svc httpd
```

Describe the Service to confirm selector and endpoint:

```bash theme={null}
kubectl describe svc httpd
```

Sample (abridged) output:

```text theme={null}
Name:              httpd
Namespace:         default
Selector:          run=httpd
Type:              ClusterIP
IP:                10.43.x.y
Port:              <unset>  80/TCP
TargetPort:        80/TCP
Endpoints:         10.42.x.z:80
```

Explanation: The command creates a Pod named `httpd` and an internal ClusterIP Service named `httpd` that forwards to port `80` on the Pod.

***

If you need a Service with a specific selector or a different target port, you can:

* Use `kubectl create service` with explicit flags, or
* Generate YAML (`--dry-run=client -o yaml`), edit it, then apply.

For quick tasks, `kubectl expose` or `--expose` on `kubectl run` is often the fastest approach.

Further reading and references:

* Kubernetes Services: [https://kubernetes.io/docs/concepts/services-networking/service/](https://kubernetes.io/docs/concepts/services-networking/service/)
* kubectl cheat sheet: [https://kubernetes.io/docs/reference/kubectl/cheatsheet/](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)
* Deployments: [https://kubernetes.io/docs/concepts/workloads/controllers/deployment/](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/6d08e202-199d-455a-bbec-b3ed24e7e2ce)
