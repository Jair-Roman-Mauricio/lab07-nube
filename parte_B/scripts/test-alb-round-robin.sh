#!/bin/bash
# ──────────────────────────────────────────────────────────────────────────────
# test-alb-round-robin.sh
# Prueba el balanceo Round Robin del ALB haciendo N peticiones y mostrando
# qué instancia EC2 respondió cada vez.
#
# Uso: ./test-alb-round-robin.sh <DNS-DEL-ALB> [numero-de-peticiones]
# Ejemplo: ./test-alb-round-robin.sh alb-lab-web-123456.us-east-1.elb.amazonaws.com 12
# ──────────────────────────────────────────────────────────────────────────────

set -euo pipefail

ALB_DNS="${1:-}"
N="${2:-9}"

if [[ -z "$ALB_DNS" ]]; then
  echo "Error: proporciona el DNS del ALB como primer argumento."
  echo "Uso: $0 <ALB-DNS> [num-peticiones]"
  exit 1
fi

echo "=========================================="
echo "  Test Round Robin — $N peticiones"
echo "  ALB: $ALB_DNS"
echo "=========================================="

declare -A counts

for i in $(seq 1 "$N"); do
  response=$(curl -s --max-time 5 "http://${ALB_DNS}/" || echo "ERROR")
  # La página HTML contiene "web-server-1" o "web-server-2" en el tag <p>
  if echo "$response" | grep -q "web-server-1"; then
    server="web-server-1"
  elif echo "$response" | grep -q "web-server-2"; then
    server="web-server-2"
  elif echo "$response" | grep -q "ERROR"; then
    server="ERROR"
  else
    server="desconocido"
  fi
  counts["$server"]=$((${counts["$server"]:-0} + 1))
  printf "  Petición %2d → %s\n" "$i" "$server"
  sleep 0.2
done

echo ""
echo "=== Resumen de distribución ==="
for srv in "${!counts[@]}"; do
  printf "  %-15s : %d peticiones\n" "$srv" "${counts[$srv]}"
done
echo "================================"
