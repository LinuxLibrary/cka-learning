#!/usr/bin/env bash
set -euo pipefail

K8S_MINOR="${K8S_MINOR:-v1.38}"
K8S_VERSION="${K8S_VERSION:-1.38.0-1.1}"
POD_CIDR="${POD_CIDR:-192.168.0.0/16}"
APISERVER_ADVERTISE_ADDRESS="${APISERVER_ADVERTISE_ADDRESS:-}"
CALICO_VERSION="${CALICO_VERSION:-v3.33.1}"
INGRESS_VERSION="${INGRESS_VERSION:-controller-v1.15.1}"
INGRESS_MODE="${INGRESS_MODE:-baremetal}"
KUBECONFIG="${KUBECONFIG:-/etc/kubernetes/admin.conf}"
export KUBECONFIG

log() {
  echo "[bootstrap] $*"
}

fail() {
  echo "[bootstrap] ERROR: $*" >&2
  exit 1
}

require_root() {
  [[ $EUID -eq 0 ]] || fail "Run this script as root (sudo $0 $*)"
}

usage() {
  cat <<EOF
Usage: sudo $0 <command>

Commands:
  prereqs   Disable swap, load kernel modules, enable IPv4 forwarding, install containerd and kubeadm/kubelet/kubectl
  init      Initialize the control-plane with kubeadm (skips if already initialized)
  cni       Install Calico CNI (operator + IPPool matching POD_CIDR)
  ingress   Install ingress-nginx (INGRESS_MODE=baremetal|cloud)
  verify    Display node, CNI, IP forwarding and Ingress status
  reset     Tear down local kubeadm/CNI state so 'all' can run from scratch
  all       Run prereqs, init, cni, ingress and verify

Environment overrides:
  K8S_MINOR=$K8S_MINOR  K8S_VERSION=$K8S_VERSION  POD_CIDR=$POD_CIDR
  APISERVER_ADVERTISE_ADDRESS=${APISERVER_ADVERTISE_ADDRESS:-<auto>}
  CALICO_VERSION=$CALICO_VERSION  INGRESS_VERSION=$INGRESS_VERSION
  INGRESS_MODE=$INGRESS_MODE
EOF
}

configure_kernel() {
  log "Disabling swap"
  swapoff -a
  if grep -Eq '^[^#]*[[:space:]]swap[[:space:]]' /etc/fstab; then
    sed -i.bak -E '/^[^#]*[[:space:]]swap[[:space:]]/s/^/#/' /etc/fstab
  fi

  log "Loading overlay and br_netfilter modules now and at boot"
  cat <<EOF > /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF
  modprobe overlay
  modprobe br_netfilter

  log "Applying Kubernetes networking sysctl values"
  cat <<EOF > /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOF
  sysctl --system >/dev/null

  if [[ "$(cat /proc/sys/net/ipv4/ip_forward)" != "1" ]]; then
    log "IPv4 forwarding still disabled; applying fixes"
    sysctl -w net.ipv4.ip_forward=1 >/dev/null
    if [[ -f /etc/sysctl.conf ]] && grep -Eq '^[[:space:]]*net\.ipv4\.ip_forward[[:space:]]*=[[:space:]]*0' /etc/sysctl.conf; then
      sed -i.bak -E 's/^([[:space:]]*net\.ipv4\.ip_forward[[:space:]]*=[[:space:]]*0)/# \1/' /etc/sysctl.conf
    fi
    cat <<EOF > /etc/sysctl.d/99-kubernetes-cri.conf
net.ipv4.ip_forward = 1
EOF
    sysctl -p /etc/sysctl.d/99-kubernetes-cri.conf >/dev/null
    grep -R 'net\.ipv4\.ip_forward' /etc/sysctl.conf /etc/sysctl.d /usr/lib/sysctl.d 2>/dev/null || true
  fi

  [[ "$(cat /proc/sys/net/ipv4/ip_forward)" == "1" ]] || fail "net.ipv4.ip_forward is not 1"
  log "IPv4 forwarding enabled: $(cat /proc/sys/net/ipv4/ip_forward)"
}

