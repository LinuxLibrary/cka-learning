# Lab Solution Ingress Networking 2 optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/Lab-Solution-Ingress-Networking-2-optional/page.md

> Deploying and configuring an NGINX Ingress Controller in Kubernetes to route traffic to video and wear services, expose via NodePort, and troubleshoot HTTP to HTTPS redirect loops.

In this lesson we deploy an NGINX Ingress Controller and configure an Ingress resource to route external traffic to two backend applications: `video` and `wear`. The walkthrough covers creating the controller namespace, required ConfigMap and RBAC, deploying the controller, exposing it via a Service, creating the Ingress rules, and troubleshooting a common redirect loop.

Prerequisites / initial cluster state — check running Pods:

```bash theme={null}
root@controlplane:~# k get pod -A
NAMESPACE     NAME                                     READY   STATUS    RESTARTS   AGE
app-space     default-backend-5cf9bfb9d-jqcp2         1/1     Running   0          50s
app-space     webapp-video-84f8655bd8-qpbn5            1/1     Running   0          50s
app-space     webapp-wear-6ff9445955-mmtqh             1/1     Running   0          49s
kube-system   coredns-74ff55c5b-4zq8j                 1/1     Running   0          20m
kube-system   coredns-74ff55c5b-gffzq                 1/1     Running   0          20m
kube-system   etcd-controlplane                        1/1     Running   0          20m
kube-system   kube-apiserver-controlplane              1/1     Running   0          20m
kube-system   kube-controller-manager-controlplane     1/1     Running   0          20m
kube-system   kube-flannel-ds-ks7d                     1/1     Running   0          20m
kube-system   kube-proxy-49z9b                         1/1     Running   0          20m
kube-system   kube-scheduler-controlplane              1/1     Running   0          20m
root@controlplane:~#
```

Step 1 — create an ingress namespace
Create a dedicated namespace for the ingress controller and related resources. Keeping controller resources isolated helps with management and RBAC scoping.

```bash theme={null}
root@controlplane:~# k create namespace ingress-space
namespace/ingress-space created
root@controlplane:~#
```

The NGINX Ingress Controller expects a ConfigMap named `nginx-configuration` in the controller namespace. Create the ConfigMap (empty in this example; add keys for custom behavior if needed):

```bash theme={null}
root@controlplane:~# k create configmap nginx-configuration -n ingress-space
configmap/nginx-configuration created
root@controlplane:~#
```

Ensure Roles and RoleBindings exist for the controller's ServiceAccount so it can read required resources:

```bash theme={null}
root@controlplane:~# k get roles -n ingress-space
NAME               CREATED AT
ingress-role       2022-04-19T21:05:42Z

root@controlplane:~# k get rolebindings -n ingress-space
NAME                       ROLE                   AGE
ingress-role-binding       Role/ingress-role      20s
```

Describe the Role to verify the allowed verbs and resources:

```bash theme={null}
root@controlplane:~# k describe role ingress-role -n ingress-space
Name:        ingress-role
Labels:      app.kubernetes.io/name=ingress-nginx
             app.kubernetes.io/part-of=ingress-nginx
Annotations: <none>
PolicyRule:
  Resources                                         Non-Resource URLs   Resource Names                                Verbs
  ---------                                         -----------------   --------------                                -----
  configmaps                                        []                  []                                            [get create]
  configmaps                                        []                  [ingress-controller-leader-nginx]             [get update]
  endpoints                                         []                  []                                            [get]
  namespaces                                        []                  []                                            [get]
  pods                                              []                  []                                            [get]
  secrets                                           []                  []                                            [get]
root@controlplane:~#
```

Step 2 — deploy the ingress controller
Apply a corrected Deployment YAML for the NGINX ingress controller. Adjust the image tag, args, or labels to match your environment. This example includes required args to point to the ConfigMap and default backend service:

```yaml theme={null}
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ingress-controller
  namespace: ingress-space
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
      serviceAccountName: ingress-serviceaccount
      containers:
        - name: nginx-ingress-controller
          image: quay.io/kubernetes-ingress-controller/nginx-ingress-controller:0.21.0
          args:
            - /nginx-ingress-controller
            - --configmap=$(POD_NAMESPACE)/nginx-configuration
            - --default-backend-service=app-space/default-http-backend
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
```

