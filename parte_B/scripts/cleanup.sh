#!/bin/bash
# ──────────────────────────────────────────────────────────────────────────────
# cleanup.sh
# Elimina todos los recursos AWS en el orden correcto para evitar cobros.
# Uso: ./cleanup.sh <nombre-stack-base> [nombre-stack-ej4] [nombre-stack-ej5]
# ──────────────────────────────────────────────────────────────────────────────

set -euo pipefail

BASE_STACK="${1:-lab-lb-base}"
EJ4_STACK="${2:-lab-lb-ej4}"
EJ5_STACK="${3:-lab-lb-ej5}"

delete_stack() {
  local name="$1"
  if aws cloudformation describe-stacks --stack-name "$name" &>/dev/null 2>&1; then
    echo "Eliminando stack: $name ..."
    aws cloudformation delete-stack --stack-name "$name"
    aws cloudformation wait stack-delete-complete --stack-name "$name"
    echo "  ✓ $name eliminado."
  else
    echo "  Stack '$name' no existe, omitiendo."
  fi
}

echo "=========================================="
echo "  LIMPIEZA DE RECURSOS AWS"
echo "  ¡Esta acción NO se puede deshacer!"
echo "=========================================="
read -p "¿Confirmas eliminar todos los stacks? (escribe 'si' para continuar): " confirm
if [[ "$confirm" != "si" ]]; then
  echo "Cancelado."
  exit 0
fi

# Orden correcto: primero los stacks que dependen del base
delete_stack "$EJ5_STACK"
delete_stack "$EJ4_STACK"
delete_stack "$BASE_STACK"

echo ""
echo "=== Limpieza completada. Revisa la consola AWS para confirmar. ==="