configure_containerd() {
  log "Installing and configuring containerd with the systemd cgroup driver"
  apt-get update
  apt-get install -y containerd
  mkdir -p /etc/containerd

  if [[ ! -f /etc/containerd/config.toml ]] || grep -qE 'disabled_plugins.*"cri"' /etc/containerd/config.toml; then
    containerd config default | sed 's/SystemdCgroup = false/SystemdCgroup = true/' > /etc/containerd/config.toml
    systemctl restart containerd
  elif grep -q 'SystemdCgroup = false' /etc/containerd/config.toml; then
    sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
    systemctl restart containerd
  fi

  systemctl enable --now containerd
}

install_packages() {
  log "Configuring pkgs.k8s.io repository for $K8S_MINOR"
  apt-get install -y apt-transport-https ca-certificates curl gpg
  mkdir -p -m 755 /etc/apt/keyrings
  rm -f /etc/apt/keyrings/kubernetes-archive-keyring.gpg
  curl -fsSL "https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/deb/Release.key" \
    | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
  echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/deb/ /" \
    > /etc/apt/sources.list.d/kubernetes.list
  apt-get update

  log "Installing kubelet, kubeadm, kubectl ($K8S_VERSION)"
  apt-get install -y "kubelet=${K8S_VERSION}" "kubeadm=${K8S_VERSION}" "kubectl=${K8S_VERSION}"
  apt-mark hold kubelet kubeadm kubectl
  systemctl enable --now kubelet
}

prereqs() {
  configure_kernel
  configure_containerd
  install_packages
  log "Prerequisites ready"
}

init_control_plane() {
  if [[ -f /etc/kubernetes/admin.conf ]]; then
    log "Control-plane already initialized (/etc/kubernetes/admin.conf exists); skipping kubeadm init"
    return 0
  fi

  local advertise_ip="$APISERVER_ADVERTISE_ADDRESS"
  if [[ -z "$advertise_ip" ]]; then
    advertise_ip="$(hostname -I | awk '{print $1}')"
  fi
  [[ -n "$advertise_ip" ]] || fail "Could not determine advertise IP; set APISERVER_ADVERTISE_ADDRESS"

  log "Running kubeadm init on $advertise_ip with pod CIDR $POD_CIDR"
  kubeadm init --apiserver-advertise-address="$advertise_ip" --pod-network-cidr="$POD_CIDR"

  local target_user="${SUDO_USER:-root}"
  local target_home
  target_home="$(eval echo "~${target_user}")"
  mkdir -p "${target_home}/.kube"
  cp -f /etc/kubernetes/admin.conf "${target_home}/.kube/config"
  chown "$(id -u "$target_user"):$(id -g "$target_user")" "${target_home}/.kube/config"
  log "Join workers with: $(kubeadm token create --print-join-command)"
}

