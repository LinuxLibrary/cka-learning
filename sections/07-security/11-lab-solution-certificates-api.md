# Lab Solution Certificates API

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Lab-Solution-Certificates-API/page.md

> Guide to creating, inspecting, approving, denying, and deleting Kubernetes CertificateSigningRequest objects, encoding CSRs, retrieving issued certificates, and handling suspicious certificate requests

This guide walks through the end-to-end process for creating, approving, inspecting, denying, and deleting Kubernetes CertificateSigningRequest (CSR) objects. Scenario: a new team member, Akshay, requests cluster access. You already have Akshay's CSR and private key on the control plane under `/root`.

Contents

* Prerequisites
* Verify CSR files
* View CSR (PEM)
* Base64-encode CSR for Kubernetes manifest
* Create CSR manifest
* Apply and inspect CSR
* Approve CSR and retrieve issued certificate
* Handle suspicious CSRs: inspect, deny, delete
* Quick reference table
* Links and references

Prerequisites

* kubectl configured to connect to your control plane (you appear to be root on the control plane in these examples).
* Access to the PEM CSR file and private key (in this scenario: `/root/akshay.csr` and `/root/akshay.key`).

Verify where you are and list the CSR/key files

```bash theme={null}
root@controlplane:~# pwd
/root
root@controlplane:~# ls
akshay.csr  akshay.key
```

View the CSR (PEM format)

```bash theme={null}
root@controlplane:~# cat akshay.csr
-----BEGIN CERTIFICATE REQUEST-----
MIICvjCCAT4CAQAwETEPMA0GA1UEAwgGWYtzgaGF5MIIBjANBgkqhkiG9w0BAQEF
AAOCAQ8AMIIBCgKCAQEApzFRPPSJHgmyUQ9jVrdbR9KDN5iFpNRAPGL0T7VhIJO+
...
-----END CERTIFICATE REQUEST-----
```

Base64-encode the PEM CSR for use in a Kubernetes CSR manifest
Kubernetes expects the PEM CSR as a single-line base64 string placed in `spec.request`. Generate that one-line string using one of the following commands depending on your environment:

* GNU/Linux (coreutils base64):

```bash theme={null}
cat akshay.csr | base64 -w 0
```

* macOS (BSD base64) or if your base64 lacks `-w`:

```bash theme={null}
cat akshay.csr | base64 | tr -d '\n'
```

Copy the output (a single long base64 string) and use it in the CSR manifest below.

Create the CSR manifest
Create a file (for example `akshay.yaml`) and paste the base64 string into `spec.request`. Set `metadata.name` to `akshay` and choose an appropriate `signerName` and `usages`. Example manifest:

```yaml theme={null}
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: akshay
spec:
  request: LS0tLS1CRUdJTiBDRVJUSUZJQ0FURS0tLS0tCk1J...
  signerName: kubernetes.io/kube-apiserver-client
  usages:
  - client auth
```

Notes:

* Use `kubernetes.io/kube-apiserver-client` as the signer for client certificates intended to authenticate to the API server (`kubectl`, client certs).
* `usages` should reflect the intended purpose: `client auth`, `server auth`, `digital signature`, etc.

Apply the manifest to create the CSR object

```bash theme={null}
root@controlplane:~# kubectl apply -f akshay.yaml
certificatesigningrequest.certificates.k8s.io/akshay created
```

Inspect the CSR status (Pending until approved)

```bash theme={null}
root@controlplane:~# kubectl get csr
NAME     AGE   SIGNERNAME                             REQUESTOR           CONDITION
akshay   10s   kubernetes.io/kube-apiserver-client    kubernetes-admin    Pending
```

Approve the CSR
Approving the CSR will cause the configured signer (here, the API server) to issue a certificate.

```bash theme={null}
root@controlplane:~# kubectl certificate approve akshay
certificatesigningrequest.certificates.k8s.io/akshay approved
```

Verify Approved and Issued status

```bash theme={null}
root@controlplane:~# kubectl get csr akshay
NAME     AGE   SIGNERNAME                             REQUESTOR           CONDITION
akshay   30s   kubernetes.io/kube-apiserver-client    kubernetes-admin    Approved,Issued
```

Retrieve the issued certificate and decode it to a file
The issued certificate is placed in the CSR object's status. Use the JSONPath to extract and decode.

* GNU/Linux:

