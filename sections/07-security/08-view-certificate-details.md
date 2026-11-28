# View Certificate Details

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/View-Certificate-Details/page.md

> Guide to locating, inspecting, and auditing Kubernetes TLS certificates, checking SANs, issuers, expirations, and troubleshooting TLS handshake failures.

In this lesson you'll learn how to locate, inspect, and audit TLS certificates in an existing Kubernetes cluster. This is useful for troubleshooting TLS handshake failures, validating certificate issuers, and tracking expirations during a security audit.

When you join a new team as an administrator and are asked to review certificate health across a cluster, the first step is to determine how the cluster was provisioned. Certificate locations and management vary depending on the deployment method.

Kubernetes clusters are commonly provisioned in two ways:

* Self-managed (manual): control-plane binaries are often run as systemd services and certificates are managed by the cluster operator.
* kubeadm-managed: kubeadm usually generates certificates and runs control-plane components as static pods with manifests under `/etc/kubernetes/manifests`.

Identify which model your cluster uses so you know where to look for certificate references and files.

## Quick checklist

* Identify how the control plane is launched: systemd services vs kubeadm static pods.
* Collect certificate file paths from service unit files or static pod manifests.
* Inspect certificates with `openssl` to extract CN, SANs, issuer, and expiration.
* Build an inventory (spreadsheet) for ongoing tracking.
* Use logs (`journalctl`, `kubectl logs`, `crictl logs`) to find TLS handshake errors.

## Where to find certificate configuration

* Self-managed control plane (systemd): check the unit file for `ExecStart` arguments that reference certificate files.

Example unit file:

```bash theme={null}
$ cat /etc/systemd/system/kube-apiserver.service
```

Typical `kube-apiserver` unit snippet:

```ini theme={null}
[Service]
ExecStart=/usr/local/bin/kube-apiserver \
  --advertise-address=172.17.0.32 \
  --allow-privileged=true \
  --apiserver-count=3 \
  --authorization-mode=Node,RBAC \
  --bind-address=0.0.0.0 \
  --client-ca-file=/var/lib/kubernetes/ca.pem \
  --enable-swagger-ui=true \
  --etcd-cafile=/var/lib/kubernetes/ca.pem \
  --etcd-certfile=/var/lib/kubernetes/kubernetes.pem \
  --etcd-keyfile=/var/lib/kubernetes/kubernetes-key.pem \
  --kubelet-certificate-authority=/var/lib/kubernetes/ca.pem \
  --kubelet-client-key=/var/lib/kubernetes/kubernetes-key.pem \
  --kubelet-https=true \
  --tls-cert-file=/var/lib/kubernetes/kubernetes.pem \
  --tls-private-key-file=/var/lib/kubernetes/kubernetes-key.pem \
  -v=2
```

* kubeadm-managed control plane (static pods): check the static pod manifest for the API server (usually under `/etc/kubernetes/manifests`).

Example:

```bash theme={null}
$ cat /etc/kubernetes/manifests/kube-apiserver.yaml
```

You will see container `command` arguments pointing to certificate files. Example excerpt:

```yaml theme={null}
spec:
  containers:
    - command:
      - kube-apiserver
      - --authorization-mode=Node,RBAC
      - --advertise-address=172.17.0.32
      - --client-ca-file=/etc/kubernetes/pki/ca.crt
      - --etcd-cafile=/etc/kubernetes/pki/etcd/ca.crt
      - --etcd-certfile=/etc/kubernetes/pki/apiserver-etcd-client.crt
      - --etcd-keyfile=/etc/kubernetes/pki/apiserver-etcd-client.key
      - --kubelet-client-certificate=/etc/kubernetes/pki/apiserver-kubelet-client.crt
      - --kubelet-client-key=/etc/kubernetes/pki/apiserver-kubelet-client.key
      - --proxy-client-cert-file=/etc/kubernetes/pki/front-proxy-client.crt
      - --proxy-client-key-file=/etc/kubernetes/pki/front-proxy-client.key
      - --requestheader-client-ca-file=/etc/kubernetes/pki/front-proxy-ca.crt
      - --tls-cert-file=/etc/kubernetes/pki/apiserver.crt
      - --tls-private-key-file=/etc/kubernetes/pki/apiserver.key
```

Collect each referenced path as part of your audit inventory.

## Create an inventory of certificates

Maintain a spreadsheet or CSV that records, per certificate:

* File path
* Common Name (CN)
* Subject Alternative Names (SANs)
* Organization (O)
* Issuer
* Expiration date (UTC)
* Purpose / Usage (e.g., API server TLS, etcd server, kubelet client)

This makes it easy to spot soon-to-expire certs or certificates issued by an unexpected CA.

Sample inventory rows (illustrative):

| Certificate Path | CN | ALT Names | Organization | Issuer | Expiration |
| - | - | - | - | - | - |
| `/etc/kubernetes/pki/apiserver.crt` | kube-apiserver | DNS:master, DNS:kubernetes, DNS:kubernetes.default, DNS:kubernetes.default.svc, IP:10.96.0.1, IP:172.17.0.27 | | kubernetes | Feb 11 05:39:20 2020 |
| `/etc/kubernetes/pki/ca.crt` | kubernetes | | | kubernetes | Feb 8 05:39:19 2029 |
| `/etc/kubernetes/pki/apiserver-kubelet-client.crt` | kube-apiserver-kubelet-client | | system:masters | kubernetes | Feb 11 05:39:20 2020 |
| `/etc/kubernetes/pki/apiserver-etcd-client.crt` | kube-apiserver-etcd-client | | system:masters | self | Feb 11 05:39:22 2020 |
| `/etc/kubernetes/pki/etcd/ca.crt` | kubernetes | | | kubernetes | Feb 8 05:39:21 2017 |

