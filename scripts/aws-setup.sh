#!/usr/bin/env bash
# Creates the AWS pieces for the STELLARIS backend: IAM roles, ECR repos, CodeBuild project.
set -euo pipefail
REGION="${REGION:-eu-north-1}"
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
echo "ACCOUNT=$ACCOUNT REGION=$REGION"

# 1) Lambda execution role
if ! aws iam get-role --role-name stellaris-lambda-role >/dev/null 2>&1; then
  aws iam create-role --role-name stellaris-lambda-role --assume-role-policy-document '{
    "Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}' >/dev/null
  aws iam attach-role-policy --role-name stellaris-lambda-role \
    --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole
  aws iam attach-role-policy --role-name stellaris-lambda-role \
    --policy-arn arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly
  echo "created role stellaris-lambda-role"
else
  echo "role stellaris-lambda-role exists"
fi

# 2) CodeBuild service role
if ! aws iam get-role --role-name stellaris-codebuild-role >/dev/null 2>&1; then
  aws iam create-role --role-name stellaris-codebuild-role --assume-role-policy-document '{
    "Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"codebuild.amazonaws.com"},"Action":"sts:AssumeRole"}]}' >/dev/null
  aws iam put-role-policy --role-name stellaris-codebuild-role --policy-name stellaris-codebuild-policy --policy-document "{
    \"Version\":\"2012-10-17\",\"Statement\":[
      {\"Effect\":\"Allow\",\"Action\":[\"logs:CreateLogGroup\",\"logs:CreateLogStream\",\"logs:PutLogEvents\"],\"Resource\":\"*\"},
      {\"Effect\":\"Allow\",\"Action\":[\"ecr:GetAuthorizationToken\"],\"Resource\":\"*\"},
      {\"Effect\":\"Allow\",\"Action\":[\"ecr:BatchCheckLayerAvailability\",\"ecr:CompleteLayerUpload\",\"ecr:InitiateLayerUpload\",\"ecr:PutImage\",\"ecr:UploadLayerPart\",\"ecr:BatchGetImage\",\"ecr:GetDownloadUrlForLayer\"],\"Resource\":\"arn:aws:ecr:$REGION:$ACCOUNT:repository/stellaris-*\"},
      {\"Effect\":\"Allow\",\"Action\":[\"s3:GetObject\",\"s3:GetObjectVersion\",\"s3:PutObject\"],\"Resource\":\"arn:aws:s3:::codepipeline-$REGION-*\"}
    ]}" >/dev/null
  echo "created role stellaris-codebuild-role"
else
  echo "role stellaris-codebuild-role exists"
fi

# 3) ECR repositories
for R in stellaris-xray stellaris-chat; do
  if aws ecr describe-repositories --repository-names "$R" --region "$REGION" >/dev/null 2>&1; then
    echo "ecr $R exists"
  else
    aws ecr create-repository --repository-name "$R" --region "$REGION" \
      --image-scanning-configuration scanOnPush=false \
      --encryption-configuration encryptionType=AES256 >/dev/null
    echo "created ecr $R"
  fi
done

# 4) CodeBuild project (builds both images and pushes to ECR)
python3 - <<PY > /tmp/project.json
import json
spec = open('/tmp/aws-buildspec.yml').read()
print(json.dumps({
  "name": "stellaris-images",
  "description": "Builds stellaris-xray and stellaris-chat images into ECR",
  "source": {"type": "NO_SOURCE", "buildspec": spec},
  "artifacts": {"type": "NO_ARTIFACTS"},
  "environment": {
    "type": "LINUX_CONTAINER",
    "image": "aws/codebuild/amazonlinux2-x86_64-standard:5.0",
    "computeType": "BUILD_GENERAL1_MEDIUM",
    "privilegedMode": True,
    "imagePullCredentialsType": "CODEBUILD"
  },
  "serviceRole": "arn:aws:iam::${ACCOUNT}:role/stellaris-codebuild-role",
  "timeoutInMinutes": 60
}))
PY
if aws codebuild batch-get-projects --names stellaris-images --region "$REGION" --query 'projects[0].name' --output text 2>/dev/null | grep -q stellaris-images; then
  aws codebuild update-project --cli-input-json file:///tmp/project.json --region "$REGION" >/dev/null
  echo "updated codebuild project stellaris-images"
else
  aws codebuild create-project --cli-input-json file:///tmp/project.json --region "$REGION" >/dev/null
  echo "created codebuild project stellaris-images"
fi
echo SETUP_OK
