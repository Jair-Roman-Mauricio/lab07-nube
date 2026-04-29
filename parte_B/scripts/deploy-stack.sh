#!/bin/bash
# ──────────────────────────────────────────────────────────────────────────────
# deploy-stack.sh
# Helper para desplegar los stacks de CloudFormation en orden.
# Uso: ./deploy-stack.sh <stack-num> <nombre-del-stack> [params-extra]
#
# Ejemplos:
#   ./deploy-stack.sh 1 lab-lb-base KeyPairName=mi-clave MyIP=200.12.34.56/32
#   ./deploy-stack.sh 2 lab-lb-ej4  BaseStackName=lab-lb-base KeyPairName=mi-clave MyIP=200.12.34.56/32
#   ./deploy-stack.sh 3 lab-lb-ej5  BaseStackName=lab-lb-base KeyPairName=mi-clave
# ──────────────────────────────────────────────────────────────────────────────

set -euo pipefail

STACK_NUM="${1:-}"
STACK_NAME="${2:-}"
shift 2 || true
EXTRA_PARAMS="$*"

if [[ -z "$STACK_NUM" || -z "$STACK_NAME" ]]; then
  echo "Uso: $0 <1|2|3> <nombre-del-stack> [Param=Valor ...]"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CF_DIR="$SCRIPT_DIR/../cloudformation"

case "$STACK_NUM" in
  1) TEMPLATE="$CF_DIR/01-infraestructura-base.yaml" ;;
  2) TEMPLATE="$CF_DIR/02-ejercicio4-path-routing.yaml" ;;
  3) TEMPLATE="$CF_DIR/03-ejercicio5-autoscaling.yaml" ;;
  *) echo "Stack número inválido. Usa 1, 2 o 3."; exit 1 ;;
esac

PARAMS=""
for p in $EXTRA_PARAMS; do
  PARAMS="$PARAMS ParameterKey=$(echo $p | cut -d= -f1) ParameterValue=$(echo $p | cut -d= -f2)"
done

echo "Desplegando stack: $STACK_NAME"
echo "Template:          $TEMPLATE"
echo "Parámetros:        $EXTRA_PARAMS"
echo ""

aws cloudformation deploy \
  --template-file "$TEMPLATE" \
  --stack-name "$STACK_NAME" \
  --parameter-overrides $EXTRA_PARAMS \
  --capabilities CAPABILITY_NAMED_IAM \
  --no-fail-on-empty-changeset

echo ""
echo "Stack desplegado. Outputs:"
aws cloudformation describe-stacks \
  --stack-name "$STACK_NAME" \
  --query "Stacks[0].Outputs[*].[OutputKey,OutputValue]" \
  --output table
