#!/usr/bin/env bash
# Upload the site to S3. CloudFront serves it at https://mtgpodlaw.com.
# See INFRA.md for the resources involved.
set -euo pipefail

export AWS_PROFILE="${AWS_PROFILE:-admin-personal}"
BUCKET="mtgpodlaw-site-282882183266"

# HTML is never cached, so changes show up without a CloudFront invalidation.
aws s3 cp index.html "s3://${BUCKET}/index.html" \
  --content-type "text/html; charset=utf-8" \
  --cache-control "max-age=0,no-cache,no-store,must-revalidate"
