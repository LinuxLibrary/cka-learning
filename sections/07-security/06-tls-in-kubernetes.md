# TLS in Kubernetes

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/TLS-in-Kubernetes/page.md

> Overview of TLS certificate roles, management, and usage to secure communication between Kubernetes components including CA, server and client certificates, naming, and rotation practices.

In this lesson we cover how TLS certificates are used to secure a Kubernetes cluster. You will learn the roles of public/private keys, Certificate Authorities (CAs), and how server and client certificates map to Kubernetes components.

Why this matters

* TLS ensures confidentiality, integrity, and authentication for communication between cluster components and administrators.
* Proper certificate management (creation, signing, rotation, storage) is fundamental for cluster security and availability.

Quick recap

* Public/private key pairs are the foundation of TLS. A server keeps a private key and presents a certificate (containing the public key) so clients can verify its identity.
* A Certificate Authority (CA) has its own key pair and signs server and client certificates. Distributing the CA’s root certificate allows clients to trust certificates signed by that CA.
* TLS can authenticate servers (server certificates) and, when configured, clients (client certificates) — enabling mTLS.

In practice you will encounter three logical certificate types:

* Server certificates — installed on services to secure their HTTPS endpoints.
* Root/CA certificates — used to sign server and client certificates.
* Client certificates — presented by clients when mutual TLS (mTLS) is required.

Naming conventions and file extensions

* Files or extensions containing the word `key` or `.key` are private keys.
* Files with `.crt` or `.pem` are typically public certificates (PEM-encoded).
* Keep private keys secret and never commit them to public repositories.

| File purpose | Common extensions | Example filenames |
| - | - | - |
| Certificate (public key) | `.crt`, `.pem` | `server.crt`, `server.pem`, `client.crt`, `client.pem` |
| Private key | `.key`, `-key.pem` | `server.key`, `server-key.pem`, `client.key`, `client-key.pem` |

Private keys usually contain the word `key` (as an extension or in the filename). Files without `key` are typically public certificates. Use this rule to avoid confusion when many files are present.

How these concepts map to a Kubernetes cluster

A Kubernetes cluster has control-plane and worker nodes. All component-to-component and administrator-to-cluster communication should be encrypted and authenticated using TLS. In general:

* Servers present server certificates to secure their endpoints.
* Clients present client certificates (or other credentials) to prove identity when required.

Common Kubernetes components that require certificates

| Component | Role | Certificate usage | Example filenames / notes |
| - | - | - | - |
| kube-apiserver | Server (and client in some flows) | Serves the Kubernetes API over HTTPS; needs a server cert and key | `api-server.crt`, `api-server.key` |
| etcd (server) | Server | Persists cluster state; exposes HTTPS to clients | `etcdserver.crt`, `etcdserver.key` |
| kubelet | Server (node endpoint) | Exposes HTTPS endpoint on each node for control-plane to connect | `kubelet.crt`, `kubelet.key` |
| Admin user / kubectl | Client | Admins authenticate to the API server with a client cert/key | `admin.crt`, `admin.key` |
| kube-scheduler | Client | Connects to the API server | `scheduler.crt`, `scheduler.key` |
| kube-controller-manager | Client | Connects to the API server | `controller-manager.crt`, `controller-manager.key` |
| kube-proxy | Client | Communicates with the API server | `kube-proxy.crt`, `kube-proxy.key` |

Server-to-server and server-as-client scenarios

* The kube-apiserver is a server for cluster clients, but it also acts as a client when connecting to other servers such as etcd or kubelets. In these flows etcd will see the API server as a client and may require client authentication.
* You can reuse the API server's serving certificate for outgoing client connections or issue a separate client certificate for the API server. Using separate certs helps separate concerns and simplifies rotation and auditing.

Grouping of certificates

* Client certificates: used by components and users to authenticate to the kube-apiserver.
* Server certificates: used by services (kube-apiserver, etcd, kubelet) to secure their HTTPS endpoints.

Kubernetes CA(s)
Kubernetes requires at least one Certificate Authority for the cluster. Common patterns:

* Single CA for all components (simpler but less isolation).
* Multiple CAs (e.g., separate CA for etcd and a different CA for control-plane components) for improved isolation and scoped trust.

Each CA has its own certificate and private key (commonly named `ca.crt` and `ca.key`). Server and client certificates are generated and signed by the CA so that components trust one another.

![An infographic showing the Kubernetes certificate layout with a Certificate Authority at the top. It groups client and server .crt/.key pairs (admin, kube-apiserver, etcd, kubelet, kube-scheduler, controller-manager, kube-proxy) into labeled boxes.](https://mintcdn.com/kodekloud-c4ac6d9a/tjRpKfuaPvPcAVKO/images/Certified-Kubernetes-Administrator-CKA/Security/TLS-in-Kubernetes/kubernetes-cert-layout-ca-client-server.jpg?fit=max\&auto=format\&n=tjRpKfuaPvPcAVKO\&q=85\&s=2c2027fa678de789b94ce13069a2282d)

Next steps

* Generate a CA private key and certificate (e.g., `ca.key` / `ca.crt`).
* Create certificate signing requests (CSRs) for each component and sign them with the CA.
* Discuss Subject Alternative Names (SANs) and Common Name (CN) usage — note that SANs are authoritative for hostname/IP verification in modern TLS clients; CN is deprecated for that purpose.
* Plan for certificate rotation, secure storage, and revocation strategies.

Always protect private key files (e.g., `*.key` and `*-key.pem`). If a private key is compromised, any certificate relying on it must be revoked and replaced.

Further reading and references

* [Kubernetes TLS documentation](https://kubernetes.io/docs/concepts/cluster-administration/certificates/)
* [etcd Security](https://etcd.io/docs/v3.5/op-guide/security/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/7af70d56-1f4b-4edc-811a-8743762b64b8)
