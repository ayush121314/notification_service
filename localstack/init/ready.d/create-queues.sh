#!/bin/bash
# Ye file bash se chalegi.
# LocalStack ready hote hi ise apne aap chalayega, aur ye 2 queues banayegi.

# Koi command fail ho to script turant ruk jaye
set -euo pipefail

# Queues kis region me banani hain (compose se aayega, na mile to Mumbai)
REGION="${AWS_DEFAULT_REGION:-ap-south-1}"

# 1. DLQ banao (kharab messages ke liye). Pehle isliye, kyunki main queue ko iska address chahiye.
DLQ_URL=$(awslocal sqs create-queue \
  --queue-name notif-push-dlq \
  --region "$REGION" \
  --query QueueUrl --output text)

# 2. DLQ ka ARN (AWS wala unique address) nikalo
DLQ_ARN=$(awslocal sqs get-queue-attributes \
  --queue-url "$DLQ_URL" \
  --attribute-names QueueArn \
  --region "$REGION" \
  --query Attributes.QueueArn --output text)

# 3. Main queue ka rule ek file me likho: "3 baar fail ho to DLQ me bhejo"
cat > /tmp/notif-push-attrs.json <<EOF
{
  "RedrivePolicy": "{\"deadLetterTargetArn\":\"${DLQ_ARN}\",\"maxReceiveCount\":\"3\"}"
}
EOF

# 4. Main queue banao, upar wale rule ke saath
awslocal sqs create-queue \
  --queue-name notif-push \
  --region "$REGION" \
  --attributes file:///tmp/notif-push-attrs.json

echo "✅ SQS queues ready: notif-push, notif-push-dlq (region: $REGION)"