Refer to Kubernetes docs for recommended CN/SAN values: [https://kubernetes.io/docs/tasks/tls/managing-tls-in-a-cluster/](https://kubernetes.io/docs/tasks/tls/managing-tls-in-a-cluster/)

## Inspect certificate details with OpenSSL

Use `openssl x509` to display certificate fields. Replace the path with the certificate you want to inspect.

```bash theme={null}
$ openssl x509 -in /etc/kubernetes/pki/apiserver.crt -text -noout
```

Example trimmed output:

```console theme={null}
Certificate:
    Data:
        Version: 3 (0x2)
        Serial Number: 3147495682089747350 (0x2bae26a58f090396)
    Signature Algorithm: sha256WithRSAEncryption
        Issuer: CN=kubernetes
        Validity
            Not Before: Feb 11 05:39:19 2019 GMT
            Not After : Feb 11 05:39:20 2020 GMT
        Subject: CN=kube-apiserver
    X509v3 extensions:
        X509v3 Key Usage: critical
            Digital Signature, Key Encipherment
        X509v3 Extended Key Usage:
            TLS Web Server Authentication
    X509v3 Subject Alternative Name:
        DNS:master, DNS:kubernetes, DNS:kubernetes.default,
        DNS:kubernetes.default.svc, DNS:kubernetes.default.svc.cluster.local,
        IP Address:10.96.0.1, IP Address:172.17.0.27
```

From this output you can extract:

* Subject CN (e.g., `CN=kube-apiserver`)
* SANs (DNS and IP entries)
* Issuer CN (e.g., `CN=kubernetes`)
* Not Before / Not After (validity window)
* Key usage and extended key usage to determine server/client role

Repeat for each certificate in your inventory.

Pay attention to SANs and expiration:

* Modern TLS validation prefers SANs over the CN for hostname verification.
* Expired certificates cause immediate TLS handshake failures; rotate/replace them before expiry.

![A screenshot titled "Kubernetes Documentation Page" showing two boxed tables listing certificate common names, hosts, recommended key/cert paths and command arguments on a dark blue background. The page includes a small "© Copyright KodeKloud" notice at the bottom.](https://mintcdn.com/kodekloud-c4ac6d9a/tjRpKfuaPvPcAVKO/images/Certified-Kubernetes-Administrator-CKA/Security/View-Certificate-Details/kubernetes-certificates-tables-screenshot.jpg?fit=max\&auto=format\&n=tjRpKfuaPvPcAVKO\&q=85\&s=f7c9fbf8c885c5b0b0057a9397e816ee)

## What to verify during an audit

* SAN coverage: Ensure the certificate’s SANs cover the hostnames/IPs clients use (API server cluster IP, service DNS names, node IPs as required).
* Issuer: Confirm certificates are issued by the expected CA (e.g., the kubeadm CA or an organization CA).
* Validity: Certificates must not be expired and should have renewal policies consistent with your security guidelines.
* Usage flags: Check Key Usage / Extended Key Usage are appropriate (server vs client certificates).
* Ownership: Confirm organization fields and intended subject match usage (e.g., `system:masters` for privileged clients).

## Troubleshooting with logs

TLS-related failures typically show up in component logs. How you collect logs depends on how the control plane runs.

* systemd-managed components:

```bash theme={null}
$ journalctl -u etcd.service -l
```

* kubeadm / pod-managed components:

```bash theme={null}
$ kubectl logs <etcd-pod-name> -n kube-system
```

Example TLS error lines:

```console theme={null}
2019-02-13 02:53:28.185588 I | embed: ClientTLS: cert = /etc/kubernetes/pki/etcd/server.crt, key = /etc/kubernetes/pki/etcd/server.key, trusted-ca = /etc/kubernetes/pki/etcd/old-ca.crt, client-cert-auth = true
WARNING: 2019/02/13 02:53:30 Failed to dial 127.0.0.1:2379: connection error: desc = "transport: authentication handshake failed: remote error: tls: bad certificate"; please retry.
```

If the API server or etcd is down and `kubectl` cannot reach the cluster, fetch container logs from the container runtime:

For runtimes with crictl (e.g., containerd):

```bash theme={null}
$ crictl ps -a
$ crictl logs <container-id>
```

Example:

```bash theme={null}
$ crictl logs 87fc
2019-02-13 02:53:28.144631 I | etcdmain: etcd Version: 3.2.18
...
WARNING: 2019/02/13 02:53:30 Failed to dial 127.0.0.1:2379: connection error: desc = "transport: authentication handshake failed: remote error: tls: bad certificate"; please retry.
```

Messages like “tls: bad certificate” mean the presented certificate failed validation (mismatched SAN/CN, wrong issuer, or expired certificate).

## Summary

* Determine how the control plane is launched (systemd vs static pods).
* Extract certificate file paths from service unit files or static pod manifests.
* Inspect certificates with `openssl` to verify CN, SANs, issuer, key usage, and expiration.
* Create and maintain a certificate inventory for proactive rotation.
* Use `journalctl`, `kubectl logs`, or `crictl logs` to diagnose TLS handshake failures.

Further reading:

* Kubernetes TLS documentation: [https://kubernetes.io/docs/tasks/tls/managing-tls-in-a-cluster/](https://kubernetes.io/docs/tasks/tls/managing-tls-in-a-cluster/)
* Lab exercises: [Labs - Certified Kubernetes Administrator with Practice Tests](https://learn.kodekloud.com/user/courses/labs-certified-kubernetes-administrator-with-practice-tests)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/f2241ff5-cbe9-4e0a-843b-cac131682ec1)
