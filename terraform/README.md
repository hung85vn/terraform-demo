Terraform for AWS deployment

What this sets up
- VPC with 2 public and 2 private subnets, IGW and optional single NAT.
- RDS MySQL in private subnets, master creds in Secrets Manager, and RDS Proxy for app connectivity.
- Backend: EC2 AutoScaling (Launch Template) in private subnets behind an ALB in public subnets.
- Frontend: S3 bucket (private) served via CloudFront using OAC.
- API: CloudFront in front of the ALB for api.<domain>.
- ACM certificate (in us-east-1) for both <domain> and api.<domain> with DNS validation via Route53.
- Route53 alias records for root and api subdomain.

Prereqs
- A Route53 hosted zone for your domain.
- A valid AMI ID that can run your backend (or adapt user_data to build from source).
- AWS credentials configured (env or profile) and Terraform >= 1.5.

Variables to set (example)
cat > terraform.tfvars <<EOF
project              = "demo-terraform"
region               = "ap-southeast-1"
domain_name          = "mocvien.com"
frontend_bucket_name = "mocvien-com-frontend-bucket"
backend_ami_id       = "ami-0123456789abcdef0"
backend_port         = 3000
desired_capacity     = 2
min_size             = 1
max_size             = 4
multi_az_nat         = false
EOF

Usage
- cd into this folder: `cd terraform`
- Initialize: `terraform init`
- Plan: `terraform plan -out tfplan`
- Apply: `terraform apply tfplan`
 
Notes
- Route53 hosted zone is automatically resolved from `domain_name` (public zone).
- RDS Proxy enforces TLS (require_tls=true). App must use TLS to connect to MySQL.
- You can enable `multi_az_nat=true` to create a NAT GW per AZ (higher HA and cost).

Deploy frontend assets
- Terraform creates the S3 bucket and CloudFront. Upload assets separately:
  aws s3 sync ../path-to-your-frontend-build/ s3://$frontend_bucket_name --delete
  Then invalidate cache if needed:
  aws cloudfront create-invalidation --distribution-id <FRONTEND_DIST_ID> --paths "/*"

Backend notes
- The Launch Template user_data includes a Docker bootstrap placeholder. Replace the `docker run` with your image and env variables (e.g., DB connection via the RDS Proxy endpoint output).
- Alternatively, bake an AMI that already contains and runs your backend on the configured port.
- Security: ALB can only reach EC2 on `backend_port`. EC2 reaches RDS via the Proxy SG on 3306.

Database connection
- Use `rds_proxy_endpoint` output for app connection, port 3306.
- Credentials are stored in Secrets Manager at `${project}/db/master` as JSON.

Monitoring
- Creates CloudWatch Log Group `/aws/ec2/${project}` and a CPU alarm (>80% average across ASG instances) via metric math.

Cleanup
- `terraform destroy` will delete resources (RDS final snapshot is skipped by design here).
