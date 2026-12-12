# Capital Markets Trading Platform — DevSecOps Edition

Learning/portfolio project: Spring Boot REST API, PostgreSQL, Jenkins CI, SonarQube, JFrog (optional), Docker, Trivy, Amazon ECR, Kubernetes/Helm, Argo CD, Ansible automation, Prometheus and Grafana.

This is a learning application, not a broker, exchange, investment product or production-ready order-management system. Do not use real customer, payment or trading data.

## Repository structure

- `trading-service/` — Spring Boot Java application and tests.
- `jenkins/Jenkinsfile` — CI pipeline: checkout, Maven tests, SonarQube analysis and Quality Gate, optional JFrog upload, Docker build, Trivy filesystem/image scans, ECR push, optional GitOps values update.
- `terraform-infrastructure/` — VPC, public/private subnets, route tables, optional ECR and opt-in EKS cluster/node group.
- `helm/trading-service/` — Kubernetes Deployment, Service, probes, PDB, optional ServiceMonitor and optional AWS ALB Ingress.
- `argocd/application.yaml` — Argo CD Application template.
- `gitops-example/` — example layout for a separate GitOps repository.
- `ansible/` — Jenkins agent validation and optional Helm deployment playbooks.
- `monitoring/` — kube-prometheus-stack values and install scripts.
- `sonar-project.properties` — SonarQube project settings.

## 1. Local build

Requirements: Java 17+, Maven 3.9+.

From the repository root:

```powershell
cd trading-service
mvn clean verify
```

The executable artifact is `target/trading-service-1.0.0.jar`.

The Dockerfile is a multi-stage build. Docker Desktop is not mandatory: use Docker Engine in WSL2 or a remote Linux Jenkins agent with Docker Engine.

## 2. Terraform: low-cost default

Terraform defaults to `create_eks=false` and `create_ecr=true`. EKS is deliberately opt-in because the EKS control plane and worker instances incur ongoing charges. ECR storage and data transfer may also incur charges.

```powershell
cd terraform-infrastructure
terraform init
terraform fmt -recursive
terraform validate
terraform plan
```

Review the plan before applying. Create `terraform.tfvars` from `terraform.tfvars.example` and change values as required. Never commit that file.

The VPC and subnet resources do not by themselves run an application. The default networking setup has no NAT Gateway to avoid its hourly and data-processing costs. If you enable EKS, this lab configuration places managed nodes in public subnets with public IP assignment; restrict the EKS API endpoint using `eks_public_access_cidrs` and use least-privilege IAM. This is a learning baseline, not a production network design.

To intentionally enable EKS, set `create_eks=true`, set the trusted admin IP CIDR, review all costs, then run `terraform plan` and `terraform apply`. Kubernetes version availability varies by region and AWS lifecycle; change `eks_kubernetes_version` to a version currently supported by EKS in your region.

After creation:

```powershell
aws eks update-kubeconfig --region ap-south-1 --name capital-markets-eks
kubectl get nodes
```

Destroy resources when finished:

```powershell
terraform destroy
```

Also check AWS Billing/Cost Explorer for resources created outside this Terraform state. ECR repositories/images, snapshots, logs, load balancers and other separately managed resources may remain if created outside this stack.

## 3. ECR

The Terraform stack creates an immutable `trading-service` ECR repository when `create_ecr=true`. If a repository with that name already exists in the account (for example, one created manually earlier), either set `create_ecr=false` and use the existing repository, or import it into this Terraform state before applying; do not try to create a duplicate. The Jenkins agent role/identity needs `ecr:GetAuthorizationToken`, repository upload permissions, and `sts:GetCallerIdentity`. Prefer an IAM role attached to the agent over long-lived access keys.

## 4. Jenkins setup

Create a Pipeline job using `jenkins/Jenkinsfile`. The Jenkins agent must have:
- Linux, Git, Java 17, Maven 3.9+, Docker Engine, AWS CLI v2, Trivy, curl, and (for GitOps auto-update) yq v4.
- Jenkins plugins: Pipeline, Git, JUnit, Credentials Binding, SonarQube Scanner, Pipeline Utility Steps if used, Workspace Cleanup.
- Label: `docker-aws-java17`.

Configure Jenkins > Configure System > SonarQube installations with server name `SonarQube`. Configure a SonarQube webhook to `https://JENKINS_URL/sonarqube-webhook/` so `waitForQualityGate` receives the result. Configure the Quality Gate in SonarQube.

Jenkins credentials:
- `jfrog-credentials` — username/password or access token for JFrog; only needed when `ENABLE_JFROG_UPLOAD=true`.
- `gitops-repo-credentials` — GitHub username/token with write access to the GitOps repository; only needed when `ENABLE_GITOPS_UPDATE=true`.

Set `ENABLE_JFROG_UPLOAD=true` only after setting `JFROG_URL` and `JFROG_REPOSITORY`. Set `ENABLE_GITOPS_UPDATE=true` only after configuring `GITOPS_REPOSITORY`, `GITOPS_VALUES_FILE`, Git credentials and yq v4. Keep both false until integrations are ready.

