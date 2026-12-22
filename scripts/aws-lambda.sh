#!/usr/bin/env bash
# Creates/updates the two Lambda functions from the ECR images and prints their Function URLs.
set -euo pipefail
REGION="${REGION:-eu-north-1}"
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
ROLE="arn:aws:iam::$ACCOUNT:role/stellaris-lambda-role"
REG="$ACCOUNT.dkr.ecr.$REGION.amazonaws.com"

deploy() {
  NAME=$1; IMAGE=$2; MEM=$3; TIMEOUT=$4
  if aws lambda get-function --function-name "$NAME" --region "$REGION" >/dev/null 2>&1; then
    aws lambda update-function-code --function-name "$NAME" --image-uri "$IMAGE" --region "$REGION" >/dev/null
    aws lambda wait function-updated --function-name "$NAME" --region "$REGION"
    aws lambda update-function-configuration --function-name "$NAME" --memory-size "$MEM" --timeout "$TIMEOUT" --region "$REGION" >/dev/null
    echo "updated $NAME"
  else
    aws lambda create-function --function-name "$NAME" --package-type Image \
      --code ImageUri="$IMAGE" --role "$ROLE" --memory-size "$MEM" --timeout "$TIMEOUT" \
      --region "$REGION" >/dev/null
    aws lambda wait function-active --function-name "$NAME" --region "$REGION"
    echo "created $NAME"
  fi
}

deploy stellaris-xray "$REG/stellaris-xray:latest" 3008 120
aws lambda update-function-configuration --function-name stellaris-xray --region "$REGION" \
  --environment "Variables={MODEL_PATH=/var/task/ResNet50_merged_fixed.keras,GRADCAM_TARGET_LAYER=conv4_block6_out}" >/dev/null
aws lambda wait function-updated --function-name stellaris-xray --region "$REGION"

deploy stellaris-chat "$REG/stellaris-chat:latest" 1024 60

for F in stellaris-xray stellaris-chat; do
  if ! aws lambda get-function-url-config --function-name "$F" --region "$REGION" >/dev/null 2>&1; then
    aws lambda create-function-url-config --function-name "$F" --auth-type NONE --region "$REGION" >/dev/null
    aws lambda add-permission --function-name "$F" --statement-id FunctionURLAllowPublicAccess \
      --action lambda:InvokeFunctionUrl --principal '*' --function-url-auth-type NONE \
      --region "$REGION" >/dev/null 2>&1 || true
    echo "created url for $F"
  else
    echo "url exists for $F"
  fi
  echo "$F URL: $(aws lambda get-function-url-config --function-name "$F" --region "$REGION" --query FunctionUrl --output text)"
done
echo LAMBDA_OK
