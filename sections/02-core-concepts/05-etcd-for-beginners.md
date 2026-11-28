# etcd for Beginners

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/etcd-for-Beginners/page.md

> Introduction to etcd, explaining key value stores, basic usage with etcdctl, quick local setup, and pointers to advanced topics like clustering, Raft, and production operation.

This is a concise introduction to etcd for beginners. It covers the core concepts: what etcd is, how key-value stores differ from other database types, and how to get started quickly with the etcd binary and the `etcdctl` client. If you already understand etcd basics, you can skip ahead to more advanced material that covers clustering, Raft, and production operation.

![A presentation slide titled "etcd For Beginners" with the etcd hexagonal logo on a dark blue curved background. A small "© Copyright KodeKloud" notice appears in the bottom-left.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/etcd-for-Beginners/etcd-beginners-presentation-slide-kodekloud.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=30ea47ef636169617cf8042c24d5676e)

This article focuses on foundational topics. Information about etcd’s role in Kubernetes (the cluster state store), HA setups, and Raft internals is covered in separate, more advanced guides.

![A presentation slide titled "Objectives" with a dark left panel and numbered teal markers down the center. It lists four topics: "What is etcd?", "What is a Key‑Value Store?", "How to get started quickly?", and "How to operate etcd?".](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/etcd-for-Beginners/etcd-objectives-keyvalue-gettingstarted-operations.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=44b1ebc3bbb43ef697321cd268516dfa)

This introduction does not go into cluster operation or consensus algorithms. See the advanced resources referenced at the end for distributed system details, Raft, and production best practices.

![A presentation slide titled "Objectives" showing a vertical list of items 05–08: "Distributed system," "How etcd Operates," "RAFT Protocol," and "Best practices on number of nodes." The design has a dark blue left column and white right area with blue numbered markers.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/etcd-for-Beginners/objectives-etcd-raft-node-count.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=77a4eb9cc212765fe7211d813cf42030)

What is etcd?

etcd is a distributed, reliable key-value store that is designed to be simple, secure, and fast. It provides a stable, consistent storage layer suitable for service discovery, leader election, and storing critical cluster configuration (for example, Kubernetes uses etcd as its primary data store).

What is a key-value store?

A key-value store maps unique keys to opaque values. Values may be simple strings, binary blobs, or structured documents (e.g., JSON). To understand where key-value stores fit, compare them briefly with relational and document databases.

Relational databases

Relational (SQL) databases store data in tables with rows and columns. Each table row is an entity; columns define a strict schema. Changing the schema (for example, adding a column) alters the table definition and affects all rows.

![A presentation slide titled "Relational Database" showing a table with columns for Name, Age, Location, Salary, and Grade. The table contains sample entries (e.g., John Doe, Dave Smith, Aryan Kumar, Lauren Rob, Lily Oliver) with corresponding ages, cities (New York/Bangalore), salaries, and grades.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/etcd-for-Beginners/relational-database-sample-table.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=0fe04b6db19a201e579e3610d5ecd9f1)

Relational databases:

* Enforce a strict schema and table structure.
* Support complex queries (joins) using SQL.
* Offer strong consistency for transactional workloads.
* Are best for highly structured data and complex relational queries.

Document stores

Document databases store each record as a document (commonly JSON). Documents are schema-flexible: each document can have its own set of fields. This fits semi-structured data and evolving schemas.

![A presentation slide titled "Document Store" showing several key–value tables with rows like Name, Age, Location and Salary filled with example values (e.g., John Doe, Dave Smith, New York). The tables have blue headers and are arranged in a grid on a dark background.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/etcd-for-Beginners/document-store-key-value-tables.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=02e362176848a004f219cd8a636b583c)

Document stores:

* Are schema-flexible and often use JSON/BSON formats.
* Make it easy to evolve records without costly schema migrations.
* Are less convenient for complex multi-document joins.
* Are a good fit for semi-structured application data.

Key-value stores

A key-value store is the simplest storage model: each value is stored and retrieved by a unique key. The value is typically treated as opaque by the store; application logic interprets the value’s structure.

Examples of key/value pairs:

```json theme={null}
{
  "Key": "name",
  "Value": "John Doe"
}
```

```json theme={null}
{
  "Key": "location",
  "Value": "New York"
}
```

```json theme={null}
{
  "Key": "user:john_doe",
  "Value": "{\"name\": \"John Doe\", \"age\": 45, \"location\": \"New York\", \"salary\": 5000}"
}
```

Key-value stores:

* Are schema-less and highly flexible.
* Optimize for very fast lookups by key.
* Do not generally support complex queries or joins.
* Are ideal for configurations, leader election, service discovery, and other fast-access patterns.

![A slide titled "Key-Value Store" showing a comparison table of three database types—Relational DB, Document Store, and Key-Value Store—across attributes like schema, complex queries, performance, flexibility, and best use cases. It notes relational DBs are schema-based with SQL and rigid structure, document stores are flexible for un/semi-structured data, and key-value stores are very fast for simple lookups.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/etcd-for-Beginners/key-value-store-vs-relational-document.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=bd6c2bc2d06e6247c3d88afc41365957)

Quick reference: database model comparison

| Resource Type | Schema | Query Complexity | Best for |
| - | - | - | - |
| Relational DB | Strict schema | Complex queries / joins | Structured transactional data |
| Document Store | Schema-flexible | Moderate (document-level) | Semi-structured data, evolving schemas |
| Key-Value Store | Schema-less | Simple (get by key) | Fast lookups, configuration, discovery |

etcd in this landscape

etcd is a distributed key-value store built for consistency and reliability in distributed systems. In Kubernetes, etcd stores cluster state, configuration, and secrets (when not using other secret stores). The distributed and consensus aspects (Raft) enable strong consistency; those operational details are covered in advanced documentation.

Quick start — Installing and running etcd

The fastest way to try etcd locally is to download the prebuilt archive from the etcd GitHub Releases page, extract it, and run the binaries.

Example (replace `v3.5.0` with the desired release for your OS):

```bash theme={null}
curl -L https://github.com/etcd-io/etcd/releases/download/v3.5.0/etcd-v3.5.0-linux-amd64.tar.gz -o etcd-v3.5.0-linux-amd64.tar.gz
tar xzvf etcd-v3.5.0-linux-amd64.tar.gz
```

Running a single etcd server (testing)

From the extracted directory you can run the etcd server binary directly. By default, etcd listens on port `2379` for client requests.

```bash theme={null}
# Start etcd in the foreground for testing
./etcd
```

In production, run etcd as a systemd service, a managed container, or a Kubernetes pod with proper security, storage, and clustering. The single-node command above is intended for local testing.

Using the etcd client: etcdctl

The distribution includes the `etcdctl` command-line client to interact with the key-value store.

Common commands:

| Action | Command |
| - | - |
| Put a key/value | `./etcdctl put key1 value1` |
| Get a key | `./etcdctl get key1` |
| Delete a key | `./etcdctl del key1` |
| Check client version | `./etcdctl version` |

Example interaction:

```bash theme={null}
# Put
./etcdctl put key1 value1

# Get
./etcdctl get key1
# Output:
# key1
# Delete
./etcdctl del key1
```

Note on etcdctl API versions:
etcd v2 used older commands (e.g., `set`, `rm`). Modern etcd (v3+) uses `put`, `get`, and `del`, and supports transactions and advanced operations.

![An infographic timeline of etcd versions showing release dates for v0.1 through v3.5, alongside a small table comparing etcdctl commands (v2 vs v3) and milestones like CNCF incubation and graduation.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/etcd-for-Beginners/etcd-versions-timeline-etcdctl-comparison.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=b8cf336d371dae2f56c9206ca1a9cc80)

etcd release history and the v2 → v3 transition

* etcd v0.1 — initial release (Aug 2013).
* etcd v2 (Feb 2015) — Raft redesign and improved write semantics.
* etcd v3 (Jan 2017) — performance and API improvements, transactions support.
* Nov 2018 — etcd accepted into CNCF incubation; graduated in 2020.
* v3.5+ — incremental optimizations and stability improvements.

If your environment uses an older etcdctl API by default, explicitly set the client API to v3:

```bash theme={null}
ETCDCTL_API=3 ./etcdctl put key1 value1
```

Use `./etcdctl version` to confirm the client/server versions and API compatibility.

Wrap-up

* etcd is a lightweight, high-performance distributed key-value store designed for consistency and reliability.
* It’s commonly used as the backing store for Kubernetes and other distributed systems that need a consistent configuration and coordination store.
* Start by running a single etcd instance and experimenting with `etcdctl put/get/del`. Clustering, Raft consensus, high-availability, backups, and operational hardening are advanced topics that you should explore next.

Links and references

* etcd GitHub Releases: `https://github.com/etcd-io/etcd/releases`
* etcd documentation: [https://etcd.io/docs/](https://etcd.io/docs/)
* Kubernetes etcd usage and best practices: [https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/](https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/7f4bf5f0-6a1f-4644-8a07-42a1d330c4c3)
