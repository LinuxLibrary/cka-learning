# Application Failure

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Troubleshooting/Application-Failure/page.md

> A concise troubleshooting workflow to diagnose Kubernetes application failures by checking user endpoints, Services, pods, logs, and datastore, with commands and common pitfalls.

In previous lessons you've practiced targeted troubleshooting techniques. This article consolidates those techniques into a concise, repeatable workflow for diagnosing application failures in Kubernetes. Follow the checklist below to quickly isolate whether the problem is at the user-facing frontend, the service layer, the backing pods, or the datastore.

Start by mapping your application topology. In this example we have a simple two‑tier app: a web frontend and a database backend. The DB pod hosts the database and is exposed to the web server via a DB Service. The web pod hosts the application and is exposed to users via a web Service.

Before you run commands, draw a small topology diagram showing how components connect (user → web Service → web Pod → DB Service → DB Pod). This reduces guesswork and helps decide whether to begin at the frontend or backend based on symptoms.

A small visual of the dependency chain looks like this:

![A vertical service-dependency diagram titled "Checking Dependent Service" showing DB at the bottom, DB-Service, WEB, WEB-Service, and a user icon at the top connected by arrows. The graphic uses colored shapes (circles and triangles) to represent each component.](https://mintcdn.com/kodekloud-c4ac6d9a/tjRpKfuaPvPcAVKO/images/Certified-Kubernetes-Administrator-CKA/Troubleshooting/Application-Failure/checking-dependent-service-diagram.jpg?fit=max\&auto=format\&n=tjRpKfuaPvPcAVKO\&q=85\&s=d9f7856cae9ccef4404400448cf8b6d1)

## Troubleshooting checklist (ordered)

Work through these steps until you find the root cause. Start at the user-facing end if users report the application is inaccessible.

### 1) Test the user-facing endpoint

* From outside the cluster test Node IP + NodePort (NodePort Service) or an external load balancer URL:

```bash theme={null}
# Example: curl the NodePort
curl http://<node-ip>:<node-port>
```

* From inside the cluster, curl the Service ClusterIP or Service DNS name:

```bash theme={null}
# Example: curl the Service ClusterIP from another pod
kubectl exec -it debug-pod -- curl http://10.96.0.156:8080
```

Example curl failure:

```bash theme={null}
$ curl http://<node-ip>:31672
curl: (7) Failed to connect to <node-ip> port 31672: Connection timed out
```

If this fails, note the error (timeout, connection refused, 5xx, etc.) and proceed to Service checks.

### 2) Inspect the Service

* Confirm the Service has endpoints (that it discovered pods matching its selector):

```bash theme={null}
kubectl describe service web-service
```

Example output snippet:

```text theme={null}
Name:                   web-service
Namespace:              default
Selector:               name=webapp-mysql
Type:                   NodePort
IP:                     10.96.0.156
Port:                   <unset> 8080/TCP
TargetPort:             8080/TCP
NodePort:               <unset> 31672/TCP
Endpoints:              10.32.0.6:8080
```

* If `Endpoints:` is empty, verify the Service selector exactly matches the Pod labels. A label-selector mismatch is a common cause of missing endpoints.

### 3) Check the backing Pod(s)

* Ensure the pod is Running and not repeatedly restarting. Use:

```bash theme={null}
kubectl get pods
kubectl describe pod webapp-mysql
```

* Look for `CrashLoopBackOff`, restart counts, and recent events in `kubectl describe`.
* Example Pod manifest for reference:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: webapp-mysql
  labels:
    app: example-app
    name: webapp-mysql
spec:
  containers:
    - name: webapp-mysql
      image: simple-webapp-mysql
      ports:
        - containerPort: 8080
```

### 4) Read application logs

* Use `kubectl logs` to examine container output:
  * Follow logs in real time:
  ```bash theme={null}
  kubectl logs -f webapp-mysql
  ```
  * View logs from the previous crashed instance:
  ```bash theme={null}
  kubectl logs -p webapp-mysql
  ```
  * For multi-container pods:
  ```bash theme={null}
  kubectl logs webapp-mysql -c <container-name>
  ```

Example application logs:

```text theme={null}
10.32.0.1 - - [01/Apr/2019 12:51:55] "GET / HTTP/1.1" 200 -
10.32.0.1 - - [01/Apr/2019 12:51:55] "GET /static/img/success.jpg HTTP/1.1" 200 -
10.32.0.1 - - [01/Apr/2019 12:51:55] "GET /favicon.ico HTTP/1.1" 404 -
10.32.0.1 - - [01/Apr/2019 12:51:57] "GET / HTTP/1.1" 200 -
```

Logs often reveal configuration errors, missing dependencies, or port mismatches.

### 5) Move to the database layer (if web layer looks healthy)

* Repeat the Service → Pod → Logs checks for the DB Service and DB Pod.
* Look for messages indicating the DB cannot accept connections (authentication errors, missing schema migrations, out-of-memory kills, etc.).

### 6) Use describe for deeper diagnostics

* `kubectl describe` surfaces pod events, image pull errors, failed probes, and other useful messages:

```bash theme={null}
kubectl describe pods <pod-name>
```

## Quick command reference

| Task | Command |
| - | - |
| Test external access (NodePort) | `curl http://<node-ip>:<node-port>` |
| Describe a Service | `kubectl describe service web-service` |
| List pods | `kubectl get pods` |
| Describe a Pod | `kubectl describe pod webapp-mysql` |
| Follow pod logs | `kubectl logs -f webapp-mysql` |
| Previous pod logs | `kubectl logs -p webapp-mysql` |
| Exec into a pod for in-cluster tests | `kubectl exec -it <pod> -- /bin/sh` |

Common pitfalls: Service selectors that don't match pod labels, container ports misconfigured relative to Service targetPort, NetworkPolicies or firewall rules blocking traffic, and kube-proxy issues. Confirm labels, ports, and network rules before assuming application-level failures.

## Additional diagnostic tips

* If Services report endpoints but traffic still fails, check:
  * NetworkPolicies (restricting Pod-to-Pod traffic),
  * Node firewall rules and security groups,
  * kube-proxy status and mode on nodes.
* To verify connectivity from within the cluster, create a temporary debug pod (busybox, curl images) and exec into it to curl Service IPs and pod IPs.
* For troubleshooting liveness/readiness probe failures, inspect probe definitions in the Pod spec and pod events for probe failure messages.

## Links and references

* Kubernetes: Troubleshooting Applications — [https://kubernetes.io/docs/tasks/debug-application-cluster/debug-application/](https://kubernetes.io/docs/tasks/debug-application-cluster/debug-application/)
* Kubernetes Concepts: Services — [https://kubernetes.io/docs/concepts/services-networking/service/](https://kubernetes.io/docs/concepts/services-networking/service/)
* kubectl documentation — [https://kubernetes.io/docs/reference/kubectl/](https://kubernetes.io/docs/reference/kubectl/)

These steps form a concise, repeatable workflow to identify where in the stack an application failure originates. Use the diagram and checklist to guide whether to begin at the frontend or backend, and iterate until you find the root cause.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/aff99955-65fd-443e-950f-3b25d3311bc2/lesson/b076ef06-dc37-4286-a217-bec85ff22199)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/aff99955-65fd-443e-950f-3b25d3311bc2/lesson/d71d7aa5-500a-4c08-8a46-c831d935ccc0)
