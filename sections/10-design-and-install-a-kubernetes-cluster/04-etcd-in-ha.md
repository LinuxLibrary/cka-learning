# etcd in HA

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Design-and-Install-a-Kubernetes-Cluster/etcd-in-HA/page.md

> Guide to deploying and operating etcd in high availability for Kubernetes, covering Raft consensus, quorum, topology, secure installation, and operational best practices.

In this lesson we'll cover etcd in a high-availability (HA) configuration — a critical part of running a resilient Kubernetes control plane. We'll briefly recap what etcd is, then focus on cluster configuration, Raft consensus, leader election, quorum, deployment topology, and practical installation steps.

## What is etcd?

etcd is a distributed, reliable key-value store designed for simplicity, security, and speed. It stores structured data (JSON, YAML, etc.) as individual objects (documents) keyed by a path. Each key holds an independent value, so updates to one key do not affect others.

![A slide titled "Key-Value Store" showing several small tables of key–value pairs (Name, Age, Location, Salary) with example entries such as John Doe, Dave Smith, Aryan Kumar, Lauren Rob, and Lily Oliver. The layout illustrates storing person attributes as keys and values.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Design-and-Install-a-Kubernetes-Cluster/etcd-in-HA/key-value-store-person-attributes.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=b43f037238f5fee14969090109fa46e8)

Examples of stored documents (JSON):

```json theme={null}
{
  "name": "John Doe",
  "age": 45,
  "location": "New York",
  "salary": 5000
}
```

```json theme={null}
{
  "name": "Dave Smith",
  "age": 34,
  "location": "New York",
  "salary": 4000,
  "organization": "ACME"
}
```

```json theme={null}
{
  "name": "Aryan Kumar",
  "age": 10,
  "location": "New York",
  "Grade": "A"
}
```

```json theme={null}
{
  "name": "Lily Oliver",
  "age": 15,
  "location": "Bangalore",
  "Grade": "B"
}
```

```json theme={null}
{
  "name": "Lauren Rob",
  "age": 13,
  "location": "Bangalore",
  "Grade": "C"
}
```

As datasets grow in complexity, structured formats like JSON/YAML make it easy to store and query hierarchical information — which etcd handles efficiently.

## etcd is distributed

etcd is commonly deployed as a cluster across multiple nodes to provide durability and availability of critical control-plane state (for example, Kubernetes metadata). Each member maintains a full copy of the data, so reads can be served locally and writes are replicated across members to ensure consistency.

![A dark-themed diagram titled "Consistent" showing three identical server boxes, each labeled "2379" with a stacked-database icon and up/down "READ/WRITE" arrows above them. It visually represents three consistent nodes handling read/write operations.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Design-and-Install-a-Kubernetes-Cluster/etcd-in-HA/consistent-nodes-2379-read-write.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=4015d2e6fd7953c6928ea454ae648503)

Read behavior:

* Followers can serve local reads for lower latency, but those can be stale.
* For strongly consistent (linearizable) reads, the follower must confirm with the leader.

Write behavior:

* All writes are serialized by the leader and replicated to followers.
* A write is considered committed only after a majority of members acknowledge it.

## Write handling and leader election (Raft)

When a client issues a write, the request is handled by the cluster leader:

* If a follower receives the client request, it forwards it to the leader.
* The leader appends the write to its log and replicates the entry to followers.
* The leader marks the write committed only after a majority of members confirm the log entry.

![A dark-themed diagram titled "Write" showing three server/device cards each with a "2379" label and a stacked-database icon. Two labeled name inputs ("John" and "Joe") have arrows pointing down to the left and right servers, indicating write operations.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Design-and-Install-a-Kubernetes-Cluster/etcd-in-HA/write-diagram-2379-servers-john-joe.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=662121442826701903072eb8d2622620)

etcd implements the Raft consensus algorithm to provide:

* Leader election: a single leader serializes writes.
* Log replication: the leader replicates entries to followers.
* Heartbeats: the leader periodically sends heartbeats; missing heartbeats trigger new elections.

Typical three-node election flow:

* Nodes start without a leader and run randomized election timeouts.
* The first node whose timeout expires becomes a candidate and requests votes.
* If it receives votes from a majority, it becomes leader and begins sending heartbeats.
* If the leader fails or is partitioned, followers trigger a new election.

## Quorum and fault tolerance

etcd requires a quorum (majority) to commit writes. For n members:

quorum = floor(n / 2) + 1

| Cluster size (n) | Quorum (majority) | Tolerated failures |
| - | -: | -: |
| 1 | 1 | 0 |
| 3 | 2 | 1 |
| 5 | 3 | 2 |
| 6 | 4 | 2 |

Notes:

* A write commits only when the quorum has persisted the entry.
* Followers that were offline will catch up when they rejoin.
* Even-sized clusters are more vulnerable to split-brain scenarios because they can split into equal halves without a quorum.

Prefer odd-sized etcd clusters (3 or 5 members). Odd sizes maximize the chance one partition contains a quorum, reducing downtime risk during network partitions.

Do not run production etcd on a single node. For HA, use at least 3 members and ensure you have a tested backup and recovery plan for etcd data.

Practical guidance:

* Minimum HA cluster: 3 members (tolerates one failure).
* Typical production choices: 3 or 5 members depending on fault-tolerance needs.
* Avoid more than 5 members unless required — larger clusters increase coordination overhead.

## Design choices and topology

Two common topologies:

* Stacked topology: etcd runs on the same machines as the Kubernetes control-plane components (API server, controller-manager, scheduler). Simple and common for small/medium clusters.
* Dedicated topology: etcd runs on separate, dedicated machines for higher isolation, security, and performance in larger deployments.