If the YAML is malformed you’ll see parsing errors when creating it:

```bash theme={null}
root@controlplane:~# k create -f ingress-controller.yaml
error: error parsing ingress-controller.yaml: error converting YAML to JSON: yaml: line36: mapping values are not allowed in this context
root@controlplane:~#
```

Fix any syntax issues (common causes include incorrect indentation or stray characters), then create the Deployment. After successful creation, you should see the ingress controller Pod in the `ingress-space` namespace.

Step 3 — expose the ingress controller with a Service
Expose the controller Deployment so it can accept incoming traffic. A quick way is to use `kubectl expose` to create a NodePort Service which maps port 80 on the Service to a high-numbered node port:

```bash theme={null}
root@controlplane:~# k expose deploy ingress-controller -n ingress-space --name ingress --port=80 --target-port=80 --type NodePort
service/ingress exposed
root@controlplane:~#
```

Verify the Service and its assigned `nodePort`:

```bash theme={null}
root@controlplane:~# k get svc -n ingress-space
NAME        TYPE       CLUSTER-IP      EXTERNAL-IP   PORT(S)         AGE
ingress     NodePort   10.109.33.190   <none>        80:32741/TCP    9s
root@controlplane:~#
```

If you need a stable or specific node port, edit the Service and set `spec.ports[0].nodePort`:

```bash theme={null}
root@controlplane:~# k edit svc ingress -n ingress-space
service/ingress edited
root@controlplane:~#
```

(Editing an existing Service is often easier than authoring the Service YAML from scratch.)

Step 4 — create the Ingress resource to route to the apps
Confirm the application Services exist in the `app-space` namespace:

```bash theme={null}
root@controlplane:~# k get svc -n app-space
NAME                  TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)     AGE
default-http-backend  ClusterIP   10.109.67.66    <none>        80/TCP      10m
video-service         ClusterIP   10.99.96.249    <none>        8080/TCP    10m
wear-service          ClusterIP   10.105.104.69   <none>        8080/TCP    10m
root@controlplane:~#
```

Create an Ingress that routes `/wear` to `wear-service` and `/watch` to `video-service`. The quick `kubectl` create command below constructs the rules for you:

```bash theme={null}
root@controlplane:~# k create ingress ingress-wear-watch -n app-space --rule="/wear=wear-service:8080" --rule="/watch=video-service:8080"
ingress.networking.k8s.io/ingress-wear-watch created
root@controlplane:~#
```

Verify the Ingress is present:

```bash theme={null}
root@controlplane:~# k get ingress -n app-space
NAME                  CLASS   HOSTS   ADDRESS   PORTS   AGE
ingress-wear-watch    <none>  *       80        8s
root@controlplane:~#
```

Describe the Ingress to confirm backend endpoints are discovered by the controller:

```bash theme={null}
root@controlplane:~# k describe ingress -n app-space
Name:             ingress-wear-watch
Namespace:        app-space
Address:
Default backend:  default-http-backend:80 (<error: endpoints "default-http-backend" not found>)
Rules:
  Host  Path   Backends
  ----  ----   --------
  *     /wear  wear-service:8080 (10.244.0.6:8080)
        /watch video-service:8080 (10.244.0.4:8080)

Annotations:  <none>
Events:      <none>
root@controlplane:~#
```

Test access using the node IP and the Service NodePort from Step 3 (or use a LoadBalancer/Ingress controller IP if provisioned). If you receive the application 404 page, inspect logs and Ingress configuration:

![A browser window showing a stylized purple 404 error page with the large text "OOPS!! 404" and a message saying the site is not ready yet. Bright geometric shapes and illustrations decorate the page.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Lab-Solution-Ingress-Networking-2-optional/stylized-purple-404-error-page.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=a90f3f71651560e4556745282f6fe46b)

Troubleshooting: check application and ingress logs
Inspect app Pods and logs. These sample Flask apps show they’re running but won’t display incoming requests until the ingress forwards traffic:

