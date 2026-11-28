# Lab Solution View Certification Details

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Lab-Solution-View-Certification-Details/page.md

> Guide to locating Kubernetes control plane certificate files, inspecting certificates with openssl, and troubleshooting kube-apiserver and etcd mutual TLS and connectivity errors.

In this lesson we walk through a practical solution for the lab on inspecting and troubleshooting Kubernetes TLS certificates. You'll learn how to locate the kube-apiserver and etcd static pod manifests, identify the certificate and key files they reference, inspect certificate details (CN, issuer, SANs, validity) with `openssl`, and follow two real troubleshooting scenarios where kube-apiserver lost connectivity because of certificate path or CA mismatches — including diagnosis and remediation steps.

Key topics: kube-apiserver TLS, etcd TLS, certificate paths, openssl inspection, kube-apiserver ↔ etcd mTLS troubleshooting, kubectl connection errors.

***

## 1) Locate the kube-apiserver manifest and certificate paths

Static pod manifests live under `/etc/kubernetes/manifests`. Open the kube-apiserver manifest to discover which certificate and key files the API server uses.

```yaml theme={null}
# /etc/kubernetes/manifests/kube-apiserver.yaml (excerpt)
namespace: kube-system
spec:
  containers:
  - command:
    - kube-apiserver
    - --advertise-address=10.46.98.9
    - --allow-privileged=true
    - --authorization-mode=Node,RBAC
    - --client-ca-file=/etc/kubernetes/pki/ca.crt
    - --enable-admission-plugins=NodeRestriction
    - --enable-bootstrap-token-auth=true
    - --etcd-cafile=/etc/kubernetes/pki/etcd/ca.crt
    - --etcd-certfile=/etc/kubernetes/pki/apiserver-etcd-client.crt
    - --etcd-keyfile=/etc/kubernetes/pki/apiserver-etcd-client.key
    - --etcd-servers=https://127.0.0.1:2379
    - --insecure-port=0
    - --kubelet-client-certificate=/etc/kubernetes/pki/apiserver-kubelet-client.crt
    - --kubelet-client-key=/etc/kubernetes/pki/apiserver-kubelet-client.key
    - --kubelet-preferred-address-types=InternalIP,ExternalIP,Hostname
    - --proxy-client-cert-file=/etc/kubernetes/pki/front-proxy-client.crt
    - --proxy-client-key-file=/etc/kubernetes/pki/front-proxy-client.key
    - --requestheader-allowed-names=front-proxy-client
    - --requestheader-client-ca-file=/etc/kubernetes/pki/front-proxy-ca.crt
    - --secure-port=6443
    - --service-account-issuer=https://kubernetes.default.svc.cluster.local
    - --service-account-key-file=/etc/kubernetes/pki/sa.pub
    - --service-account-signing-key-file=/etc/kubernetes/pki/sa.key
    - --service-cluster-ip-range=10.96.0.0/12
    - --tls-cert-file=/etc/kubernetes/pki/apiserver.crt
    - --tls-private-key-file=/etc/kubernetes/pki/apiserver.key
  image: k8s.gcr.io/kube-apiserver:v1.20.0
  imagePullPolicy: IfNotPresent
  livenessProbe:
    failureThreshold: 8
    httpGet:
      host: 10.46.98.9
```

From this manifest you can identify the most important cert/key paths used by kube-apiserver:

| Purpose | File path |
| - | - |
| API server TLS cert (serves HTTPS) | `/etc/kubernetes/pki/apiserver.crt` |
| API server TLS key | `/etc/kubernetes/pki/apiserver.key` |
| APIServer → etcd client cert | `/etc/kubernetes/pki/apiserver-etcd-client.crt` |
| APIServer → etcd client key | `/etc/kubernetes/pki/apiserver-etcd-client.key` |
| APIServer → etcd CA (trusted CA for etcd) | `/etc/kubernetes/pki/etcd/ca.crt` |
| APIServer → kubelet client cert | `/etc/kubernetes/pki/apiserver-kubelet-client.crt` |
| APIServer → kubelet client key | `/etc/kubernetes/pki/apiserver-kubelet-client.key` |
| Request header (front-proxy) client cert/key and CA | `/etc/kubernetes/pki/front-proxy-client.crt`, `/etc/kubernetes/pki/front-proxy-client.key`, `/etc/kubernetes/pki/front-proxy-ca.crt` |