For AWS authentication, use an EC2 instance profile or an approved workload identity. Do not put AWS access keys in the Jenkinsfile or source repository.

## 5. SonarQube

Configure a SonarQube project with key `capital-markets-trading-service`, set the server installation name in Jenkins to `SonarQube`, create a Quality Gate and configure the webhook. The pipeline stops if the Quality Gate fails.

## 6. JFrog

Create a Maven/Generic local repository in Artifactory. Set `JFROG_URL` to the Artifactory base URL and `JFROG_REPOSITORY` to the repository key. Add Jenkins credential ID `jfrog-credentials`. The pipeline uploads the built JAR with a Git SHA suffix when enabled. Confirm repository permissions and retention policies in JFrog.

## 7. Kubernetes and database

The Helm chart expects a PostgreSQL database and a Kubernetes Secret named `trading-service-db` with keys `username` and `password`. Create that secret from a secure source (for example, External Secrets Operator backed by AWS Secrets Manager). Never put database credentials in Git, Helm values or command history.

Example manual secret creation for a disposable lab only:

```bash
kubectl create namespace capital-markets
kubectl create secret generic trading-service-db   --namespace capital-markets   --from-literal=username='APP_DB_USER'   --from-literal=password='REPLACE_WITH_SECRET'
```

Deploy:

```bash
helm upgrade --install trading-service ./helm/trading-service   --namespace capital-markets --create-namespace   --set image.repository=ACCOUNT_ID.dkr.ecr.ap-south-1.amazonaws.com/trading-service   --set image.tag=GIT_COMMIT_SHA   --set database.host=YOUR_DATABASE_ENDPOINT
```

The chart includes resource limits, non-root security context, probes and a PodDisruptionBudget. Enable ServiceMonitor only after the Prometheus Operator CRDs are installed.

## 8. Argo CD GitOps

Use a separate GitOps repository. Copy `gitops-example/apps/trading-service` into that repository and update `argocd/application.yaml` with the actual repository URL. Install Argo CD in the cluster, then:

```bash
kubectl apply -f argocd/application.yaml
argocd app get trading-service
```

For ongoing deployments, Jenkins publishes the image and updates the image tag in GitOps values. Argo CD reconciles Kubernetes. Avoid deploying the same release independently from Jenkins/Ansible and Argo CD.

## 9. Ingress and domain

Install AWS Load Balancer Controller using its official AWS instructions and required IAM permissions. Set `ingress.enabled=true`, `ingress.host`, and (for HTTPS) `ingress.certificateArn` in the Helm values. Point DNS at the provisioned ALB and use an ACM certificate for your domain. The chart's ALB annotations are a starter configuration and must be checked against the controller version and your network.

## 10. Prometheus and Grafana

Create a Kubernetes Secret named `grafana-admin` in namespace `monitoring` with keys `admin-user` and `admin-password` before installing the stack. Use a unique strong password; do not commit it.

Run `monitoring/install-monitoring.sh` on Linux or `monitoring/install-monitoring.ps1` on Windows after configuring kubectl and Helm. Set `serviceMonitor.enabled=true` in the application Helm values and ensure Prometheus selects the ServiceMonitor. Grafana is configured as ClusterIP; use port-forward or a secured ingress rather than exposing it publicly by default.

## 11. Ansible

Install Ansible on a Linux control/agent host and install the collection:

```bash
ansible-galaxy collection install -r ansible/requirements.yml
ansible-playbook ansible/playbooks/validate-agent.yml
```

The optional `deploy-helm.yml` playbook can deploy the chart when provided image and database variables. In the recommended GitOps setup, Ansible is for host/configuration automation while Argo CD owns application deployment.

## 12. Security and operational caveats

- No real secrets, AWS credentials, GitHub tokens, database passwords or domain certificates are included.
- Scan dependencies and container images; review Trivy findings before accepting exceptions.
- Add authentication/authorization, audit trails, request throttling, backup/restore tests, alert routing and disaster recovery before production use.
- The Terraform EKS example uses public worker subnets and does not provision RDS, NAT, AWS Load Balancer Controller, Route 53, ACM, Argo CD or monitoring automatically. Those are separate deployment tasks.
- Review AWS pricing in your region before enabling EKS, EC2, load balancers, RDS, NAT or log retention.

## 13. Suggested implementation order

1. Run Maven tests locally.
2. Configure Jenkins and GitHub webhook.
3. Configure SonarQube and Quality Gate webhook.
4. Configure JFrog credentials and repository (optional).
5. Configure Docker and Trivy on the Linux agent.
6. Create ECR and push an immutable image.
7. Provision EKS only when ready to incur charges.
8. Configure PostgreSQL and the Kubernetes Secret.
9. Install Argo CD and configure the separate GitOps repository.
10. Install AWS Load Balancer Controller and configure DNS/HTTPS.
11. Install Prometheus/Grafana and enable ServiceMonitor.
12. Validate rollout, health endpoint, logs, dashboards and alerts.

Jenkins automatic build test
