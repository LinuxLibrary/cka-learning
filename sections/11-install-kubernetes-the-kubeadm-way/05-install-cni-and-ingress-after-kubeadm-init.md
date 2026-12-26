# Install a CNI Network Add-on with Ingress Support After kubeadm Init

> Complete installation notes for adding Calico (CNI with NetworkPolicy support), the NGINX Ingress Controller, and cloud-based LoadBalancer/TLS exposure after installing kubeadm and initializing a Kubernetes cluster.

A CNI plugin provides pod-to-pod routing and IPAM; it does **not** implement Ingress by itself. Ingress is enforced by an Ingress controller (for example `ingress-nginx`, Traefik, HAProxy) that watches Ingress resources and proxies HTTP/HTTPS traffic to backend Services. For an Ingress controller to work, the CNI must provide routable pod IPs across nodes, working kube-proxy Service/NodePort/LoadBalancer forwarding, and — if you want to restrict traffic to backends — NetworkPolicy enforcement.

Calico (L3 routing with VXLAN or BGP) is the CNI used in these notes: it supports Kubernetes NetworkPolicies (including rules that allow only the Ingress controller namespace to reach backend pods), works with Ingress controllers such as NGINX Ingress, and installs cleanly on kubeadm clusters. Basic CNIs such as Flannel only provide pod-to-pod connectivity and do not enforce NetworkPolicies.

## Prerequisites

* kubeadm, kubelet, and kubectl installed on every node, and a container runtime (for example containerd) running with the systemd cgroup driver.
* Swap disabled and IPv4 forwarding enabled on **every** node (`cat /proc/sys/net/ipv4/ip_forward` returns `1`; see the fixes in [Demo Deployment With Kubeadm](03-demo-deployment-with-kubeadm.md)).
* `kubeadm init` already run on the control-plane and kubeconfig configured:

```bash theme={null}
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config
kubectl get nodes
```

The control-plane node is expected to be `NotReady` until the CNI is installed.

## 1) Align the pod network CIDR with kubeadm

Calico's default IPv4 pool is `192.168.0.0/16`. Choose a pod CIDR that does **not** overlap the node network or the kubeadm Service CIDR (default `10.96.0.0/12`), and pass the same CIDR to `kubeadm init`:

```bash theme={null}
sudo kubeadm init \
  --apiserver-advertise-address <CONTROL_PLANE_IP> \
  --pod-network-cidr=192.168.0.0/16
```

If the cluster is already initialized with a different pod CIDR (for example `10.244.0.0/16`), do **not** re-init; instead set `CALICO_IPV4POOL_CIDR` (or `cidr` in `custom-resources.yaml`) to the exact CIDR passed to `kubeadm init`. A mismatch leaves pods without routable IPs or stuck in `ContainerCreating`.

## 2) Install Calico CNI (after kubeadm init)

### Option A — Calico operator (recommended)

```bash theme={null}
# Install the Tigera operator and CRDs
kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.33.1/manifests/tigera-operator.yaml

# Download the default Installation custom resource
curl https://raw.githubusercontent.com/projectcalico/calico/v3.33.1/manifests/custom-resources.yaml -O

# If your kubeadm pod CIDR is not 192.168.0.0/16, edit cidr in the file to match
#   ipPools:
#   - cidr: <POD_CIDR_FROM_KUBEADM_INIT>
kubectl apply -f custom-resources.yaml
```

### Option B — Single manifest (no operator)

```bash theme={null}
curl https://raw.githubusercontent.com/projectcalico/calico/v3.33.1/manifests/calico.yaml -O

# If your pod CIDR is not 192.168.0.0/16, set CALICO_IPV4POOL_CIDR in the manifest:
#   - name: CALICO_IPV4POOL_CIDR
#     value: "<POD_CIDR_FROM_KUBEADM_INIT>"

kubectl apply -f calico.yaml
```

## 3) Verify CNI health and node readiness

```bash theme={null}
# Option A (operator): calico-system; Option B (manifest): kube-system
kubectl get pods -n calico-system
kubectl get pods -n kube-system
kubectl get ippools.crd.projectcalico.org
kubectl get nodes -o wide
kubectl get pods -A -o wide
```

Expected: `calico-node-*` and `calico-kube-controllers-*` (or `calico-*` in `kube-system`) are `Running`, the IPPool CIDR matches `kubeadm init`, and all nodes are `Ready`. Join worker nodes now with `kubeadm token create --print-join-command` and confirm their Calico pods come up.