```bash theme={null}
kubectl get csr akshay -o jsonpath='{.status.certificate}' | base64 -d > akshay.crt
```

* macOS (BSD base64):

```bash theme={null}
kubectl get csr akshay -o jsonpath='{.status.certificate}' | base64 -D > akshay.crt
```

Inspect the certificate:

```bash theme={null}
openssl x509 -in akshay.crt -text -noout
```

Handling a suspicious CSR (deny / delete)
If a CSR requests highly privileged groups (for example `system:masters`) or otherwise looks malicious, do not approve it. Instead, inspect, deny, and clean up.

Inspect CSR YAML to see requested groups and usages:

```bash theme={null}
root@controlplane:~# kubectl get csr agent-smith -o yaml
# snippet of relevant fields
spec:
  groups:
  - system:masters
  - system:authenticated
  request: LS0tLS1CRUdJTiBDRVJUSUZJQ0FURS0tLS0t...
  signerName: kubernetes.io/kube-apiserver-client
  usages:
  - digital signature
  - key encipherment
  - server auth
username: agent-x
status: {}
```

Because `system:masters` is highly privileged, deny it:

```bash theme={null}
root@controlplane:~# kubectl certificate deny agent-smith
certificatesigningrequest.certificates.k8s.io/agent-smith denied
```

Confirm Denied condition

```bash theme={null}
root@controlplane:~# kubectl get csr
NAME         AGE   SIGNERNAME                              REQUESTOR                CONDITION
agent-smith  103s  kubernetes.io/kube-apiserver-client    agent-x                  Denied
akshay       2m43s kubernetes.io/kube-apiserver-client    kubernetes-admin         Approved,Issued
...
```

Delete the denied CSR to clean up:

```bash theme={null}
root@controlplane:~# kubectl delete csr agent-smith
certificatesigningrequest.certificates.k8s.io "agent-smith" deleted
```

Verify removal:

```bash theme={null}
root@controlplane:~# kubectl get csr
NAME    AGE   SIGNERNAME                              REQUESTOR           CONDITION
akshay  2m55s kubernetes.io/kube-apiserver-client    kubernetes-admin    Approved,Issued
csr-8mfn8 32m kubernetes.io/kube-apiserver-client-kubelet system:node:controlplane Approved,Issued
```

Best practices and callouts

Always verify the `spec.groups` and `usages` requested in a CSR before approving. Never approve CSRs that request `system:masters` or other highly privileged groups unless you explicitly trust the requester.

When base64-encoding the CSR for `spec.request`, ensure the encoded value is a single line (no embedded newlines). Use `base64 -w 0` on GNU systems or `base64 | tr -d '\n'` on systems where `-w` is unsupported.

Quick reference: common commands and fields

| Action | Command / Field | Notes |
| - | - | - |
| Create CSR object | `kubectl apply -f akshay.yaml` | Manifest must include `spec.request` as single-line base64. |
| View CSR list | `kubectl get csr` | Shows NAME, SIGNERNAME, REQUESTOR, CONDITION. |
| Inspect CSR YAML | `kubectl get csr <name> -o yaml` | Check `spec.groups`, `spec.usages`, `spec.signerName`. |
| Approve CSR | `kubectl certificate approve <name>` | Approves and triggers signing by the signer. |
| Deny CSR | `kubectl certificate deny <name>` | Marks the CSR Denied. |
| Delete CSR | `kubectl delete csr <name>` | Removes the CSR object. |
| Extract issued certificate | `kubectl get csr <name> -o jsonpath='{.status.certificate}'` | Use with `base64 -d` (GNU) or `base64 -D` (BSD) to decode. |
| Important manifest field | `spec.request` | Base64-encoded PEM CSR (single line). |
| Example signer for API auth | `kubernetes.io/kube-apiserver-client` | Use for client certs to authenticate to the API server. |

Links and references

* Kubernetes Certificates API: [https://kubernetes.io/docs/reference/access-authn-authz/certificate-signing-requests/](https://kubernetes.io/docs/reference/access-authn-authz/certificate-signing-requests/)
* Kubernetes kubectl certificate plugin: [https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands#certificate](https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands#certificate)
* OpenSSL: [https://www.openssl.org/](https://www.openssl.org/)

This completes the end-to-end flow for creating, approving, inspecting, denying, and deleting Kubernetes CSRs.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/33eb5b1e-0ce7-4b33-b19f-948669de967c)
