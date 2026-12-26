# Install a CNI Network Add-on with Ingress Support After kubeadm Init

> Complete installation notes for adding Calico (CNI with NetworkPolicy support) and the NGINX Ingress Controller after installing kubeadm and initializing a Kubernetes cluster.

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

Note the controller's Service (`ingress-nginx-controller`). On bare metal it exposes `80:<HTTP_NODEPORT>/TCP` and `443:<HTTPS_NODEPORT>/TCP`; on cloud it receives an external `EXTERNAL-IP`. Ingress resources use `spec.ingressClassName: nginx` (the `nginx` IngressClass installed with the controller).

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

## 6) Troubleshooting checklist

| Symptom | Check / Fix |
| - | - |
| Control-plane or workers stay `NotReady` | Confirm CNI pods are `Running`; verify the Calico IPPool CIDR matches `--pod-network-cidr` from `kubeadm init`. |
| Pods stuck in `ContainerCreating` with network errors | Check `kubectl describe pod`, CNI logs (`kubectl logs -n calico-system -l k8s-app=calico-node`), and `cat /proc/sys/net/ipv4/ip_forward == 1` on **every** node. |
| Pod-to-pod or Service traffic fails across nodes | Verify `net.ipv4.ip_forward = 1`, `br_netfilter` loaded, `net.bridge.bridge-nf-call-iptables = 1`, and kube-proxy is running. |
| Ingress returns `404` | Check `kubectl describe ingress` for backend endpoints, ensure Service name/port and `pathType` match, and verify the Ingress uses `ingressClassName: nginx`. |
| Redirect loop (`308` / `ERR_TOO_MANY_REDIRECTS`) | Disable the controller's HTTP→HTTPS redirect with `nginx.ingress.kubernetes.io/ssl-redirect: "false"` or configure TLS properly. |
| Ingress controller pod `Pending` | Inspect `kubectl describe pod -n ingress-nginx`; ensure nodes are `Ready` and resources/ports are available. |
| Backend unreachable after applying a NetworkPolicy | Allow traffic from the `ingress-nginx` namespace and from `kube-system` for DNS (UDP/TCP 53). |

## References

* Kubernetes creating a cluster with kubeadm: [https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/create-cluster-kubeadm/](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/create-cluster-kubeadm/)
* Calico quickstart for Kubernetes: [https://docs.tigera.io/calico/latest/getting-started/kubernetes/quickstart](https://docs.tigera.io/calico/latest/getting-started/kubernetes/quickstart)
* NGINX Ingress Controller deployment: [https://kubernetes.github.io/ingress-nginx/deploy/](https://kubernetes.github.io/ingress-nginx/deploy/)
* Kubernetes Ingress: [https://kubernetes.io/docs/concepts/services-networking/ingress/](https://kubernetes.io/docs/concepts/services-networking/ingress/)
* Kubernetes NetworkPolicies: [https://kubernetes.io/docs/concepts/services-networking/network-policies/](https://kubernetes.io/docs/concepts/services-networking/network-policies/)