## 4) Install an Ingress controller (NGINX Ingress)

Kubernetes has no Ingress controller by default. Deploy `ingress-nginx` only after the CNI is healthy so the controller pod gets an IP and can reach backend Services.

Bare metal / Vagrant / kubeadm lab (Service type NodePort):

```bash theme={null}
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.15.1/deploy/static/provider/baremetal/deploy.yaml

kubectl get pods -n ingress-nginx
kubectl get svc -n ingress-nginx
```

On a cloud provider with an external load balancer, use the cloud deploy manifest instead:

```bash theme={null}
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.15.1/deploy/static/provider/cloud/deploy.yaml
```

Note the controller's Service (`ingress-nginx-controller`). On bare metal it exposes `80:<HTTP_NODEPORT>/TCP` and `443:<HTTPS_NODEPORT>/TCP`; on cloud it receives an external `EXTERNAL-IP`. Ingress resources use `spec.ingressClassName: nginx` (the `nginx` IngressClass installed with the controller). For a complete cloud-based configuration (Cloud Controller Manager, LoadBalancer, DNS, firewall, cert-manager TLS), see [section 6](#6-exposing-ingress-on-a-cloud-provider-aws-example).

## 5) Create a sample app, Service, and Ingress

Deploy two example backends and expose them with ClusterIP Services:

```bash theme={null}
kubectl create namespace app-space
kubectl create deployment wear -n app-space --image=nginx:alpine
kubectl create deployment video -n app-space --image=nginx:alpine
kubectl expose deployment wear -n app-space --port=80 --target-port=80
kubectl expose deployment video -n app-space --port=80 --target-port=80
kubectl get pods,svc -n app-space
```

Create a path-based Ingress (`ingress.yaml`):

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
  ingressClassName: nginx
  rules:
  - host: myonlinestore.com
    http:
      paths:
      - path: /wear
        pathType: Prefix
        backend:
          service:
            name: wear
            port:
              number: 80
      - path: /watch
        pathType: Prefix
        backend:
          service:
            name: video
            port:
              number: 80
```

```bash theme={null}
kubectl apply -f ingress.yaml
kubectl describe ingress ingress-wear-watch -n app-space
```

Test the route from any host that can reach a node IP (replace `<NODE_IP>` and `<HTTP_NODEPORT>` with the values from `kubectl get svc -n ingress-nginx`):

```bash theme={null}
curl -i -H "Host: myonlinestore.com" http://<NODE_IP>:<HTTP_NODEPORT>/wear
curl -i -H "Host: myonlinestore.com" http://<NODE_IP>:<HTTP_NODEPORT>/watch
```

A `200 OK` from the NGINX default page confirms traffic flows: client → Ingress controller Service (NodePort/LoadBalancer) → Ingress controller pod → ClusterIP Service → backend pod over the Calico pod network.

### TLS termination (optional)

```bash theme={null}
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout tls.key -out tls.crt -subj "/CN=myonlinestore.com"

kubectl create secret tls store-tls -n app-space --cert=tls.crt --key=tls.key
```

Add to the Ingress `spec`:

```yaml theme={null}
tls:
- hosts:
  - myonlinestore.com
  secretName: store-tls
```

Then test with `curl -k -H "Host: myonlinestore.com" https://<NODE_IP>:<HTTPS_NODEPORT>/wear`. For automated certificates, install cert-manager and issue a Let's Encrypt issuer.

### NetworkPolicy example (Calico enforcement)

Calico lets you restrict backend traffic so only the Ingress controller and DNS can reach the app:

```yaml theme={null}
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-ingress-to-wear
  namespace: app-space
spec:
  podSelector:
    matchLabels:
      app: wear
  policyTypes:
  - Ingress
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: ingress-nginx
    ports:
    - protocol: TCP
      port: 80
```

## 6) Exposing Ingress on a cloud provider (AWS example)

On a cloud-hosted cluster, exposing a `NodePort` to the internet is poor practice: node IPs are usually private (for example `172.31.x.x` in AWS VPC), the `30000–32767` port range would have to be opened publicly, and clients would depend on individual node addresses. The recommended setup is a single cloud `LoadBalancer` in front of the Ingress controller, with nodes in private subnets, only ports 80/443 open publicly, DNS pointing at the load balancer, and automated TLS.