Note: These files typically live under `/etc/kubernetes/pki` and subdirectories. If any path in the manifest points to a non-existent file, the static pod will fail to start and kubelet logs (or the container logs) will show the error.

***

## 2) etcd manifest and its server/peer certificates

Open the etcd static pod manifest (for example `/etc/kubernetes/manifests/etcd.yaml`) to see how etcd is configured for server and peer TLS:

```yaml theme={null}
# /etc/kubernetes/manifests/etcd.yaml (excerpt)
kind: Pod
metadata:
  labels:
    component: etcd
    tier: control-plane
  name: etcd
  namespace: kube-system
spec:
  containers:
  - command:
    - etcd
    - --advertise-client-urls=https://10.46.98.9:2379
    - --cert-file=/etc/kubernetes/pki/etcd/server.crt
    - --client-cert-auth=true
    - --data-dir=/var/lib/etcd
    - --initial-advertise-peer-urls=https://10.46.98.9:2380
    - --initial-cluster=controlplane=https://10.46.98.9:2380
    - --key-file=/etc/kubernetes/pki/etcd/server.key
    - --listen-client-urls=https://127.0.0.1:2379,https://10.46.98.9:2379
    - --listen-metrics-urls=http://127.0.0.1:2381
    - --listen-peer-urls=https://10.46.98.9:2380
    - --name=controlplane
    - --peer-cert-file=/etc/kubernetes/pki/etcd/peer.crt
    - --peer-client-cert-auth=true
    - --peer-key-file=/etc/kubernetes/pki/etcd/peer.key
    - --peer-trusted-ca-file=/etc/kubernetes/pki/etcd/ca.crt
    - --trusted-ca-file=/etc/kubernetes/pki/etcd/ca.crt
  image: k8s.gcr.io/etcd:3.4.13-0
```

Important etcd files:

| Purpose | File path |
| - | - |
| etcd server certificate | `/etc/kubernetes/pki/etcd/server.crt` |
| etcd server private key | `/etc/kubernetes/pki/etcd/server.key` |
| etcd trusted CA (server & peer) | `/etc/kubernetes/pki/etcd/ca.crt` |
| etcd peer certificate | `/etc/kubernetes/pki/etcd/peer.crt` |
| etcd peer key | `/etc/kubernetes/pki/etcd/peer.key` |

Anything related to etcd server/peer TLS should be under `/etc/kubernetes/pki/etcd`. If etcd logs reference missing files, verify the directory listing with `ls /etc/kubernetes/pki/etcd`.

***

## 3) Inspect certificate details with openssl

Use `openssl x509` to inspect certificate Subject (CN), Issuer (CA), SAN entries, and validity.

* To inspect the kube-apiserver certificate:

```bash theme={null}
openssl x509 -in /etc/kubernetes/pki/apiserver.crt -text -noout
```

Example relevant output (excerpt):

```text theme={null}
Certificate:
    Data:
        Version: 3 (0x2)
        Serial Number: 231788572510502865 (0x3377a7a877bbfd1)
    Signature Algorithm: sha256WithRSAEncryption
    Issuer: CN = kubernetes
    Validity
        Not Before: Apr 17 21:17:20 2022 GMT
        Not After : Apr 17 21:17:20 2023 GMT
    Subject: CN = kube-apiserver
    X509v3 Subject Alternative Name:
        DNS:controlplane, DNS:kubernetes, DNS:kubernetes.default, DNS:kubernetes.default.svc,
        DNS:kubernetes.default.svc.cluster.local, IP Address:10.96.0.1, IP Address:10.46.98.9
```

Takeaways:

* Subject CN: `kube-apiserver`.

* Issuer (signing CA): `kubernetes`.

* SANs: hostnames and IPs the cert is valid for. If a client name (e.g. `kube-master`) is not in the SANs, TLS will not validate that name.

* To inspect the etcd server certificate:

```bash theme={null}
openssl x509 -in /etc/kubernetes/pki/etcd/server.crt -text -noout
```

Example relevant excerpt:

