# Lab Solution Ingress Networking 1 optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/Lab-Solution-Ingress-Networking-1-optional/page.md

> Guide to inspecting and updating NGINX Ingress resources, changing routes, adding cross‑namespace applications, and using rewrite annotations to strip paths before proxying to backend services.

In this lesson you'll inspect an existing NGINX Ingress Controller deployment, review Ingress resources and application services, then update Ingress rules to change public paths and add new application routes (including a cross-namespace application). You will also learn how to use the NGINX rewrite annotation to strip the Ingress path before forwarding requests to backend services.

Related reading:

* [Kubernetes Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/)
* [ingress-nginx controller docs](https://kubernetes.github.io/ingress-nginx/)

***

## 1) Environment overview

First, check the cluster nodes and the workloads currently deployed.

```bash theme={null}
# Show nodes
kubectl get nodes
```

Example output:

```bash theme={null}
NAME         STATUS   ROLES                AGE   VERSION
controlplane Ready    control-plane,master 11m   v1.23.0
```

No deployments exist in the `default` namespace for this lab, but several deployments are present in other namespaces:

```bash theme={null}
kubectl get deploy -A
```

Example output:

```bash theme={null}
NAMESPACE       NAME                       READY   UP-TO-DATE   AVAILABLE   AGE
app-space       default-backend            1/1     1            1           49s
app-space       webapp-video               1/1     1            1           50s
app-space       webapp-wear                1/1     1            1           50s
ingress-nginx   ingress-nginx-controller   0/1     1            0           47s
kube-system     coredns                    2/2     2            2           11m
```

(Adjust commands to match your environment if needed.)

***

## 2) Locate the Ingress Controller

List all pods to find the controller:

```bash theme={null}
kubectl get pods -A
```

Look for pods in the `ingress-nginx` namespace. In this lab the controller deployment is named `ingress-nginx-controller`.

***

## 3) Applications and the existing Ingress resource

Applications run in the `app-space` namespace. To list all Ingress resources across namespaces:

```bash theme={null}
kubectl get ingress -A
```

Example output:

```bash theme={null}
NAMESPACE   NAME                CLASS    HOSTS   ADDRESS         PORTS   AGE
app-space   ingress-wear-watch <none>   *       10.96.152.118   80      3m
```

Describe the Ingress to view its rules and backend service mappings:

```bash theme={null}
kubectl describe ingress ingress-wear-watch -n app-space
```

Example output:

```bash theme={null}
Name:             ingress-wear-watch
Namespace:        app-space
Address:          10.96.152.118
Default backend:  default-http-backend:80 (<error: endpoints "default-http-backend" not found>)
Rules:
  Host  Path     Backends
  ----  ----     --------
  *     /wear    wear-service:8080 (10.244.0.4:8080)
        /watch   video-service:8080 (10.244.0.6:8080)
Annotations:
  nginx.ingress.kubernetes.io/rewrite-target: /
  nginx.ingress.kubernetes.io/ssl-redirect: false
Events:
  Type    Reason Age               From                       Message
  ----    ------ ----              ----                       -------
  Normal  Sync   3m (x2 over 3m)   nginx-ingress-controller    Scheduled for sync
```

Key points:

* Ingress name: `ingress-wear-watch` (namespace `app-space`).
* Host is `*`, so rules apply regardless of hostname.
* `/wear` → `wear-service:8080`
* `/watch` → `video-service:8080`
* There is a default backend `default-http-backend` for unmatched requests.

***

## 4) Change the video application path from /watch to /stream

Requirement: serve the video app at `/stream` instead of `/watch`.

Edit the Ingress resource and update the path for the video backend. You can use `kubectl edit` or apply a manifest. Example (editing in place):

```bash theme={null}
kubectl edit ingress ingress-wear-watch -n app-space
```

Ensure the `spec.rules.http.paths` list contains the updated path mapping:

```yaml theme={null}
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: ingress-wear-watch
  namespace: app-space
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
    nginx.ingress.kubernetes.io/ssl-redirect: "false"
spec:
  rules:
  - http:
      paths:
      - path: /wear
        pathType: Prefix
        backend:
          service:
            name: wear-service
            port:
              number: 8080
      - path: /stream
        pathType: Prefix
        backend:
          service:
            name: video-service
            port:
              number: 8080
status:
  loadBalancer:
    ingress:
      - ip: 10.96.152.118
```

After saving:

* `/wear` continues to serve the wear app.
* `/stream` now serves the video app.

Validate with curl:

```bash theme={null}
curl http://10.96.152.118/wear
curl http://10.96.152.118/stream
```

***

## 5) Add the food delivery app at /eat

A new food delivery application is now in `app-space`. Inspect deployments and services:

```bash theme={null}
kubectl get deploy -n app-space
kubectl get svc -n app-space
```

Example outputs:

Deployments:

```bash theme={null}
NAME                 READY   UP-TO-DATE   AVAILABLE   AGE
default-backend      1/1     1            1           7m
webapp-food          1/1     1            1           20s
webapp-video         1/1     1            1           7m
webapp-wear          1/1     1            1           7m
```

Services:

```bash theme={null}
NAME                    TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)     AGE
default-http-backend    ClusterIP   10.102.190.18    <none>        80/TCP      8m
food-service            ClusterIP   10.108.9.190     <none>        8080/TCP    49s
video-service           ClusterIP   10.107.118.120   <none>        8080/TCP    8m
wear-service            ClusterIP   10.110.195.79    <none>        8080/TCP    8m
```

Add `/eat` to the `ingress-wear-watch` Ingress, targeting `food-service:8080`. Edit the Ingress and add:

```yaml theme={null}
      - path: /wear
        pathType: Prefix
        backend:
          service:
            name: wear-service
            port:
              number: 8080
      - path: /stream
        pathType: Prefix
        backend:
          service:
            name: video-service
            port:
              number: 8080
      - path: /eat
        pathType: Prefix
        backend:
          service:
            name: food-service
            port:
              number: 8080
```

Save and test:

```bash theme={null}
curl http://10.96.152.118/eat
```

Expect the food delivery application response.

***

## 6) Critical payment service deployed in its own namespace

A new payment service is deployed in a separate namespace to improve isolation. Inspect it:

```bash theme={null}
# View pods across namespaces
kubectl get pods -A

# Check deployment in the payment namespace
kubectl get deploy -n critical-space

# Check services in the payment namespace
kubectl get svc -n critical-space
```

Example outputs:

Pods:

```bash theme={null}
NAMESPACE       NAME                                       READY STATUS    AGE
critical-space  webapp-pay-6788845d4b-wl8ks                1/1   Running   13s
...
```

Deployment:

```bash theme={null}
kubectl get deploy -n critical-space
NAME        READY UP-TO-DATE AVAILABLE AGE
webapp-pay  1/1   1         1         22s
```

Service:

```bash theme={null}
kubectl get svc -n critical-space
NAME         TYPE        CLUSTER-IP       EXTERNAL-IP PORT(S)     AGE
pay-service  ClusterIP   10.107.31.180    <none>      8282/TCP    119s
```

* Namespace: `critical-space`
* Deployment: `webapp-pay`
* Service: `pay-service`, port `8282` (this is the service port; the pod may still be listening on a different targetPort, often 8080).

Best practice: create or manage Ingress resources in the same namespace as the application to avoid cross-namespace access issues and to give teams autonomy over their routes.

***

## 7) Create an Ingress for the payment service (/pay)

Create a namespace-scoped Ingress in `critical-space` to expose `/pay`:

```bash theme={null}
kubectl create ingress ingress-pay -n critical-space --rule="/pay=pay-service:8282"
```

Verify:

```bash theme={null}
kubectl get ingress -n critical-space
kubectl describe ingress ingress-pay -n critical-space
```

Example describe output right after creation:

```bash theme={null}
Name:             ingress-pay
Namespace:        critical-space
Address:
Default backend:  default-http-backend:80 (<error: endpoints "default-http-backend" not found>)
Rules:
  Host  Path  Backends
  ----  ----  --------
  *     /pay  pay-service:8282 (10.244.0.11:8080)
Annotations: <none>
Events:
  Type    Reason Age    From                       Message
  ----    ------ ---    ----                       -------
  Normal  Sync   19s   nginx-ingress-controller   Scheduled for sync
```

***

## 8) Troubleshooting 404 responses for /pay

When you first test `/pay`, the application returned 404. Inspect pod logs to see what path the backend received:

```bash theme={null}
kubectl logs -n critical-space webapp-pay-6788845d4b-wl8ks
```

Example log before rewrite:

```bash theme={null}
* Running on http://10.244.0.11:8080/
10.244.0.9 - - [13/May/2022 05:30:30] "GET /pay HTTP/1.1" 404 -
```

Cause: the Ingress forwarded the full path `/pay` to the backend. The `pay` application expects requests at `/` (root) and has no route for `/pay`, hence the 404.

Solution: add the NGINX rewrite annotation `nginx.ingress.kubernetes.io/rewrite-target: /` to the Ingress so the controller rewrites `/pay` to `/` before proxying to the backend.

Important: for more advanced rewrites (preserving subpaths or using regex captures) you may need `nginx.ingress.kubernetes.io/use-regex: "true"` and a regex `path` with capture groups. Test carefully — annotation behavior can vary across ingress-nginx versions.

***

## 9) Add the rewrite annotation and correct pathType

Edit the `ingress-pay` in `critical-space`, add the rewrite annotation, and ensure `pathType` is appropriate (usually `Prefix` for flexible matching). Example final manifest:

```yaml theme={null}
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: ingress-pay
  namespace: critical-space
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  rules:
  - http:
      paths:
      - path: /pay
        pathType: Prefix
        backend:
          service:
            name: pay-service
            port:
              number: 8282
status:
  loadBalancer:
    ingress:
    - ip: 10.96.152.118
```

Apply the change with `kubectl edit` or `kubectl apply -f`.

If you need to preserve subpaths (for example route `/pay/foo` to `/foo` on the backend), use a regex path such as `/pay/(.*)` with `nginx.ingress.kubernetes.io/use-regex: "true"` and adjust `rewrite-target` to `/$1`.

***

## 10) Verify the fix

After adding the rewrite, requests to `/pay` should be rewritten to `/` and the application should respond with 200. Test and inspect logs:

```bash theme={null}
# Test the route
curl http://10.96.152.118/pay

# Confirm what the app receives
kubectl logs -n critical-space webapp-pay-6788845d4b-wl8ks
```

Example logs after rewrite:

```bash theme={null}
* Running on http://10.244.0.11:8080/
10.244.0.9 - - [13/May/2022 05:32:00] "GET / HTTP/1.1" 200 -
```

A 200 response confirms the rewrite is functioning and the payment service is exposed at `/pay`.

***

Summary checklist

| Task | Result |
| - | - |
| Locate Ingress controller | Found in `ingress-nginx` namespace |
| Update video path | `/watch` → `/stream` in `ingress-wear-watch` (namespace `app-space`) |
| Add food app | `/eat` → `food-service:8080` in same `app-space` Ingress |
| Expose payment service | Created `ingress-pay` in `critical-space` to map `/pay` → `pay-service:8282` |
| Fix 404s | Added `nginx.ingress.kubernetes.io/rewrite-target: /` so backend receives expected path |

Useful links and references

* [Kubernetes Ingress concepts](https://kubernetes.io/docs/concepts/services-networking/ingress/)
* [ingress-nginx annotations](https://kubernetes.github.io/ingress-nginx/user-guide/nginx-configuration/annotations/)
* [Kubernetes networking docs](https://kubernetes.io/docs/concepts/cluster-administration/networking/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/e5b80056-93b7-4f11-97ee-5f7035d933fd)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/c6c8e285-f25f-4d57-b641-030e6ab5a61c)