Choose topology based on scale, security, and operational complexity.

![A slide titled "Number of Nodes" showing a table of Instances, Quorum, and Fault Tolerance on the left, and a Kubernetes control-plane diagram on the right with etcd replicas and master nodes containing API Server, Controller‑Manager, and Scheduler.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Design-and-Install-a-Kubernetes-Cluster/etcd-in-HA/kubernetes-control-plane-etcd-quorum.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=33174c92730cb75721b6463eec8fce42)

## Installing etcd (binaries and certificates)

Install etcd by downloading the release tarball, extracting the binaries, and installing them on each member node:

```bash theme={null}
# Download etcd v3.3.9, extract, and install
wget -q --https-only "https://github.com/coreos/etcd/releases/download/v3.3.9/etcd-v3.3.9-linux-amd64.tar.gz"
tar -xvf etcd-v3.3.9-linux-amd64.tar.gz
cd etcd-v3.3.9-linux-amd64
sudo mv etcd etcdctl /usr/local/bin/
```

Create directories and place TLS certificates (generate these beforehand — CA, server cert/key, peer cert/key):

```bash theme={null}
sudo mkdir -p /etc/etcd /var/lib/etcd
# Copy your generated certificates into /etc/etcd, e.g.:
# sudo cp ca.pem kubernetes.pem kubernetes-key.pem /etc/etcd/
```

Important: etcd should be configured to use mutual TLS (mTLS) for client and peer communication to secure cluster traffic.

## systemd service example

Below is a typical systemd unit ExecStart snippet for an etcd member. Replace the environment placeholders (`ETCD_NAME`, `INTERNAL_IP`, `PEER1_IP`, `PEER2_IP`) with real values on each node.

```ini theme={null}
[Unit]
Description=etcd
Documentation=https://github.com/coreos/etcd

[Service]
Type=notify
EnvironmentFile=-/etc/default/etcd

ExecStart=/usr/local/bin/etcd \
  --name ${ETCD_NAME} \
  --cert-file=/etc/etcd/kubernetes.pem \
  --key-file=/etc/etcd/kubernetes-key.pem \
  --peer-cert-file=/etc/etcd/kubernetes.pem \
  --peer-key-file=/etc/etcd/kubernetes-key.pem \
  --trusted-ca-file=/etc/etcd/ca.pem \
  --peer-trusted-ca-file=/etc/etcd/ca.pem \
  --peer-client-cert-auth \
  --client-cert-auth \
  --initial-advertise-peer-urls https://${INTERNAL_IP}:2380 \
  --listen-peer-urls https://${INTERNAL_IP}:2380 \
  --listen-client-urls https://${INTERNAL_IP}:2379,https://127.0.0.1:2379 \
  --advertise-client-urls https://${INTERNAL_IP}:2379 \
  --initial-cluster-token etcd-cluster-0 \
  --initial-cluster peer-1=https://${PEER1_IP}:2380,peer-2=https://${PEER2_IP}:2380 \
  --initial-cluster-state new \
  --data-dir=/var/lib/etcd

Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
```

The `--initial-cluster` parameter tells each member which peers belong to the initial cluster so they can discover each other during bootstrap.

## Using etcdctl

Use the etcdctl CLI for key operations. Ensure the etcdctl version matches the server version, and configure endpoints and TLS environment variables appropriately.

Examples:

```bash theme={null}
# Put a key
etcdctl --endpoints=https://127.0.0.1:2379 \
  --cert=/etc/etcd/kubernetes.pem --key=/etc/etcd/kubernetes-key.pem \
  --cacert=/etc/etcd/ca.pem put name john

# Get a key
etcdctl --endpoints=https://127.0.0.1:2379 \
  --cert=/etc/etcd/kubernetes.pem --key=/etc/etcd/kubernetes-key.pem \
  --cacert=/etc/etcd/ca.pem get name

# List all keys (keys only)
etcdctl --endpoints=https://127.0.0.1:2379 \
  --cert=/etc/etcd/kubernetes.pem --key=/etc/etcd/kubernetes-key.pem \
  --cacert=/etc/etcd/ca.pem get "" --prefix --keys-only
```

Tip: For automation, set environment variables such as `ETCDCTL_API`, `ETCDCTL_ENDPOINTS`, and TLS variables to avoid repeating flags.

## Design summary

* Minimum recommended members for HA: 3 (tolerates one failure).
* Prefer odd-sized clusters (3 or 5) to reduce the chance that partitions will leave every partition without a quorum.
* For small deployments, running etcd on control-plane nodes (stacked topology) is common; in larger or more secure deployments, run etcd on dedicated nodes.
* Choose cluster size based on required fault tolerance and operational cost. 3 nodes = basic HA, 5 nodes = higher tolerance; more than 5 is rarely needed.

In this lesson we recommend a three-member etcd cluster for HA. For the lab/demo we may use fewer nodes due to resource constraints, but for production always use at least three members and test failure/recovery scenarios.

## Links and references

* etcd project: [https://etcd.io/](https://etcd.io/)
* etcd on GitHub: [https://github.com/etcd-io/etcd](https://github.com/etcd-io/etcd)
* Raft consensus algorithm: [https://raft.github.io/](https://raft.github.io/)
* Kubernetes etcd considerations: [https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/](https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/)

That's it for this lesson.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/245617d7-2c45-44bc-84f8-5209c0e816d0/lesson/5b7c1213-a294-48b8-a7d8-adc80757c2e5)