```text theme={null}
Certificate:
    Data:
        Version: 3 (0x2)
        Serial Number: 809626102485369927 (0xb3c5ea68f864447)
    Signature Algorithm: sha256WithRSAEncryption
    Issuer: CN = etcd-ca
    Validity
        Not Before: Apr 17 21:17:21 2022 GMT
        Not After : Apr 17 21:17:22 2023 GMT
    Subject: CN = controlplane
    X509v3 Subject Alternative Name:
        DNS:controlplane, DNS:kubernetes, DNS:kubernetes.default, DNS:kubernetes.default.svc,
        DNS:kubernetes.default.svc.cluster.local, IP Address:10.96.0.1, IP Address:10.46.98.9
```

Takeaways:

* Subject CN: `controlplane`.
* Issuer (signing CA): `etcd-ca`.

Common validity patterns:

* API server certs are often short-lived (1 year in the example).
* Root CAs (e.g. `kubernetes CA`) often have long lifetimes (e.g. \~10 years).

If you need to inspect certificates, use `openssl x509 -in <path-to-crt> -text -noout`. Always check both the Subject and Issuer fields and the SANs to ensure identity and trust chains match the configuration.

***

## 4) Troubleshooting: kubectl stops responding after a change window

Symptom:

```text theme={null}
The connection to the server was refused - did you specify the right host or port?
```

kubectl cannot reach kube-apiserver. Since kube-apiserver runs as a static pod on the control-plane node, start by inspecting the control-plane containers and their logs.

Example commands (adjust for your container runtime, e.g., `crictl`, `ctr`, `docker`):

```bash theme={null}
# list the kube-apiserver container (Docker example)
docker ps -a | grep kube-apiserver

# view logs
docker logs <kube-apiserver-container-id>
```

### 4.1 Symptom: kube-apiserver logs show repeated connection errors to etcd

Example kube-apiserver log lines:

```text theme={null}
... parsed scheme: "endpoint"
... ccResolverWrapper: sending new addresses to cc: [{https://127.0.0.1:2379 <nil> 0 <nil>}]
W ... grpc: addrConn.createTransport failed to connect to {https://127.0.0.1:2379 ...}. Err: connection error: desc = "transport: Error while dialing dial tcp 127.0.0.1:2379: connect: connection refused". Reconnecting...
```

This indicates kube-apiserver cannot connect to etcd at `127.0.0.1:2379` (connection refused). Inspect etcd container logs and the etcd manifest.

### 4.2 Root cause example #1: etcd manifest references a nonexistent certificate file

etcd logs might include:

```text theme={null}
embed: ClientTLS: cert = /etc/kubernetes/pki/etcd/server-certificate.crt, key = /etc/kubernetes/pki/etcd/server.key, trusted-ca = /etc/kubernetes/pki/etcd/ca.crt, client-cert-auth = true, crl-file =
...
C | etcdmain: open /etc/kubernetes/pki/etcd/server-certificate.crt: no such file or directory
```

But the actual directory contains:

```bash theme={null}
ls /etc/kubernetes/pki/etcd
# ca.crt  ca.key  healthcheck-client.crt  healthcheck-client.key  peer.crt  peer.key  server.crt  server.key
```

Diagnosis: The manifest references `/etc/kubernetes/pki/etcd/server-certificate.crt` which does not exist; the correct file is `/etc/kubernetes/pki/etcd/server.crt`.

Fix:

1. Edit `/etc/kubernetes/manifests/etcd.yaml`.
2. Correct the `--cert-file` argument to `/etc/kubernetes/pki/etcd/server.crt`.
3. Save the manifest — kubelet will detect the change and restart the static pod automatically.

After the fix:

* etcd should start and bind to `127.0.0.1:2379` and `10.46.98.9:2379`.
* kube-apiserver reconnects to etcd and kubectl begins working again.

***

## 5) Troubleshooting: TLS handshake timeout / "certificate signed by unknown authority"

Another outage symptom:

```text theme={null}
Unable to connect to the server: net/http: TLS handshake timeout
```

Investigate kube-apiserver logs and etcd logs. etcd may show many rejected connections like:

```text theme={null}
2022-04-17 22:00:27.040058 I | embed: rejected connection from "127.0.0.1:39626" (error "remote error: tls: bad certificate", ServerName "")
```

This indicates TLS client authentication or CA trust issues — etcd is actively rejecting kube-apiserver's client certs or kube-apiserver is rejecting etcd's server cert.

### 5.1 Root cause example #2: kube-apiserver configured to trust the wrong CA for etcd

