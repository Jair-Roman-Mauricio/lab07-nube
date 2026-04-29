#!/bin/bash
# ──────────────────────────────────────────────────────────────────────────────
# test-path-routing.sh
# Verifica el enrutamiento basado en path del ALB (Ejercicio 4):
#   /       → tg-lab-web  (web servers)
#   /api/*  → tg-lab-api  (api server)
#
# Uso: ./test-path-routing.sh <DNS-DEL-ALB>
# ──────────────────────────────────────────────────────────────────────────────

set -euo pipefail

ALB_DNS="${1:-}"

if [[ -z "$ALB_DNS" ]]; then
  echo "Error: proporciona el DNS del ALB como primer argumento."
  echo "Uso: $0 <ALB-DNS>"
  exit 1
fi

check_route() {
  local path="$1"
  local expected="$2"
  local response
  response=$(curl -s --max-time 5 "http://${ALB_DNS}${path}" || echo "ERROR")
  if echo "$response" | grep -qi "$expected"; then
    printf "  %-20s → ✓ OK  (contiene '%s')\n" "$path" "$expected"
  else
    printf "  %-20s → ✗ FALLO (no contiene '%s')\n" "$path" "$expected"
    echo "    Respuesta obtenida:"
    echo "$response" | head -5
  fi
}

echo "=========================================="
echo "  Test Path-Based Routing — Ejercicio 4"
echo "  ALB: $ALB_DNS"
echo "=========================================="
echo ""
echo "Ruta raíz (debe ir a web-server-*):"
check_route "/" "Servidor Web"

echo ""
echo "Ruta /api/ (debe ir al API SERVER):"
check_route "/api/" "API SERVER"

echo ""
echo "Ruta /api/test (debe ir al API SERVER):"
check_route "/api/test" "API SERVER"

echo ""
echo "=== Prueba de path routing completada ==="
