#!/bin/bash
# ──────────────────────────────────────────────────────────────────────────────
# load-test.sh
# Prueba de carga comparativa usando Apache Benchmark (ab).
# Compara rendimiento directo a una instancia vs a través del ALB.
# (Ejercicio 3 — adaptado para AWS)
#
# Requisito: tener ab instalado.
#   macOS:  brew install httpd
#   Linux:  sudo apt install apache2-utils -y
#
# Uso: ./load-test.sh <IP-EC2-DIRECTA> <DNS-DEL-ALB>
# ──────────────────────────────────────────────────────────────────────────────

set -euo pipefail

EC2_IP="${1:-}"
ALB_DNS="${2:-}"
REQUESTS=1000
CONCURRENCY=50

if [[ -z "$EC2_IP" || -z "$ALB_DNS" ]]; then
  echo "Uso: $0 <IP-EC2-DIRECTA> <DNS-DEL-ALB>"
  echo "Ejemplo: $0 54.123.45.67 alb-lab-web-123.us-east-1.elb.amazonaws.com"
  exit 1
fi

if ! command -v ab &>/dev/null; then
  echo "Error: Apache Benchmark (ab) no está instalado."
  echo "  macOS:  brew install httpd"
  echo "  Linux:  sudo apt install apache2-utils -y"
  exit 1
fi

RESULTS_DIR="$(pwd)/resultados-carga-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$RESULTS_DIR"

echo "=========================================="
echo "  Prueba de Carga Comparativa"
echo "  Requests: $REQUESTS | Concurrencia: $CONCURRENCY"
echo "  Resultados en: $RESULTS_DIR"
echo "=========================================="

echo ""
echo "── TEST 1: Conexión DIRECTA a EC2 ($EC2_IP) ──"
ab -n "$REQUESTS" -c "$CONCURRENCY" -q "http://${EC2_IP}/" \
   > "$RESULTS_DIR/directo.txt" 2>&1
echo "  Completado. Resultados guardados."

echo ""
echo "── TEST 2: A través del ALB ($ALB_DNS) ──"
ab -n "$REQUESTS" -c "$CONCURRENCY" -q "http://${ALB_DNS}/" \
   > "$RESULTS_DIR/alb.txt" 2>&1
echo "  Completado. Resultados guardados."

echo ""
echo "=== RESUMEN COMPARATIVO ==="
printf "%-35s %-20s %-20s\n" "Métrica" "DIRECTO" "ALB"
printf "%-35s %-20s %-20s\n" "--------" "-------" "---"

extract() {
  local file="$1"
  local pattern="$2"
  grep "$pattern" "$file" | awk '{print $NF}' | head -1
}

RPS_D=$(grep "Requests per second" "$RESULTS_DIR/directo.txt" | awk '{print $4}' | head -1)
RPS_A=$(grep "Requests per second" "$RESULTS_DIR/alb.txt" | awk '{print $4}' | head -1)

TIME_D=$(grep "Time per request" "$RESULTS_DIR/directo.txt" | head -1 | awk '{print $4}')
TIME_A=$(grep "Time per request" "$RESULTS_DIR/alb.txt" | head -1 | awk '{print $4}')

FAIL_D=$(grep "Failed requests" "$RESULTS_DIR/directo.txt" | awk '{print $3}')
FAIL_A=$(grep "Failed requests" "$RESULTS_DIR/alb.txt" | awk '{print $3}')

printf "%-35s %-20s %-20s\n" "Req/seg (RPS)" "$RPS_D" "$RPS_A"
printf "%-35s %-20s %-20s\n" "Tiempo por request (ms)" "$TIME_D" "$TIME_A"
printf "%-35s %-20s %-20s\n" "Requests fallidas" "$FAIL_D" "$FAIL_A"

echo ""
echo "  Archivos completos disponibles en: $RESULTS_DIR/"
