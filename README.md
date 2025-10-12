### Infrastructure Code for RAG deployment on AWS with ECS


#### AWS s3 Backend Setup 
```commandline
aws s3api create-bucket --bucket  tf-rag-ecs --region us-east-1

aws dynamodb create-table \
  --table-name terraform-locks-yt-rag-ecs \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5 \
  --region us-east-1

```

#### AWS ECS Setup 
```commandline
local_image="yt-rag-main-rag-v1"
tag="1.0.2"
docker build . -t "${local_image}:${tag}"
region="us-east-1"

aws ecr create-repository --repository-name tf-rag-ecs --region ${region}

registry="tf-rag-ecs"
account=$(aws sts get-caller-identity --query Account --output text)
aws ecr get-login-password --region ${region} | docker login --username AWS --password-stdin ${account}.dkr.ecr.${region}.amazonaws.com
docker tag ${local_image}:${tag} ${account}.dkr.ecr.${region}.amazonaws.com/tf-rag-ecs:${tag}
docker push ${account}.dkr.ecr.${region}.amazonaws.com/tf-rag-ecs:${tag}
aws ecr list-images --repository-name ${registry} --region ${region}
```

#### Connecting with RDS (PG)
```commandline
aws ssm start-session \
  --region us-east-1 \
  --target <INSTANCE_ID> \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters "host=<RDS_ENDPOINT>,portNumber=5432,localPortNumber=5432"

```


### TODO 
- code change to work with postgres (Completed)
- Setup RDS for vector DB (Completed)
- Create S3, Create SQS, and Setup a Lambda function to seed into RAG Service
- Use "Service connect" to connect to ECS service from Lambda function instead of load balancer
- Cost Analysis
- Security Analysis
- Performance Analysis
- Reliability Analysis
- Complete Write-up Blog, publish to LinkedIn
- Find alternatives for Vector Storage such as AWS S3 Vector, Amazon Openserach, Amazon MemoryDB (Redis), Aurora with Knowledgebase, Amazon Kendra