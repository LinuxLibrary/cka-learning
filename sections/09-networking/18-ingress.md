# Ingress

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/Ingress/page.md

> Kubernetes Ingress overview explaining Layer 7 HTTP and HTTPS routing, centralized TLS termination, and host and path based traffic routing implemented by an Ingress controller.

In this lesson we explain Kubernetes Ingress: what it is, how it differs from Services, and when to use it. You'll learn how Ingress provides Layer 7 (HTTP/HTTPS) routing, TLS termination, and host/path-based traffic routing inside a Kubernetes cluster.

## Scenario: Why Ingress?

Imagine you deploy an online store at myonlinestore.com:

* Your storefront is built into a Docker image and deployed as a Deployment.
* MySQL runs as a Pod and is exposed internally via a ClusterIP Service (`mysql-service`) so your app can access the database.
* The storefront app is exposed using a NodePort Service (`wear-service`) which assigns a high port (e.g., 30080) on every node.

With a NodePort, users access the app via:

* http\://`<node-ip>`:30080

As traffic grows you scale pods and rely on Service-level load balancing. In production, though, you usually need:

* Friendly hostnames (DNS pointing to an external IP rather than node IPs).
* Standard ports (80/443), not high NodePort numbers.
* Path- or host-based routing for multiple applications (e.g., `/watch` or `watch.myonlinestore.com`).
* Centralized TLS termination and certificate management.

On public clouds, a Service of type `LoadBalancer` provisions a cloud load balancer (and still uses a NodePort under the hood). But if every Service required its own cloud load balancer, costs and complexity would grow quickly. Instead, you want a single HTTP(S) entrypoint that routes to multiple Services and handles TLS — that’s what Ingress provides.

![A network architecture diagram for my-online-store.com showing HTTPS traffic routed through a top-level load balancer to two GCP load-balancers. Each GCP balancer forwards to a Kubernetes LoadBalancer service—wear-service (port 30080) with wear pods, and video-service (port 30082) with video pods.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Ingress/onlinestore-https-gcp-k8s-loadbalancers.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=660ba0fa3ebbf10aff7889206a5830dc)

Ingress gives you a single place to:

* Route traffic by hostnames and URL paths (e.g., `/apparel` → apparel service, `/video` → video service).
* Terminate TLS and centralize certificate handling.
* Avoid provisioning a cloud load balancer for every Service.

Important: Ingress defines the desired HTTP(S) routing rules; an Ingress controller implements those rules by configuring an actual reverse proxy.

An Ingress resource is a declarative set of HTTP(S) routing rules. The Ingress controller (NGINX, Traefik, GCE, etc.) watches those resources and configures the underlying proxy to enforce routing and TLS.

Kubernetes does not include an Ingress controller by default. You must deploy one (NGINX, Traefik, cloud provider controller, etc.) before Ingress resources will be enforced.

## How Ingress works — components and flow

1. Deploy an Ingress controller (a Deployment/DaemonSet running NGINX, Traefik, Contour, HAProxy, etc.).
2. Create Ingress resources (Kubernetes objects) describing host/path → Service mappings and TLS configuration.
3. The controller watches the API for Ingress objects and updates its proxy configuration accordingly (routing, load balancing, TLS termination, rewrites, etc.).
4. Expose the controller externally (Service type `LoadBalancer` or `NodePort`). That external exposure is typically a one-time setup; adding routes or certificates is handled by updating Ingress resources.

### Ingress controller typical components

* Deployment (or DaemonSet) running controller pods.
* Service exposing the controller (NodePort or LoadBalancer) to receive external traffic.
* Optional ConfigMap for controller-specific settings.
* ServiceAccount + RBAC so the controller can watch Ingress, Services, Endpoints, Secrets, Pods, etc.

Common controllers: GCE (GCP Layer 7), NGINX, Contour, HAProxy, Traefik, Istio. NGINX is commonly used for examples and labs.