install_cni() {
  [[ -f "$KUBECONFIG" ]] || fail "No kubeconfig at $KUBECONFIG; run 'init' first"
  local base_url="https://raw.githubusercontent.com/projectcalico/calico/${CALICO_VERSION}/manifests"
  log "Installing Calico CRDs ($CALICO_VERSION)"
  kubectl apply --server-side --force-conflicts -f "$base_url/operator-crds.yaml"
  kubectl wait --for=condition=Established \
    crd/installations.operator.tigera.io \
    crd/ippools.crd.projectcalico.org \
    crd/felixconfigurations.crd.projectcalico.org \
    --timeout=120s

  if [[ -n "$(kubectl get installations.operator.tigera.io -o name 2>/dev/null)" ]]; then
    fail "An operator Installation CR exists and conflicts with calico.yaml; delete it first: kubectl delete installations.operator.tigera.io --all"
  fi

  log "Installing Tigera operator (stays idle without an Installation CR)"
  kubectl apply -f "$base_url/tigera-operator.yaml"
  kubectl -n tigera-operator rollout status deploy/tigera-operator --timeout=300s

  log "Installing minimal Calico $CALICO_VERSION via calico.yaml (calico-node + calico-kube-controllers in kube-system)"
  local manifest_file="${TMPDIR:-/tmp}/calico-${CALICO_VERSION}.yaml"
  curl -fsSL "$base_url/calico.yaml" -o "$manifest_file"

  sed -i.bak \
    -e "s|^[[:space:]]*# - name: CALICO_IPV4POOL_CIDR|            - name: CALICO_IPV4POOL_CIDR|" \
    -e "s|^[[:space:]]*#.*value: \"192.168.0.0/16\"|              value: \"${POD_CIDR}\"|" \
    "$manifest_file"

  kubectl apply --server-side --force-conflicts -f "$manifest_file"
  kubectl -n kube-system rollout status ds/calico-node --timeout=300s
  kubectl -n kube-system rollout status deploy/calico-kube-controllers --timeout=300s
  kubectl get ippools.crd.projectcalico.org
}

allow_control_plane_scheduling() {
  local cp_node
  cp_node="$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)"
  [[ -n "$cp_node" ]] || cp_node="$(hostname)"
  log "Removing NoSchedule taint on $cp_node so lab workloads (including ingress-nginx) can schedule"
  kubectl taint nodes "$cp_node" node-role.kubernetes.io/control-plane:NoSchedule- 2>/dev/null || true
  kubectl taint nodes "$cp_node" node-role.kubernetes.io/master:NoSchedule- 2>/dev/null || true
}

install_ingress() {
  [[ -f "$KUBECONFIG" ]] || fail "No kubeconfig at $KUBECONFIG; run 'init' first"
  case "$INGRESS_MODE" in
    baremetal|cloud) ;;
    *) fail "INGRESS_MODE must be baremetal or cloud" ;;
  esac
  allow_control_plane_scheduling
  log "Installing ingress-nginx ($INGRESS_VERSION, $INGRESS_MODE)"
  kubectl apply -f "https://raw.githubusercontent.com/kubernetes/ingress-nginx/${INGRESS_VERSION}/deploy/static/provider/${INGRESS_MODE}/deploy.yaml"
  kubectl -n ingress-nginx rollout status deploy/ingress-nginx-controller --timeout=300s
  kubectl -n ingress-nginx get svc ingress-nginx-controller
}

verify() {
  echo "net.ipv4.ip_forward = $(cat /proc/sys/net/ipv4/ip_forward)"
  kubectl get nodes -o wide
  kubectl get pods -A
  kubectl get ippools.crd.projectcalico.org 2>/dev/null || true
  kubectl -n ingress-nginx get svc ingress-nginx-controller 2>/dev/null || true
}

reset() {
  log "Resetting local kubeadm and CNI state"
  kubeadm reset -f || true
  rm -rf /etc/cni/net.d /var/lib/cni/networks
  if command -v iptables >/dev/null 2>&1; then
    iptables -F
    iptables -t nat -F
    iptables -t mangle -F
    iptables -X
  fi
  if command -v ipvsadm >/dev/null 2>&1; then
    ipvsadm --clear
  fi
  systemctl restart containerd
  log "Reset complete; run 'sudo $0 all' to bootstrap from scratch"
}

main() {
  require_root
  local command="${1:-}"
  case "$command" in
    prereqs) prereqs ;;
    init)    init_control_plane ;;
    cni)     install_cni ;;
    ingress) install_ingress ;;
    verify)  verify ;;
    reset)   reset ;;
    all)     prereqs; init_control_plane; install_cni; install_ingress; verify ;;
    *)       usage; [[ -z "$command" ]] && exit 0 || exit 1 ;;
  esac
}

main "$@"
