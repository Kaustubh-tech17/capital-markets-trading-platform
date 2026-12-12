# GitOps repository example

Create a separate Git repository for GitOps. Copy `apps/trading-service` to its root and update `argocd/application.yaml` with that repository URL. Jenkins can update `apps/trading-service/values.yaml` when `ENABLE_GITOPS_UPDATE=true`; configure the `gitops-repo-credentials` Jenkins credential and ensure `yq` v4 is installed on the Jenkins agent. Argo CD then reconciles the chart into the cluster.

Do not let Jenkins also run `helm upgrade` for the same release when Argo CD owns it.
