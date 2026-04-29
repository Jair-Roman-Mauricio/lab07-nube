#!/bin/bash
# ──────────────────────────────────────────────────────────────────────────────
# test-failover.sh
# Simula la pérdida de una instancia verificando que el ALB deja de enviarle
# tráfico y redirige todo a la instancia sana.
#
# Uso: ./test-failover.sh <DNS-DEL-ALB>
# ──────────────────────────────────────────────────────────────────────────────

set -euo pipefail

ALB_DNS="${1:-}"

if [[ -z "$ALB_DNS" ]]; then
  echo "Error: proporciona el DNS del ALB como primer argumento."
  echo "Uso: $0 <ALB-DNS>"
  exit 1
fi

poll() {
  local label="$1"
  local n="${2:-10}"
  echo ""
  echo "── $label ──"
  for i in $(seq 1 "$n"); do
    response=$(curl -s --max-time 5 "http://${ALB_DNS}/" || echo "TIMEOUT")
    if echo "$response" | grep -q "web-server-1"; then srv="web-server-1"
    elif echo "$response" | grep -q "web-server-2"; then srv="web-server-2"
    else srv="ERROR/TIMEOUT"
    fi
    printf "  [%2d] %s\n" "$i" "$srv"
    sleep 0.5
  done
}

echo "=========================================="
echo "  Test Tolerancia a Fallos — ALB"
echo "  ALB: $ALB_DNS"
echo "=========================================="

# FASE 1: ambas instancias activas
poll "FASE 1: Ambas instancias activas" 10

echo ""
echo ">>> ACCIÓN MANUAL REQUERIDA <<<"
echo "    1. Ve a la Consola AWS → EC2."
echo "    2. Detén la instancia 'web-server-1'."
echo "    3. Espera ~60 segundos para que el health check la marque Unhealthy."
read -p "    Presiona ENTER cuando hayas detenido la instancia y esperado 60s..."

# FASE 2: una instancia caída
poll "FASE 2: web-server-1 detenida (todo debe ir a web-server-2)" 10

echo ""
echo ">>> ACCIÓN MANUAL REQUERIDA <<<"
echo "    1. Ve a la Consola AWS → EC2."
echo "    2. Inicia nuevamente la instancia 'web-server-1'."
echo "    3. Espera ~90 segundos para que vuelva a estado Healthy."
read -p "    Presiona ENTER cuando hayas iniciado la instancia y esperado 90s..."

# FASE 3: recuperación
poll "FASE 3: web-server-1 recuperada (debe volver al balanceo)" 10

echo ""
echo "=== Prueba de tolerancia a fallos completada ==="