```bash theme={null}
root@controlplane:~# k get pods -n app-space
NAME                                    READY   STATUS    RESTARTS   AGE
default-backend-5cf9bfb9d-jqcp2         1/1     Running   0          12m
webapp-video-84f8655bd8-qpbn5           1/1     Running   0          12m
webapp-wear-6ff9445955-mmtqh            1/1     Running   0          12m
root@controlplane:~#

root@controlplane:~# k logs webapp-video-84f8655bd8-qpbn5 -n app-space
* Serving Flask app "app" (lazy loading)
* Environment: production
  WARNING: Do not use the development server in a production environment.
  Use a production WSGI server instead.
* Debug mode: off
* Running on http://0.0.0.0:8080/ (Press CTRL+C to quit)
root@controlplane:~#

root@controlplane:~# k logs webapp-wear-6ff9445955-mmtqh -n app-space
* Serving Flask app "app" (lazy loading)
* Environment: production
  WARNING: Do not use the development server in a production environment.
  Use a production WSGI server instead.
* Debug mode: off
* Running on http://0.0.0.0:8080/ (Press CTRL+C to quit)
root@controlplane:~#
```

Check the ingress controller logs — these show incoming requests and the upstream behavior. In this lab the controller logs revealed repeated 308 responses (redirects), indicating requests were being redirected rather than proxied:

```bash theme={null}
root@controlplane:~# k logs <nginx-ingress-pod> -n ingress-space
... "GET /watch HTTP/1.1" 308 171 "-" "Mozilla/5.0 (Macintosh; ...)" ... [app-space-video-service-8080] - - - d5d7daa5...
... "GET /watch HTTP/1.1" 308 171 "-" "Mozilla/5.0 (Macintosh; ...)" ... [app-space-video-service-8080] - - - ccdfa27e...
...
root@controlplane:~#
```

If the browser reports too many redirects, you will see an error similar to this:

![A Chrome browser window showing a dark error page that reads "This page isn't working" and reports the site redirected too many times (ERR\_TOO\_MANY\_REDIRECTS). The message suggests clearing cookies and includes a "Reload" button.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Lab-Solution-Ingress-Networking-2-optional/chrome-too-many-redirects-error.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=17b63aab1ab7d3c542a261cc55b9c702)

Root cause and fix
Repeated 308 responses typically mean either the backend or the ingress controller is performing an HTTP→HTTPS redirect. If your intent is to serve plain HTTP through the Ingress (or your backend already handles TLS), prevent the controller from automatically redirecting HTTP to HTTPS by adding the `nginx.ingress.kubernetes.io/ssl-redirect: "false"` annotation to your Ingress.

Example Ingress with annotations to disable automatic SSL redirects and rewrite paths:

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
      - backend:
          service:
            name: wear-service
            port:
              number: 8080
        path: /wear
        pathType: Exact
      - backend:
          service:
            name: video-service
            port:
              number: 8080
        path: /watch
        pathType: Exact
```

Apply the change by editing the Ingress:

```bash theme={null}
root@controlplane:~# k edit ingress ingress-wear-watch -n app-space
ingress.networking.k8s.io/ingress-wear-watch edited
root@controlplane:~#
```

After disabling the automatic SSL redirect, the redirect loop should stop and requests will be proxied to the intended backend services. Verify by accessing `/wear` and `/watch` via the node IP and NodePort (or via your LoadBalancer/ingress IP if available).

Callouts and further considerations

If your application requires HTTPS, configure TLS for the Ingress (add a `tls` block and provide certificates) instead of simply disabling SSL redirects. The annotation `nginx.ingress.kubernetes.io/ssl-redirect: "false"` disables the controller's automatic HTTP→HTTPS redirects but does not provide TLS termination or certificate management.

Helpful links and references

* NGINX Ingress Controller documentation: [https://kubernetes.github.io/ingress-nginx/](https://kubernetes.github.io/ingress-nginx/)
* Kubernetes Ingress concept: [https://kubernetes.io/docs/concepts/services-networking/ingress/](https://kubernetes.io/docs/concepts/services-networking/ingress/)
* Kubernetes Services and NodePort: [https://kubernetes.io/docs/concepts/services-networking/service/](https://kubernetes.io/docs/concepts/services-networking/service/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/3a0d8c31-5f4e-4503-9009-f183b34dfa66)
