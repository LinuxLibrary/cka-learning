# Lab Solutions Worker Node Failure

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Troubleshooting/Lab-Solutions-Worker-Node-Failure/page.md

> Guide to diagnose and fix a Kubernetes worker node marked NotReady by troubleshooting kubelet service, logs, and configuration, then restoring node registration with the control plane

This guide walks through diagnosing and repairing a worker node that becomes `NotReady` by troubleshooting from the control plane, then inspecting and fixing kubelet-related issues on the affected worker node (node01). Follow the steps in order: identify the failing node from the control plane, then SSH to the worker and examine the kubelet service, logs, and configuration.

Troubleshooting order: start on the control plane with `kubectl` to find the failing node, then SSH into the worker node to check the `kubelet` service and its logs. The kubelet is the primary agent that keeps nodes registered and reporting to the control plane.

## 1) Set a short alias for kubectl

On the control plane node, create an alias to speed up commands during the session:

```bash theme={null}
# On the control plane
alias k=kubectl
```

Use `k` for the rest of the session.

## 2) Inspect nodes from the control plane

List cluster nodes and their status:

```bash theme={null}
k get nodes
```

Example output:

```text theme={null}
NAME            STATUS     ROLES                    AGE   VERSION
controlplane    Ready      control-plane,master     36m   v1.20.0
node01          NotReady   ` <none> `               36m   v1.20.0
```

Since `node01` is `NotReady`, SSH into that node to inspect the kubelet and related configuration.

## 3) Check kubelet systemd service on the worker

SSH to the worker and inspect the kubelet service:

```bash theme={null}
ssh node01
service kubelet status
```

If the kubelet is inactive (dead), you'll see output like:

```text theme={null}
● kubelet.service - kubelet: The Kubernetes Node Agent
   Loaded: loaded (/lib/systemd/system/kubelet.service; enabled; vendor preset: enabled)
   Drop-In: /etc/systemd/system/kubelet.service.d
            L10-kubeadm.conf
   Active: inactive (dead) since Fri 2022-04-22 22:58:51 UTC; 1min 58s ago
   Main PID: 1770 (code=exited, status=0/SUCCESS)
...
```

Start and re-check the kubelet:

```bash theme={null}
service kubelet start
service kubelet status
```

After starting, expected status:

```text theme={null}
Active: active (running) since Fri 2022-04-22 23:01:07 UTC
Main PID: 18420 (kubelet)
...
```

Return to the control plane and verify the node becomes `Ready`:

```bash theme={null}
# On controlplane
k get nodes
```

## 4) Intermittent failure — kubelet stuck in auto-restart (exit code)

If the node later regresses and the kubelet is repeatedly restarting, systemd may show an auto-restart state:

```text theme={null}
Active: activating (auto-restart) (Result: exit-code) since Fri 2022-04-22 23:02:58 UTC
Process: 19364 ExecStart=/usr/bin/kubelet ... (code=exited, status=255)
Main PID: 19364 (code=exited, status=255)
```

Collect recent kubelet logs to see why it fails early:

```bash theme={null}
journalctl -u kubelet --since "5 minutes ago"
```

Look for fatal errors about loading config or CA files:

```text theme={null}
F0422 22:22:18.266853 1153 server.go:198] failed to load Kubelet config file /var/lib/kubelet/config.yaml, error: ...
F0422 23:03:19.266538 19450 server.go:257] unable to load client CA file /etc/kubernetes/pki/WRONG-CA-FILE.crt: ...
```

These errors point to the kubelet configuration referencing a missing or incorrect client CA file.

### Inspect kubelet configuration files

Kubelet reads two key files:

* `/etc/kubernetes/kubelet.conf` — kubeconfig that kubelet uses to authenticate to the API server
* `/var/lib/kubelet/config.yaml` — KubeletConfiguration used by the kubelet process

List and inspect them:

```bash theme={null}
ls /var/lib/kubelet/
cat /var/lib/kubelet/config.yaml
```

Excerpt showing the problematic setting:

```yaml theme={null}
apiVersion: kubelet.config.k8s.io/v1beta1
authentication:
  x509:
    clientCAFile: /etc/kubernetes/pki/WRONG-CA-FILE.crt
authorization:
  mode: Webhook
  webhook:
    cacheAuthorizedTTL: 0s
    cacheUnauthorizedTTL: 0s
...
```

The `authentication.x509.clientCAFile` points to `/etc/kubernetes/pki/WRONG-CA-FILE.crt`, which does not exist and prevents the kubelet from starting.

Before editing kubelet config files, make a backup: `cp /var/lib/kubelet/config.yaml /var/lib/kubelet/config.yaml.bak`. Editing kubelet parameters can prevent the agent from starting—ensure you have console access to the node.

