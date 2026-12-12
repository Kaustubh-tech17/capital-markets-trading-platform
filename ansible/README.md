# Ansible automation

Install Ansible and the collection:
`ansible-galaxy collection install -r ansible/requirements.yml`

Validate a Linux Jenkins agent:
`ansible-playbook ansible/playbooks/validate-agent.yml`

Deploy the Helm chart (requires kubectl context, Helm and supplied extra vars):
`ansible-playbook ansible/playbooks/deploy-helm.yml -e image_repository=ACCOUNT.dkr.ecr.ap-south-1.amazonaws.com/trading-service -e image_tag=GIT_SHA -e database_host=DB_ENDPOINT`

Ansible deployment is an optional operational path. For the GitOps flow, let Argo CD own Kubernetes releases and use Ansible for agent/configuration tasks.