Inspect the kube-apiserver manifest and confirm the `--etcd-cafile` setting. An incorrect setting looks like:

```yaml theme={null}
- --etcd-cafile=/etc/kubernetes/pki/ca.crt
```

Here `/etc/kubernetes/pki/ca.crt` may be the Kubernetes cluster CA (which issued API server certs), not the etcd CA (`/etc/kubernetes/pki/etcd/ca.crt`). If kube-apiserver is not using the CA that signed etcd's server certificate, or if etcd is not trusting the CA that signed kube-apiserver's client cert, TLS handshakes will fail.

Correct configuration should look like:

```yaml theme={null}
- --etcd-cafile=/etc/kubernetes/pki/etcd/ca.crt
- --etcd-certfile=/etc/kubernetes/pki/apiserver-etcd-client.crt
- --etcd-keyfile=/etc/kubernetes/pki/apiserver-etcd-client.key
- --etcd-servers=https://127.0.0.1:2379
```

Fix:

1. Edit `/etc/kubernetes/manifests/kube-apiserver.yaml`.
2. Point `--etcd-cafile` to the etcd CA: `/etc/kubernetes/pki/etcd/ca.crt`.
3. Ensure `--etcd-certfile`/`--etcd-keyfile` refer to the apiserver-etcd client credentials.
4. Save the manifest — kubelet will restart the kube-apiserver static pod with the new flags.

### 5.2 Result

* Once `--etcd-cafile` is corrected and the apiserver client cert/key are valid and signed by the etcd CA (or vice versa), TLS handshakes succeed.
* etcd stops rejecting connections and kube-apiserver resumes normal operation, restoring kubectl access.

***

## 6) Checklist and quick-reference when debugging kube-apiserver ↔ etcd TLS issues

* Verify static pod manifests: check `/etc/kubernetes/manifests/kube-apiserver.yaml` and `/etc/kubernetes/manifests/etcd.yaml`.
* Confirm file paths in the manifests exist on disk (`ls /etc/kubernetes/pki` and `/etc/kubernetes/pki/etcd`).
* Ensure mutual TLS alignment:
  * etcd server certs and CA are under `/etc/kubernetes/pki/etcd/` (e.g. `server.crt`, `server.key`, `ca.crt`).
  * kube-apiserver should use `--etcd-cafile=/etc/kubernetes/pki/etcd/ca.crt`.
  * kube-apiserver should present the client cert/key set via `--etcd-certfile` & `--etcd-keyfile`.
* Use openssl to inspect certificates: `openssl x509 -in <cert> -text -noout`.
* Typical log indicators:
  * Connection refused to `127.0.0.1:2379` → etcd not listening; check etcd logs and manifest file paths.
  * TLS handshake timeout / `tls: bad certificate` → CA mismatch or invalid client cert; compare issuers and CA files.
* Editing static pod manifests triggers kubelet to restart the corresponding static pod automatically.

Quick commands and examples:

| Task | Command |
| - | - |
| Inspect a certificate | `openssl x509 -in /etc/kubernetes/pki/apiserver.crt -text -noout` |
| List etcd PKI files | `ls /etc/kubernetes/pki/etcd` |
| View kube-apiserver container logs (Docker) | `docker logs <kube-apiserver-container-id>` |
| View etcd container logs (Docker) | `docker logs <etcd-container-id>` |

When debugging TLS issues, always compare the `Issuer:` field from `openssl x509 -in <cert> -text -noout` with the CA file path configured in the other component. Mismatched CAs are a common source of TLS handshake failures.

***

## Links and references

* Kubernetes concepts: [https://kubernetes.io/docs/concepts/](https://kubernetes.io/docs/concepts/)
* Kubernetes static pods: [https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/](https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/)
* etcd security and SSL/TLS: [https://etcd.io/docs/v3.4/op-guide/security/](https://etcd.io/docs/v3.4/op-guide/security/)
* OpenSSL x509 manual: [https://www.openssl.org/docs/man1.1.1/man1/openssl-x509.html](https://www.openssl.org/docs/man1.1.1/man1/openssl-x509.html)

***

This completes the walkthrough for viewing certificate details and troubleshooting kube-apiserver ↔ etcd TLS issues.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/509ce9e1-f72f-4b02-8f2a-9dde3097b364)
