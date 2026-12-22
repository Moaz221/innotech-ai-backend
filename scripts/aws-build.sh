#!/usr/bin/env bash
# Starts the CodeBuild run and waits for it to finish.
set -euo pipefail
REGION="${REGION:-eu-north-1}"
ID=$(aws codebuild start-build --project-name stellaris-images --region "$REGION" --query 'build.id' --output text)
echo "BUILD_ID=$ID"
for i in $(seq 1 90); do
  S=$(aws codebuild batch-get-builds --ids "$ID" --region "$REGION" --query 'builds[0].buildStatus' --output text)
  echo "status=$S"
  case "$S" in
    SUCCEEDED) echo BUILD_SUCCEEDED; exit 0;;
    FAILED|FAULT|STOPPED|TIMED_OUT) echo BUILD_FAILED; aws codebuild batch-get-builds --ids "$ID" --region "$REGION" --query 'builds[0].phases[*].[phaseType,phaseStatus]' --output text; exit 1;;
  esac
  sleep 20
done
echo BUILD_TIMEOUT; exit 1