```text
Internet → DNS → Cloud LoadBalancer (80/443) → ingress-nginx-controller Service (LoadBalancer)
                                                  → Ingress rules → ClusterIP Service → Calico pod network → Pod
```

### Prerequisite: Cloud Controller Manager (CCM)

kubeadm does not deploy a cloud provider integration by default, so a `LoadBalancer` Service stays `<pending>` until the CCM is installed and nodes/control plane are configured with `--cloud-provider=external`:

* Configure `--cloud-provider=external` on `kube-apiserver` and `kube-controller-manager` static pod manifests in `/etc/kubernetes/manifests/` and on kubelet (`/var/lib/kubelet/kubeadm-flags.env` or `/etc/default/kubelet`), then restart kubelet.
* Deploy the provider's CCM (on AWS, the `aws-cloud-controller-manager` DaemonSet with an IAM role that can call EC2 DescribeInstances / CreateLoadBalancer / DescribeLoadBalancers and manage route tables or tags).
* Confirm nodes have provider IDs and cloud routes: `kubectl get nodes -o wide`, `kubectl logs -n kube-system -l k8s-app=aws-cloud-controller-manager`.

See [Running Cloud Controller Manager](https://kubernetes.io/docs/tasks/administer-cluster/running-cloud-controller/) for the provider-specific flags and IAM requirements.

### Deploy or convert the Ingress controller Service to LoadBalancer

For a fresh cloud install, the `provider/cloud/deploy.yaml` manifest from step 4 already creates `ingress-nginx-controller` as `type: LoadBalancer`. To convert an existing bare-metal/NodePort installation:

```bash theme={null}
kubectl -n ingress-nginx patch svc ingress-nginx-controller \
  -p '{"spec":{"type":"LoadBalancer","externalTrafficPolicy":"Local"}}'

kubectl -n ingress-nginx get svc ingress-nginx-controller -w
# Wait for EXTERNAL-IP to be assigned (e.g. a public NLB/ELB hostname)
```

`externalTrafficPolicy: Local` preserves the client source IP by routing only to nodes running a healthy controller pod (scale the controller Deployment to >= 2 replicas for availability). Provider-specific annotations can select the load balancer type, for example on AWS:

```bash theme={null}
kubectl -n ingress-nginx annotate service ingress-nginx-controller \
  service.beta.kubernetes.io/aws-load-balancer-type=external \
  service.beta.kubernetes.io/aws-load-balancer-nlb-target-type=ip \
  service.beta.kubernetes.io/aws-load-balancer-scheme=internet-facing
```

Use `internet-facing` for public traffic or `internal` for a private LB; on GKE/Azure the equivalent annotations or CCM defaults apply.

### Cloud firewall, DNS, and verification

* Allow inbound TCP `80` and `443` on the load balancer's security group from `0.0.0.0/0` (or your trusted CIDR), plus the health-check port. Keep the nodes' security group off the public internet and do **not** expose the NodePort range globally.
* Create a DNS `A` or `alias` record pointing your domain (for example `myonlinestore.com`) to the LB's `EXTERNAL-IP` / hostname.
* Check the Ingress status address and test from outside the cluster:

```bash theme={null}
kubectl get ingress ingress-wear-watch -n app-space
curl -i http://myonlinestore.com/wear
```

If your DNS is not yet pointing to the LB, test with `-H "Host: myonlinestore.com" http://<EXTERNAL_IP>/wear`. A `200 OK` confirms the full cloud path works.

### Automated TLS with cert-manager (Let's Encrypt)

Remove `nginx.ingress.kubernetes.io/ssl-redirect: "false"` from the Ingress once HTTPS is configured, install cert-manager, and create a `ClusterIssuer`:

```bash theme={null}
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.22.0/cert-manager.yaml
```

```yaml theme={null}
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: admin@example.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: nginx
```

Add TLS and the issuer annotation to the Ingress:

```yaml theme={null}
metadata:
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  tls:
  - hosts:
    - myonlinestore.com
    secretName: store-tls
```

cert-manager completes the HTTP-01 challenge over port 80, provisions `store-tls`, and renews it automatically; test with `curl -i https://myonlinestore.com/wear`. Use a staging ACME server first (`https://acme-staging-v02.api.letsencrypt.org/directory`) to avoid production rate limits while testing.

### Provider-native alternatives

* **AWS Load Balancer Controller**: deploys an ALB/NLB per Ingress (or Gateway API route) with `ingressClassName: alb`, WAF, IAM authentication, and target-group health checks; see [AWS Load Balancer Controller](https://kubernetes-sigs.github.io/aws-load-balancer-controller/).
* **Gateway API**: the modern successor to Ingress for advanced traffic management; supported by `ingress-nginx`, AWS Load Balancer Controller, Cilium, and others.
* **Bare metal / no cloud LB**: install [MetalLB](https://metallb.universe.tf/) to assign a routable IP to the `LoadBalancer` Service.

## 7) Troubleshooting checklist

| Symptom | Check / Fix |
| - | - |
| Control-plane or workers stay `NotReady` | Confirm CNI pods are `Running`; verify the Calico IPPool CIDR matches `--pod-network-cidr` from `kubeadm init`. |
| Pods stuck in `ContainerCreating` with network errors | Check `kubectl describe pod`, CNI logs (`kubectl logs -n calico-system -l k8s-app=calico-node`), and `cat /proc/sys/net/ipv4/ip_forward == 1` on **every** node. |
| Pod-to-pod or Service traffic fails across nodes | Verify `net.ipv4.ip_forward = 1`, `br_netfilter` loaded, `net.bridge.bridge-nf-call-iptables = 1`, and kube-proxy is running. |
| Ingress returns `404` | Check `kubectl describe ingress` for backend endpoints, ensure Service name/port and `pathType` match, and verify the Ingress uses `ingressClassName: nginx`. |
| Redirect loop (`308` / `ERR_TOO_MANY_REDIRECTS`) | Disable the controller's HTTP→HTTPS redirect with `nginx.ingress.kubernetes.io/ssl-redirect: "false"` or configure TLS properly. |
| Ingress controller pod `Pending` | Inspect `kubectl describe pod -n ingress-nginx`; ensure nodes are `Ready` and resources/ports are available. |
| Backend unreachable after applying a NetworkPolicy | Allow traffic from the `ingress-nginx` namespace and from `kube-system` for DNS (UDP/TCP 53). |
| Cloud `EXTERNAL-IP` stays `<pending>` | Install and configure the Cloud Controller Manager with `--cloud-provider=external`, provider IAM permissions, and a Supported Service type `LoadBalancer`. |
| Works inside the cluster but times out from the internet | Use the LB's public `EXTERNAL-IP`/DNS (not a private `172.31.x.x` node IP), open TCP 80/443 on the LB security group, and verify DNS resolves to the LB. |
| `curl` to `ClusterIP:<NodePort>` hangs | NodePorts are exposed on node IPs only; use `<NODE_IP>:<NodePort>` or the `LoadBalancer` IP on port 80/443. |
| cert-manager Certificate stays `Ready=False` | Ensure port 80 is reachable from Let's Encrypt for HTTP-01, DNS points to the LB, `IngressClass` matches the solver, and check `kubectl describe certificate,challenge -n app-space`. |

## References

* Kubernetes creating a cluster with kubeadm: [https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/create-cluster-kubeadm/](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/create-cluster-kubeadm/)
* Calico quickstart for Kubernetes: [https://docs.tigera.io/calico/latest/getting-started/kubernetes/quickstart](https://docs.tigera.io/calico/latest/getting-started/kubernetes/quickstart)
* NGINX Ingress Controller deployment: [https://kubernetes.github.io/ingress-nginx/deploy/](https://kubernetes.github.io/ingress-nginx/deploy/)
* Kubernetes Ingress: [https://kubernetes.io/docs/concepts/services-networking/ingress/](https://kubernetes.io/docs/concepts/services-networking/ingress/)
* Kubernetes NetworkPolicies: [https://kubernetes.io/docs/concepts/services-networking/network-policies/](https://kubernetes.io/docs/concepts/services-networking/network-policies/)
* Running Cloud Controller Manager: [https://kubernetes.io/docs/tasks/administer-cluster/running-cloud-controller/](https://kubernetes.io/docs/tasks/administer-cluster/running-cloud-controller/)
* cert-manager installation: [https://cert-manager.io/docs/installation/](https://cert-manager.io/docs/installation/)
* AWS Load Balancer Controller: [https://kubernetes-sigs.github.io/aws-load-balancer-controller/](https://kubernetes-sigs.github.io/aws-load-balancer-controller/)
* MetalLB: [https://metallb.universe.tf/](https://metallb.universe.tf/)
