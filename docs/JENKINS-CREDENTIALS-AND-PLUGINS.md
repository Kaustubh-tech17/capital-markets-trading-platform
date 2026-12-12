# Jenkins setup reference

## Required plugins

- Pipeline
- Git
- Credentials Binding
- JUnit
- SonarQube Scanner for Jenkins
- Workspace Cleanup

## Jenkins global configuration

- Configure JDK/tool installations or ensure Java 17 is on the agent PATH.
- Configure SonarQube installation name exactly `SonarQube`.
- Configure the SonarQube webhook to `https://<jenkins-host>/sonarqube-webhook/`.
- Create a Linux agent with label `docker-aws-java17`.
- Agent tools: Git, Java 17, Maven 3.9+, Docker Engine, AWS CLI v2, Trivy, curl; yq v4 only if GitOps auto-update is enabled.

## Credentials

| Jenkins ID | Type | Used for |
|---|---|---|
| `jfrog-credentials` | Username/password or access token | Optional JFrog upload |
| `gitops-repo-credentials` | Username/token | Optional GitOps repository write |

For AWS, prefer an instance profile or workload identity attached to the Jenkins agent. The agent role needs ECR authorization and push actions scoped to the target repository, plus `sts:GetCallerIdentity`.

## Pipeline toggles

- `ENABLE_JFROG_UPLOAD=false` until JFrog URL, repository and credentials are ready.
- `ENABLE_GITOPS_UPDATE=false` until GitOps repo, file path, credential and yq v4 are ready.

The pipeline is a template: validate it against your Jenkins controller and plugin versions before production use.
