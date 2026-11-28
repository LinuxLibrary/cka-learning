# KubeConfig

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/KubeConfig/page.md

> Explains kubeconfig files including structure, clusters, users, contexts, credentials, certificate options, current context, and kubectl commands to view switch and manage contexts.

In this lesson we examine kubeconfig files — the configuration kubectl uses to find clusters and present credentials to the Kubernetes API. You’ve already seen how to create a client certificate and use it with curl to authenticate directly against the API server. Kubeconfig files store that same information so you don't have to type it on the command line every time.

For example, if your cluster API server is reachable at `my-kube-playground:6443`, you can use curl with the client certificate/key pair (and the CA certificate) to query the API:

```bash theme={null}
$ curl https://my-kube-playground:6443/api/v1/pods \
  --key admin.key \
  --cert admin.crt \
  --cacert ca.crt

{
  "kind": "PodList",
  "apiVersion": "v1",
  "metadata": {
    "selfLink": "/api/v1/pods"
  },
  "items": []
}
```

kubectl can send the same credentials to the API server. You can pass the server and certificate options directly to kubectl:

```bash theme={null}
$ kubectl get pods \
  --server=https://my-kube-playground:6443 \
  --client-key=admin.key \
  --client-certificate=admin.crt \
  --certificate-authority=ca.crt

No resources found.
```

Typing all of those flags every time is tedious. Instead, place the server, CA, and client credentials in a kubeconfig file and point kubectl at it. By default, kubectl looks for the kubeconfig at `~/.kube/config`. If you create the file there, you do not need to pass `--kubeconfig` on the command line.

By default, kubectl uses the file at `~/.kube/config`. You can override this with `--kubeconfig=<path>` or by setting the `KUBECONFIG` environment variable.

## What is in a kubeconfig?

A kubeconfig is a YAML file with three primary sections:

* `clusters`: Definitions of Kubernetes API servers (endpoints + CA information).
* `users`: Credentials (client identities) used to authenticate to clusters.
* `contexts`: Mappings that tie a `user` to a `cluster` and optionally a `namespace`.

Important: creating entries in a kubeconfig does not create objects inside a cluster — it only tells kubectl which credentials to present to which API server.

Quick overview table

| Section | Purpose | Common fields / example |
| - | - | - |
| `clusters` | API server endpoints and CA info | `server`, `certificate-authority` or `certificate-authority-data` |
| `users` | Client credentials for authentication | `client-certificate`/`client-key` or `client-certificate-data`/`client-key-data` |
| `contexts` | Which `user` talks to which `cluster` and which `namespace` to use | `cluster`, `user`, `namespace` (optional) |

How the earlier curl/kubectl example maps to kubeconfig:

* The API server address and CA certificate belong in a `clusters` entry.
* The admin user's key and certificate belong in a `users` entry.
* A `context` maps the `my-kube-admin` user to the `my-kube-playground` cluster so kubectl can pick them together.

## Example kubeconfig (simplified)

A real kubeconfig might look like this:

```yaml theme={null}
apiVersion: v1
kind: Config

clusters:
- name: my-kube-playground
  cluster:
    server: https://my-kube-playground:6443
    certificate-authority: /path/to/ca.crt

- name: development
  cluster:
    server: https://dev.example.com:6443
    certificate-authority: /path/to/dev-ca.crt

- name: production
  cluster:
    server: https://prod.example.com:6443
    certificate-authority: /path/to/prod-ca.crt

contexts:
- name: my-kube-admin@my-kube-playground
  context:
    cluster: my-kube-playground
    user: my-kube-admin

- name: dev-user@google
  context:
    cluster: google
    user: dev-user

- name: prod-user@production
  context:
    cluster: production
    user: prod-user

users:
- name: my-kube-admin
  user:
    client-certificate: /path/to/admin.crt
    client-key: /path/to/admin.key

- name: dev-user
  user:
    client-certificate: /path/to/dev.crt
    client-key: /path/to/dev.key

- name: prod-user
  user:
    client-certificate: /path/to/prod.crt
    client-key: /path/to/prod.key
```

## Which context does kubectl use?

Set a default context with `current-context` at the top level of the kubeconfig:

```yaml theme={null}
apiVersion: v1
kind: Config
current-context: dev-user@google

# ... clusters, contexts, users as above ...
```

If `current-context` is set to `dev-user@google`, kubectl will use the `dev-user` credentials against the `google` cluster by default — unless you override this on the command line.

## Viewing and switching contexts

Use kubectl subcommands to view and modify kubeconfig files.

* Print the kubeconfig kubectl is currently using:

```bash theme={null}
$ kubectl config view
apiVersion: v1
kind: Config
current-context: kubernetes-admin@kubernetes

clusters:
- cluster:
    certificate-authority-data: REDACTED
    server: https://172.17.0.5:6443
  name: kubernetes

contexts:
- context:
    cluster: kubernetes
    user: kubernetes-admin
  name: kubernetes-admin@kubernetes

users:
- name: kubernetes-admin
  user:
    client-certificate-data: REDACTED
    client-key-data: REDACTED
```

* Ask kubectl to read a different file:

```bash theme={null}
$ kubectl config view --kubeconfig=my-custom-config
```

* Change the current context:

```bash theme={null}
$ kubectl config use-context prod-user@production
Switched to context "prod-user@production".
```

After switching, `kubectl config view` will show `current-context: prod-user@production`. You can also add, delete, and update kubeconfig entries with other `kubectl config` subcommands — see `kubectl config --help` for details.

## Namespaces in contexts

Each context can include a `namespace` field so kubectl commands default to that namespace when the context is active:

```yaml theme={null}
apiVersion: v1
kind: Config

clusters:
- name: production
  cluster:
    server: https://172.17.0.51:6443
    certificate-authority: /etc/kubernetes/pki/ca.crt

contexts:
- name: admin@production
  context:
    cluster: production
    user: admin
    namespace: finance

users:
- name: admin
  user:
    client-certificate: /etc/kubernetes/pki/admin.crt
    client-key: /etc/kubernetes/pki/admin.key
```

With the `admin@production` context active, kubectl commands run without `-n` will operate in the `finance` namespace by default.

## File paths vs. inline data for certificates

Kubeconfig supports two ways to provide certificate credentials:

1. File paths
   * Fields: `certificate-authority`, `client-certificate`, `client-key`
   * Example: `certificate-authority: /etc/kubernetes/pki/ca.crt`

2. Inline base64-encoded contents
   * Fields: `certificate-authority-data`, `client-certificate-data`, `client-key-data`
   * The value must be the base64 encoding of the file contents (no newlines).

Using the inline `*-data` fields is convenient for a single portable kubeconfig that contains all credentials, but embedding secrets in a file increases risk if the file is exposed.

Embedding client keys or certificates directly in a kubeconfig (`*-data` fields) makes the file self-contained but also increases the risk of credential leakage. Protect files containing credentials using OS-level file permissions and secure storage.

Example cluster entry using inline CA data:

```yaml theme={null}
apiVersion: v1
kind: Config

clusters:
- name: production
  cluster:
    server: https://172.17.0.51:6443
    certificate-authority-data: LS0tLS1CRUdJTiBDRVJUSUZJQ0FURS0tLS0t...
```

Convert a certificate file to base64:

```bash theme={null}
$ base64 -w0 /etc/kubernetes/pki/ca.crt > ca.crt.base64
```

Decode base64 data back to a certificate:

```bash theme={null}
$ echo 'LS0tLS1...rest_of_base64...' | base64 --decode > ca.crt
```

(Ensure you use straight single quotes or double quotes rather than “smart quotes”.)

## Summary

* Kubeconfig centralizes cluster endpoints and user credentials for kubectl.
* The file contains `clusters`, `users`, and `contexts` sections; `current-context` selects the default.
* Contexts map a `user` to a `cluster` and can set a default `namespace`.
* Certificates can be referenced by file path or embedded as base64 data via `*-data` fields.
* kubectl provides `kubectl config` subcommands to view and modify kubeconfig files.

## Practice

Create multiple contexts for different clusters/users, switch between them with `kubectl config use-context`, and experiment with both file-based and inline credentials to learn the trade-offs.

Example of decoding a certificate (corrected):

```bash theme={null}
$ echo 'LS0t...bnJ' | base64 --decode
-----BEGIN CERTIFICATE-----
MIICWDCCAUACAQAwEzERMA8GA1UEAwwIbmV3LXlvZzZXIwggEiMA0GCSqGSIb3DQEB
AQUAA4IBDwAwggEKAoIBAQDOO0WJW+DXsAJSIrjpNo5vRIBpInzg+6xc9+UVwKki0
LfC27t+1eEnON5Muq99NevmMEOnrDUO/thyVqP2wZXNIDRXjYyF4OfBmd+5ZwyCK
v3BihhB93MJ7Qg3I3UTVz8TELgvaDknRl/jv/SxgXkokQABUTpWMx4BpSiKb0u+tE
IF5nxAttMVkDPQ7NbeZRG43b+QWlVGR/z6DW0fJnbfezOtaAydGLTZFC/wTpz52k
EcCXAwqChjBLkz2BHPR4J389D6Xb8k39pu6jypngV6uP0tIbOzpqNv0Y0qdEZpwmw
j2qEL+hZEWkkFz80INNtyT5LxMqENDCnIgwC4GZiRGbrAgMBAAGgADANBgkqhkiG
9w0BAQsFAAOCAYEAS9iS6C1uxTuf5BBYSU7QFQHLUzaINxAdYsaORRQnWHZWhHqGi4
h0K4a2zyNyj44OOiJyaD6tUW8DSxkr8BLK8Kg3srREtJql5rLZy9LRvrsJghD4gY
P9NL+aDRSxROVSqBaB2nWeYpM5cJ5TFS3lesNSNMLQ2++RMnJDQ7juPEic8/dhk
Wr2EUM6UawzykrdHImwTv2m1MY0R+DNtV1Yie+0H9/YElt+FSGjh5LSYUvI1Dqiy
413E/y3qL71WfAcuH3OsVpUUnQISMdQsq6wCsbE56CC5DhPGZlPubnKUpAwka+8E
wVQ07jG+hpknxmuFAeXgxUwo0aLAJ7ju/TDIcw==
-----END CERTIFICATE-----
```

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/61730ba4-e480-4089-a0d1-931d98cd3dff)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/7963ce63-6a50-4f9c-b197-7d23ab860144)