### Simplified example: NGINX Ingress controller manifest

This is a minimal example showing the Deployment, ConfigMap, Service (NodePort), and ServiceAccount:

```yaml theme={null}
# nginx-ingress-controller Deployment (simplified)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-ingress-controller
spec:
  replicas: 1
  selector:
    matchLabels:
      name: nginx-ingress
  template:
    metadata:
      labels:
        name: nginx-ingress
    spec:
      serviceAccountName: nginx-ingress-serviceaccount
      containers:
      - name: nginx-ingress-controller
        image: quay.io/kubernetes-ingress-controller/nginx-ingress-controller:0.21.0
        args:
          - /nginx-ingress-controller
          - --configmap=$(POD_NAMESPACE)/nginx-configuration
        env:
          - name: POD_NAME
            valueFrom:
              fieldRef:
                fieldPath: metadata.name
          - name: POD_NAMESPACE
            valueFrom:
              fieldRef:
                fieldPath: metadata.namespace
        ports:
          - name: http
            containerPort: 80
          - name: https
            containerPort: 443

---
# Minimal ConfigMap for NGINX configuration (can be empty initially)
apiVersion: v1
kind: ConfigMap
metadata:
  name: nginx-configuration

---
# Service exposing the Ingress controller externally (NodePort in this example)
apiVersion: v1
kind: Service
metadata:
  name: nginx-ingress
spec:
  type: NodePort
  selector:
    name: nginx-ingress
  ports:
    - name: http
      port: 80
      targetPort: 80
      protocol: TCP
    - name: https
      port: 443
      targetPort: 443
      protocol: TCP

---
# ServiceAccount for the Ingress controller (RBAC roles/rolebindings not shown here)
apiVersion: v1
kind: ServiceAccount
metadata:
  name: nginx-ingress-serviceaccount
```

You should also apply the RBAC Role/ClusterRole and RoleBinding/ClusterRoleBinding so the controller can access required resources (Ingress, Services, Endpoints, Pods, Secrets).

## Ingress resources: rules and examples

An Ingress resource defines how to route HTTP(S) traffic. The Ingress controller translates those rules into proxy configuration.

Three common patterns:

1. Default backend — route all traffic to a single Service.
2. Path-based routing — same host, route different URL paths to different Services.
3. Host-based routing — route by host header (subdomains) to different Services.

### Example 1 — Default backend

Use a default backend when all incoming requests should go to one Service.

```yaml theme={null}
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: ingress-wear
spec:
  defaultBackend:
    service:
      name: wear-service
      port:
        number: 80
```

Create it:

```bash theme={null}
kubectl create -f ingress-wear.yaml
kubectl get ingress
# Example output:
# NAME           CLASS   HOSTS   ADDRESS   PORTS   AGE
# ingress-wear           *       <none>    80     2s
```

Note: If a request doesn't match any rules or hosts, it goes to the Ingress default backend. Many setups provide a small `default-http-backend` Service that returns a friendly 404 page.

### Example 2 — Path-based routing

Route different URL paths on the same host to multiple backends.

```yaml theme={null}
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: ingress-wear-watch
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
              number: 80
      - path: /watch
        pathType: Prefix
        backend:
          service:
            name: watch-service
            port:
              number: 80
```

Inspect the created Ingress:

```bash theme={null}
kubectl describe ingress ingress-wear-watch
# Example excerpt:
# Name:             ingress-wear-watch
# Namespace:        default
# Address:
# Default backend:  <default>
# Rules:
#   Host  Path    Backends
#   ----  ----    --------
#   *     /wear   wear-service:80
#         /watch  watch-service:80
# Annotations:
# Events:
#   Normal  CREATE  14s   nginx-ingress-controller   Ingress default/ingress-wear-watch created
```