### Fix the `clientCAFile` path and restart kubelet

Edit `/var/lib/kubelet/config.yaml` and correct the CA path to the cluster CA (typically `/etc/kubernetes/pki/ca.crt`):

```yaml theme={null}
authentication:
  x509:
    clientCAFile: /etc/kubernetes/pki/ca.crt
```

Save the file, then restart kubelet:

```bash theme={null}
service kubelet restart
service kubelet status
```

After kubelet starts successfully, check the node status from the control plane:

```bash theme={null}
# On controlplane
k get nodes
```

You should see `node01` return to `Ready`.

## 5) Recurrence — kubelet running but cannot register with API server

If `service kubelet status` shows `active (running)` yet the node is `NotReady`, check the kubelet logs for connection or registration errors:

```text theme={null}
E0422 23:12:26.499538 24060 kubelet_node_status.go:93] Unable to register node "node01" with API server: Post "https://controlplane:6553/api/v1/nodes": dial tcp 10.54.130.2:6553: connect: connection refused
E0422 23:12:25.950582 24060 controller.go:144] failed to ensure lease exists, will retry in 7s, error: Get "https://controlplane:6553/apis/coordination.k8s.io/v1/namespaces/kube-node-lease/leases/node01?timeout=10s": dial tcp 10.54.130.2:6553: connect: connection refused
```

These logs show kubelet is trying to reach the API server on port `6553` — the typical secure API port is `6443`. This incorrect endpoint is usually defined in the kubelet kubeconfig.

### Inspect the kubelet kubeconfig

Open the kubeconfig used by kubelet:

```bash theme={null}
cat /etc/kubernetes/kubelet.conf
```

Excerpt showing the wrong server address:

```yaml theme={null}
clusters:
- cluster:
    certificate-authority-data: ...
    server: https://controlplane:6553
  name: default-cluster
...
users:
- name: default-auth
  user:
    client-certificate: /var/lib/kubelet/pki/kubelet-client-current.pem
    client-key: /var/lib/kubelet/pki/kubelet-client-current.pem
```

### Fix the API server port and restart kubelet

Edit `/etc/kubernetes/kubelet.conf` and change the `server` URL to the correct API server port (usually `6443`):

```yaml theme={null}
server: https://controlplane:6443
```

Save, then restart kubelet:

```bash theme={null}
service kubelet restart
service kubelet status
```

Confirm kubelet logs show successful registration, and verify node status from the control plane:

```bash theme={null}
# On controlplane
k get nodes
```

Expected result:

```text theme={null}
NAME           STATUS   ROLES                 AGE   VERSION
controlplane   Ready    control-plane,master  51m   v1.20.0
node01         Ready    ` <none> `            50m   v1.20.0
```

## 6) Summary: troubleshooting checklist for worker nodes

Follow this checklist when a worker node is `NotReady`:

| Step | What to check | Commands / Examples |
| - | - | - |
| 1 | Identify failing nodes from control plane | `k get nodes` |
| 2 | SSH to worker node | `ssh node01` |
| 3 | Check kubelet service status | `service kubelet status` |
| 4 | If inactive/failed — start and inspect logs | `service kubelet start` then `journalctl -u kubelet --since "5 minutes ago"` |
| 5 | If kubelet restarts with exit code — check KubeletConfiguration | `cat /var/lib/kubelet/config.yaml` — look for `authentication.x509.clientCAFile` |
| 6 | If kubelet running but cannot contact API — check kubelet kubeconfig | `cat /etc/kubernetes/kubelet.conf` — verify `server: https://<controlplane>:6443` |
| 7 | After any fix — restart kubelet and verify node from control plane | `service kubelet restart` then `k get nodes` |

Key things to watch in kubelet logs:

* Errors loading config or client CA files (fix paths in `/var/lib/kubelet/config.yaml`)
* TLS/client auth failures (verify cert paths in `/etc/kubernetes/kubelet.conf` and `/var/lib/kubelet/pki/`)
* Connection refused or wrong port (ensure `server` points to `:6443` or your API server address)

Useful references:

* Kubernetes kubelet configuration: [https://kubernetes.io/docs/reference/command-line-tools-reference/kubelet/](https://kubernetes.io/docs/reference/command-line-tools-reference/kubelet/)
* Kubernetes node troubleshooting: [https://kubernetes.io/docs/tasks/debug-application-cluster/debug-cluster/](https://kubernetes.io/docs/tasks/debug-application-cluster/debug-cluster/)

That completes the lab. Start troubleshooting from the control plane to locate the `NotReady` node, then inspect the kubelet service, logs, and configuration on the worker to restore node readiness.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/aff99955-65fd-443e-950f-3b25d3311bc2/lesson/02a49efd-57fb-40fb-853e-da05e4f30eee)
