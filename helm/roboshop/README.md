# Roboshop Helm chart (Minikube)

This chart deploys the Roboshop microservices on a local Minikube cluster using Helm.

Deployment status

- Status as of 2026-03-31: In progress
- Completed: Helm chart scaffolded with shared `values.yaml` plus generated `Deployment` and `Service` templates for all defined services.
- Completed: `helm template roboshop ./helm/roboshop` renders successfully for the current chart.
- Pending: Service-specific `ConfigMap` resources from the original manifests have not been moved into the chart yet.
- Pending: Several application dependencies are missing from Helm values/env, including catalogue, cart, user, shipping, payment, and RabbitMQ runtime settings.
- Pending: Health checks are not yet templated in the Helm deployment, so readiness and liveness behavior from the original manifests is not preserved.
- Pending: Frontend and MySQL volume mounts/config injection are not yet represented in the chart.
- Pending: MongoDB network policy and other manifest-level operational settings still need to be ported if feature parity with the raw manifests is required.
- Overall: The Helm deployment is structurally ready, but it is not yet functionally equivalent to the service manifests in this repository, so a full Roboshop deployment is not confirmed end to end.

Quick start

1. Start or use an existing Minikube cluster and enable ingress if you need it:

```powershell
minikube start --driver=hyperv
minikube addons enable ingress
```

2. (Optional) Build images into Minikube's Docker daemon so Helm will use them without pushing:

```powershell
# Configure your shell to use Minikube's Docker daemon (PowerShell):
minikube -p minikube docker-env --shell powershell | Invoke-Expression
docker build -t ghcr.io/roboshop/frontend:latest ./frontend
# Repeat for other services
```

3. Install the chart:

```powershell
helm install roboshop ./helm/roboshop --create-namespace --namespace roboshop
```

4. See NOTES after install for accessing services.

Customization

- Edit `helm/roboshop/values.yaml` to point images to your local tags, set env vars, or enable/disable services.

Notes

- This chart is intentionally generic: it iterates services defined in `values.yaml` and creates Deployments + Services.
- For production or more advanced setups, split services into subcharts, add readiness/liveness probes, persistent volumes, and RBAC as needed.