![An infographic titled "Ingress Resource – Rules" showing three columns for different subdomains (wear, watch, and "everything else") with example URLs and boxed path rules illustrating how requests are routed (e.g., /returns, /movies, /tv). Each column contains sample images inside rule boxes to represent the different paths.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Ingress/ingress-rules-subdomains-paths.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=fd2065b75c0636f389b3a93d8d3d7e47)

### Example 3 — Host-based routing

Route traffic using the Host header (subdomains).

```yaml theme={null}
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: ingress-wear-watch
spec:
  rules:
  - host: wear.my-online-store.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: wear-service
            port:
              number: 80
  - host: watch.my-online-store.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: watch-service
            port:
              number: 80
```

Host-based routing is useful when you want separate subdomains for different applications (e.g., `wear.` vs `watch.`). Path-based routing is useful when a single host serves multiple apps under different paths.

![An infographic titled "Ingress Resource" showing three vertical cards for www.my-online-store.com/wear, /watch, and /eat or /listen. The left card displays clothing photos, the center shows people watching a live stream on a laptop, and the right shows a colorful "Oops!! 404" placeholder.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Ingress/ingress-resource-wear-watch-404.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=5edef6cb9dce62cc694880dd82f800a7)

## Comparison: routing approaches

| Routing type | When to use | Example |
| - | - | - |
| Default backend | All traffic goes to one Service | `defaultBackend: wear-service` |
| Path-based routing | Single host serves multiple apps under different paths | `myonlinestore.com/wear` and `myonlinestore.com/watch` |
| Host-based routing | Use separate subdomains for different apps | `wear.myonlinestore.com`, `watch.myonlinestore.com` |

## TLS / HTTPS with Ingress

* Ingress supports TLS termination. Create a Kubernetes Secret of type `kubernetes.io/tls` containing your certificate and private key, then reference that secret in the Ingress `tls` section.
* TLS can be applied per-host (recommended) or globally, depending on the controller's capability.
* Use certificate automation tools like cert-manager to obtain and renew certificates from Let's Encrypt automatically.

Example TLS snippet (inside an Ingress spec):

```yaml theme={null}
tls:
- hosts:
  - wear.my-online-store.com
  secretName: wear-tls-secret
```

## Best practices and notes

* Deploy a single Ingress controller (or a controller per team/namespace if needed) and expose it externally once (LoadBalancer or NodePort). Then manage routing via Ingress resources.
* Keep certificate secrets secure (RBAC and namespace scoping).
* Use pathType `Prefix` or `Exact` depending on desired behavior. Check controller docs for regex or advanced matching options.
* Test Ingress behavior with `kubectl describe ingress` and controller logs when troubleshooting.

## Summary

* Ingress is the Kubernetes-native way to provide HTTP/HTTPS routing and TLS termination at Layer 7.
* You must deploy an Ingress controller (NGINX, Traefik, cloud controller, etc.) to implement Ingress resources.
* Choose default, path-based, or host-based routing based on your application topology.
* Expose the controller externally once, then add routes and TLS via Kubernetes manifests.

## Practice labs

* Lab type 1: Ingress controller, Ingress resources, and apps are pre-deployed. Explore the cluster, inspect resources, and answer scenario-driven questions.
* Lab type 2: Deploy an Ingress controller and create Ingress resources from scratch; configure TLS and test routing.

Good luck with the labs — enjoy practicing Ingress!

## Links and references

* Kubernetes Ingress documentation: [https://kubernetes.io/docs/concepts/services-networking/ingress/](https://kubernetes.io/docs/concepts/services-networking/ingress/)
* cert-manager: [https://cert-manager.io/](https://cert-manager.io/)
* Let's Encrypt: [https://letsencrypt.org/](https://letsencrypt.org/)
* NGINX Ingress controller: [https://kubernetes.github.io/ingress-nginx/](https://kubernetes.github.io/ingress-nginx/)
* Istio (service mesh): [https://istio.io/](https://istio.io/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/af6dd995-9c8a-458e-848c-6e50a229b68d)
