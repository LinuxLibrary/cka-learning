# JSON Path in Kubernetes

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Other-Topics/JSON-Path-in-Kubernetes/page.md

> Guide to using JSONPath with kubectl to extract, format, sort and present Kubernetes resource JSON, including examples, loops, custom columns, sorting, and best practices.

In this lesson you'll learn how to apply JSONPath expressions to kubectl output. You'll see why JSONPath is useful for filtering and formatting Kubernetes API JSON, how kubectl exposes JSON, step-by-step guidance to craft JSONPath queries, practical examples (including loops), and how to create custom columns and sort results. At the end there are suggested practice exercises to reinforce what you learned.

![A presentation slide titled "Objectives" with a dark blue left panel. To the right are teal numbered markers (06–09) listing topics: "Loops – Range," "Custom columns," "Sort," and "Practice tests and exercises."](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Other-Topics/JSON-Path-in-Kubernetes/objectives-loops-range-custom-columns-sort.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=3d4e7d651ef1438ca7895690d7a05a8e)

Getting started

* Target audience: Kubernetes administrators and engineers who need concise, scriptable views of Kubernetes resources.
* Outcome: be able to extract, format, and sort data from `kubectl` JSON responses using JSONPath and built-in kubectl formatting options.

Prerequisites

* Basic familiarity with JSONPath expressions. If you need a refresher, take a short JSONPath tutorial (for example the [JSON Path Test - Free Course](https://learn.kodekloud.com/user/courses/json-path-test-free-course)).
* Practice working with raw JSON from Kubernetes before applying expressions in scripts.

![A presentation slide titled "Prerequisite" on a dark blue background showing three rounded white buttons listing JSON Path resources: "JSON Path for Beginners on YouTube", "JSON Path Practice Tests on KodeKloud", and "JSON Path Practice Tests on Kubernetes Dataset on KodeKloud."](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Other-Topics/JSON-Path-in-Kubernetes/json-path-prerequisite-youtube-kodekloud-tests.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=ee520c4d1dcde87afb36998ab3dd6fdf)

Why use JSONPath with kubectl?
When managing production clusters you often need to inspect hundreds or thousands of objects (Nodes, Pods, Deployments, ReplicaSets, Services, Secrets, etc.). kubectl fetches resource data from the API server as JSON, but the default table output hides many useful fields. JSONPath allows you to:

* Extract precise fields from the raw JSON.
* Reformat data for scripts, reports, and monitoring checks.
* Create compact, human-friendly tabular views without external tooling.

![A presentation slide titled "Why JSON Path?" on a dark blue background. A rounded box lists reasons about large datasets, e.g., "100s of Nodes" and "1000s of PODs, Deployments, ReplicaSets."](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Other-Topics/JSON-Path-in-Kubernetes/why-jsonpath-large-datasets-1000s.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=356d60d85de2262c8251507d9e1eb40f)

How kubectl and the API server interact

* kubectl is a client that queries the Kubernetes API server.
* The API server returns resource data as JSON documents.
* kubectl converts that JSON into a default human-readable table (hiding many fields).
* Use `-o json` to inspect the full JSON returned by the API.

Example — default table vs full JSON
Default table output:

```bash theme={null}
$ kubectl get nodes
NAME    STATUS   ROLES    AGE   VERSION
master  Ready    master   40m   v1.11.3
node01  Ready    <none>   40m   v1.11.3
```

Full JSON (trimmed for clarity):

```json theme={null}
{
  "apiVersion": "v1",
  "items": [
    {
      "apiVersion": "v1",
      "kind": "Node",
      "metadata": {
        "annotations": {
          "node.alpha.kubernetes.io/ttl": "0"
        },
        "creationTimestamp": "2019-06-21T09:01:56Z",
        "labels": {
          "beta.kubernetes.io/arch": "amd64",
          "beta.kubernetes.io/os": "linux",
          "kubernetes.io/hostname": "master",
          "node-role.kubernetes.io/master": ""
        }
      },
      "status": {
        "capacity": {
          "cpu": "4"
        },
        "nodeInfo": {
          "architecture": "amd64"
        }
      }
    }
  ]
}
```

If you need more fields in `kubectl get` output, `-o wide` adds a few columns but still omits many JSON fields. Use `kubectl describe` for a human-friendly, detailed view, or JSONPath to precisely extract the fields you need.

Common report targets
Here are typical fields you might want to extract with JSONPath:

| Report | Example field / JSONPath (per item) |
| - | - |
| Name and CPU | `NODE` = `.metadata.name`, `CPU` = `.status.capacity.cpu` |
| Name and Taints | `NAME` = `.metadata.name`, `TAINTS` = `.spec.taints` |
| Name and Architecture | `NAME` = `.metadata.name`, `ARCH` = `.status.nodeInfo.architecture` |
| Pod name and image | `POD` = `.metadata.name`, `IMAGE` = `.spec.containers[*].image` |

Four-step workflow to use JSONPath with kubectl

1. Identify the kubectl command that fetches the resources you need (for example `kubectl get nodes` or `kubectl get pods --all-namespaces`).
2. Inspect the raw JSON to discover the paths you need: `kubectl get <resource> -o json` (or `-o=json`).
3. Craft a JSONPath expression that selects the needed fields. Test in a JSONPath evaluator if helpful.
4. Apply the expression with kubectl: `kubectl get <resource> -o jsonpath='<expression>'`.

If you're new to JSONPath, copy kubectl's `-o json` output into a JSONPath evaluator (for example [https://jsonpath.com](https://jsonpath.com)) to experiment before using the expression in scripts.

Important: shell quoting and escaping
Use single quotes around the `jsonpath` expression to avoid shell interpolation. If your expression contains single quotes, you may need to adjust quoting. Also, when inserting literal newline or tab characters in output, kubectl accepts `{"\n"}` and `{"\t"}` inside the JSONPath string.

Careful with shell quoting. Prefer single quotes around `-o jsonpath='...'`. If you must use double quotes, escape internal `$` or backticks. Incorrect quoting is a common cause of errors.

Examples: examine JSON and create queries

1. Pod container image — inspect JSON then extract a field

```bash theme={null}
$ kubectl get pods -o json
```

Trimmed Pod JSON (example):

```json theme={null}
{
  "apiVersion": "v1",
  "kind": "List",
  "items": [
    {
      "apiVersion": "v1",
      "kind": "Pod",
      "metadata": {
        "name": "nginx-5557945897-gznjp"
      },
      "spec": {
        "containers": [
          {
            "image": "nginx:alpine",
            "name": "nginx"
          }
        ],
        "nodeName": "node01"
      }
    }
  ]
}
```

JSONPath to the container image (example for the first item and first container):
`.items[0].spec.containers[0].image`

Use it with kubectl:

```bash theme={null}
$ kubectl get pods -o=jsonpath='{.items[0].spec.containers[0].image}'
nginx:alpine
```

2. Node fields — basic JSONPath queries
   Wrap expressions in backticks when referenced in text. Examples that list values for all items:

```bash theme={null}
$ kubectl get nodes -o=jsonpath='{.items[*].metadata.name}'
master node01

$ kubectl get nodes -o=jsonpath='{.items[*].status.nodeInfo.architecture}'
amd64 amd64

$ kubectl get nodes -o=jsonpath='{.items[*].status.capacity.cpu}'
4 4

$ kubectl get nodes -o=jsonpath='{.items[*].metadata.name} {.items[*].status.capacity.cpu}'
master node01 4 4
```

Formatting output: newline and tab
To create multi-line or columned output, insert literal newline and tab characters inside the JSONPath string using `{"\n"}` and `{"\t"}`:

```bash theme={null}
$ kubectl get nodes -o=jsonpath='{.items[*].metadata.name} {"\n"} {.items[*].status.capacity.cpu}'
master node01
4 4
```

Loops with `range` — clean column output
To produce tidy per-item rows, iterate over `.items` using the `range` construct. The pattern:

* Start: `{range .items[*]}`
* Inside: prepend fields with `.` (e.g., `{.metadata.name}`)
* Use `{"\t"}` and `{"\n"}` for tabs and newlines
* Close: `{end}`

Example — print Name and CPU in columns:

```bash theme={null}
$ kubectl get nodes -o=jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.capacity.cpu}{"\n"}{end}'
master  4
node01  4
```

Custom columns (-o=custom-columns)
`-o=custom-columns` provides a simpler way to generate columns without manual JSONPath loops. Column definitions use `COLUMN_NAME:JSONPath` pairs, and the JSONPath is implicitly relative to each item (so omit `.items[*]`).

Example:

```bash theme={null}
$ kubectl get nodes -o=custom-columns=NODE:.metadata.name,CPU:.status.capacity.cpu
NODE     CPU
master   4
node01   4
```

Sorting results with --sort-by
Sort the output by a per-item JSON field using `--sort-by=<jsonpath>` (use the same per-item path as in custom-columns):

Example — sort by name and print custom columns:

```bash theme={null}
$ kubectl get nodes --sort-by=.metadata.name -o=custom-columns=NODE:.metadata.name,CPU:.status.capacity.cpu
NODE    CPU
master  4
node01  4
```

Quick reference table — kubectl output options

| Option | Purpose | Example |
| - | - | - |
| `-o json` | Show raw JSON from the API server | `kubectl get pods -o json` |
| `-o jsonpath='<expr>'` | Extract fields using a JSONPath expression | `kubectl get nodes -o jsonpath='{.items[*].metadata.name}'` |
| `-o=custom-columns` | Simple per-item column output | `kubectl get pods -o=custom-columns=POD:.metadata.name,IMAGE:.spec.containers[*].image` |
| `--sort-by=<jsonpath>` | Sort results by a JSON field (per-item path) | `kubectl get nodes --sort-by=.metadata.name` |

Best practices

* Always inspect `kubectl get <resource> -o json` first to confirm JSON paths.
* Prefer `-o=custom-columns` for simple tabular reports.
* Use `jsonpath` with `range` for complex or mixed fields.
* Be mindful of shell quoting when embedding JSONPath expressions in scripts.
* Test expressions interactively before using them in automation.

Summary

* kubectl gets data from the API server as JSON; the default table hides many fields.
* JSONPath lets you extract and format those fields for reporting and automation.
* Use the `range` construct to produce per-item rows, or `-o=custom-columns` for simpler column definitions.
* Use `--sort-by` to control output order by a JSON field.

Practice exercises

* Extract all pod names and their images across a namespace.
* Create a custom-columns report that shows Pod, Node, and RestartCounts.
* Sort nodes by CPU capacity and display `NODE` and `CPU`.

That's it for this lesson — try the practice exercises to apply what you've learned and solidify your JSONPath skills with kubectl.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/a00f585e-f8a2-4fb4-a438-c8af224ca342/lesson/857860e8-373b-4ed3-ad13-d8dc69ea8e2a)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/a00f585e-f8a2-4fb4-a438-c8af224ca342/lesson/c1df5a24-2c6a-4cf9-83fb-bc6f599e2b2b)
