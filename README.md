### Infrastructure Code for RAG deployment on AWS with ECS

# Iteration 1:
![RAG Deployment on AWS](./RAG-Version1.png)

# Infracost Breakdown: tf-rag-ecs (Network)

## Project Metadata

| Field       | Value                                                      |
|-------------|------------------------------------------------------------|
| Command     | breakdown                                                  |
| Branch      | main                                                       |
| Commit SHA  | d043e6b62aad9d2a71a7fefbb92a228e55502d15                   |
| Author      | Nitesh                                          |
| Email       |                                  |
| Repository  | https://github.com/nitesh-ftr/tf-rag-ecs                   |
| Currency    | USD                                                        |

---

## Network Resources

| Resource                                   | Type           | Hourly Cost (USD) | Monthly Cost (USD) |
|---------------------------------------------|----------------|------------------:|-------------------:|
| module.vpc.aws_nat_gateway.this[0]          | NAT Gateway    | 0.045             | 32.85              |

- Data processed via NAT is usage-based (not in fixed total).

---

## No-cost/Free Resources

| Resource                                   | Type                      |
|---------------------------------------------|---------------------------|
| module.vpc.aws_db_subnet_group.database[0]  | DB Subnet Group           |
| module.vpc.aws_default_network_acl.this[0]  | Default Network ACL       |
| module.vpc.aws_default_route_table.default[0]| Default Route Table       |
| module.vpc.aws_default_security_group.this[0]| Default Security Group    |
| module.vpc.aws_eip.nat[0]                   | Elastic IP (EIP)          |
| module.vpc.aws_internet_gateway.this[0]     | Internet Gateway          |
| module.vpc.aws_route.*                      | Route                     |
| module.vpc.aws_route_table.*                | Route Table               |
| module.vpc.aws_route_table_association.*    | Route Table Association   |
| module.vpc.aws_subnet.*                     | Subnet                    |
| module.vpc.aws_vpc.*                        | VPC                       |

---

## Cost Totals

| Category         | Monthly Total (USD) |
|------------------|--------------------:|
| NAT Gateway      | 32.85               |
| No-cost Resources| Free                |
| **Overall Total**| **~32.85**          |

---

**Notes:**
- Pricing is based on on-demand rates in USD.
- Additional usage-based charges apply for NAT gateway data processed.
- All resources tagged: `ManagedBy=terraform`, `Owner=nitesh-ftr`
- See repo for details: https://github.com/nitesh-ftr/tf-rag-ecs


# Infracost Breakdown: tf-rag-ecs (ECS & RDS)

## Project Metadata

| Field       | Value                                                      |
|-------------|------------------------------------------------------------|
| Command     | breakdown                                                  |
| Branch      | main                                                       |
| Commit SHA  | d043e6b62aad9d2a71a7fefbb92a228e55502d15                   |
| Author      | Nitesh Bhardwaj                                            |
| Email       |                                  |
| Repository  | https://github.com/nitesh-ftr/tf-rag-ecs                   |
| Currency    | USD                                                        |

---

## ECS Resources

| Resource                                         | Type            | Hourly Cost (USD) | Monthly Cost (USD) |
|--------------------------------------------------|-----------------|------------------:|-------------------:|
| module.ecs.aws_ecs_service.rag_service           | ECS Service     | 0.04937           | 36.04              |
| module.ecs.aws_lb.rag_service                    | Load Balancer   | 0.02250           | 16.43              |
| module.ecs.aws_iam_role.ecs_task_execution_role  | IAM Role        | -                 | Free               |
| module.ecs.aws_ecs_cluster.main                  | ECS Cluster     | -                 | Free               |
| module.ecs.aws_ecs_task_definition.rag_service   | ECS Task        | -                 | Free               |

---

## RDS & Bastion Resources

| Resource                                         | Type                 | Hourly Cost (USD) | Monthly Cost (USD) |
|--------------------------------------------------|----------------------|------------------:|-------------------:|
| module.rds.aws_db_instance.main                  | RDS Instance         | 0.02115           | 15.44              |
| module.rds.aws_instance.bastion_instance         | EC2 Bastion Host     | 0.01270           | 9.27               |
| └─ root_block_device                             | EBS Volume (8GB gp2) | 0.00110           | 0.80               |
| module.rds.aws_vpc_endpoint.ec2_messages_vpc_endpoint | VPC Endpoint    | -                 | Usage-based        |

---

## No-cost Resources

| Resource                                  | Type           |
|--------------------------------------------|----------------|
| aws_security_group.alb                     | Security Group |
| aws_security_group.bastion_instance_sg     | Security Group |
| aws_security_group.endpoint_services_sg    | Security Group |
| aws_security_group.rag_service             | Security Group |
| aws_security_group.rds                     | Security Group |

---

## Cost Totals

| Category         | Monthly Total (USD) |
|------------------|--------------------:|
| ECS Services     | 52.47               |
| RDS & Bastion    | 25.51               |
| **Overall Total**| **~77.98**          |

---

**Notes:**
- Pricing based on on-demand rates in USD.
- Additional usage-based charges may apply for requests, traffic, and storage.
- All resources tagged: `ManagedBy=terraform`, `Owner=nitesh-ftr`
- See repo for details: https://github.com/nitesh-ftr/tf-rag-ecs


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