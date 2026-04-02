# Roboshop Helm Migration Lessons Learned

## Summary

This document captures the issues we hit while moving the Roboshop application from service-specific raw Kubernetes manifests to a reusable Helm chart, along with the resolution for each issue.

## Initial State

- The Helm chart could render basic `Deployment` and `Service` resources.
- The chart was not yet functionally equivalent to the original manifests.
- Several services depended on config, probes, and mounts that were present in the raw manifests but missing from Helm.

## Issues And Resolutions

### 1. Helm chart only covered containers and ports

Issue:
- The first chart version created only generic `Deployment` and `Service` resources.
- It did not include service-specific `ConfigMap` data, probe settings, runtime env, or mounted config files.

Resolution:
- Expanded [values.yaml](/c:/Users/bhask/DevOps/repos/rsmk8/k8-roboshop/helm/roboshop/values.yaml) to carry service-specific settings.
- Added templated support for:
  - `ConfigMap`
  - `envFrom`
  - direct `env`
  - `startupProbe`
  - `readinessProbe`
  - `livenessProbe`
  - `volumes`
  - `volumeMounts`
  - service enable/disable behavior

Lesson learned:
- A generic Helm chart is only useful if it preserves the operational behavior of the original manifests, not just the image names.

### 2. Original manifest behavior was hidden in per-service YAML files

Issue:
- Important runtime behavior lived inside `cart/manifest.yaml`, `catalogue/manifest.yaml`, `frontend/manifest.yaml`, `mysql/manifest.yaml`, and other service manifests.
- If those files were not compared carefully, the Helm chart would deploy syntactically valid but functionally incomplete workloads.

Resolution:
- Reviewed all service manifests and ported the missing behavior into Helm values and templates.
- Added frontend nginx config injection, MySQL config injection, and app dependency env values.

Lesson learned:
- During Helm migration, every original manifest should be treated as a source of truth until parity is verified.

### 3. Helm template safety problems with optional values

Issue:
- The first template pass assumed every service had a `configMap` block.
- `helm lint` and `helm template` failed with a nil pointer error when a service did not define that field.

Resolution:
- Updated templates to safely read optional keys with `get`.
- Added conditional logic so templates render correctly even when optional service settings are absent.

Lesson learned:
- Helm templates should always be written defensively when values are optional.

### 4. Debug workload did not fit the generic deployment pattern

Issue:
- The `debug` manifest was a plain `Pod`, not a `Deployment`.
- It also did not need a Service.

Resolution:
- Added `workloadKind` support so the chart can render either a `Pod` or a `Deployment`.
- Disabled Service creation for `debug`.

Lesson learned:
- Not every workload in a repo should be forced into one resource pattern.

### 5. Service labels/selectors did not match the original workloads

Issue:
- The original chart used a simplified `app: name` label style.
- The raw manifests used `project`, `component`, and `tier`.
- This mismatch would break service-to-pod selection and network policy targeting if mixed with existing resources.

Resolution:
- Standardized labels and selectors in the chart to match the original manifest pattern:
  - `project`
  - `component`
  - `tier`

Lesson learned:
- Label strategy is part of application behavior, not just metadata style.

### 6. Network policy parity was missing

Issue:
- MongoDB had a dedicated `NetworkPolicy` in the raw manifests.
- The original Helm chart did not represent it.

Resolution:
- Added [networkpolicy.yaml](/c:/Users/bhask/DevOps/repos/rsmk8/k8-roboshop/helm/roboshop/templates/networkpolicy.yaml).
- Added a values-driven policy definition for MongoDB ingress from `catalogue` and `user`.

Lesson learned:
- Security and connectivity rules must be migrated along with compute resources.

### 7. First Helm install conflicted with existing manually created resources

Issue:
- The namespace already contained resources created from raw manifests.
- `helm upgrade --install` failed because resources such as `ConfigMap/catalogue` were not owned by Helm.

Resolution:
- Used `--take-ownership` to let Helm adopt existing resources where possible.
- Resolved a `frontend` `ConfigMap` field-manager conflict by deleting only that conflicting object and retrying the install.

Lesson learned:
- Migrating an already-running namespace to Helm often requires ownership adoption planning, not just a direct install.

### 8. Deployment names caused duplicate workloads instead of adoption

Issue:
- The Helm chart originally named Deployments with the release prefix, such as `roboshop-cart`.
- The raw manifests used plain names such as `cart`, `catalogue`, and `frontend`.
- This created duplicate Deployments instead of letting Helm manage the existing workloads.

Resolution:
- Changed Helm deployment naming to match the original manifest names.
- Removed the old manually-managed `catalogue`, `frontend`, and `mongodb` Deployments so Helm could reconcile them cleanly.

Lesson learned:
- Resource naming is a migration boundary. If names drift, adoption becomes duplication.

### 9. Existing failed test release created extra namespace noise

Issue:
- An earlier failed Helm attempt left a separate failed release in `roboshop-helm`.

Resolution:
- Uninstalled the failed `roboshop` release from the `roboshop-helm` namespace after the real deployment in `roboshop` succeeded.

Lesson learned:
- Clean up failed test releases once the final namespace and release layout are known.

### 10. Image pull time on Minikube looked like app failure

Issue:
- Many pods sat in `ContainerCreating` for several minutes.
- At first glance this looked like a broken chart.

Resolution:
- Verified with `kubectl describe pod` and events that image pulls were still in progress.
- Waited for large service images to download fully before judging rollout health.

Lesson learned:
- On a single-node Minikube cluster, slow image pulls can look like application failure even when manifests are correct.

### 11. Liveness and readiness probes were too aggressive for cold starts

Issue:
- Several services started successfully but were killed before becoming ready.
- `catalogue`, `cart`, `payment`, `shipping`, `mongodb`, `mysql`, and `rabbitmq` all showed startup-related instability at some point.

Resolution:
- Added missing `startupProbe` definitions.
- Increased startup windows for slow services, especially:
  - `shipping`
  - `mongodb`
  - `mysql`
  - `rabbitmq`

Lesson learned:
- If probes are migrated without considering startup time, Kubernetes can create artificial instability.

### 12. MongoDB was not reachable on the pod IP

Issue:
- MongoDB logs showed it listening on localhost rather than exposing itself properly inside the cluster.
- Probe failures continued even after the container was clearly starting.

Resolution:
- Added MongoDB runtime args in Helm values to pass `--bind_ip_all`.

Lesson learned:
- Container defaults that work in a standalone container do not always work correctly inside Kubernetes networking.

### 13. MySQL needed a much longer bootstrap window

Issue:
- MySQL spends significant time initializing data files, starting a temporary server, and running seed SQL scripts.
- The original probe timing was not long enough to survive that full bootstrap cycle.

Resolution:
- Extended MySQL startup probe timing substantially.
- Waited for the init SQL sequence to finish before expecting port `3306` to accept traffic.

Lesson learned:
- Stateful services often need startup timing based on real initialization phases, not generic defaults.

### 14. Shipping failures were downstream symptoms, not a primary defect

Issue:
- `shipping` kept restarting and initially looked broken.
- Its logs showed MySQL connection errors during startup.

Resolution:
- Treated `shipping` as dependent on database readiness instead of changing the app first.
- Once MySQL became healthy, `shipping` stabilized.

Lesson learned:
- When a downstream service fails during bootstrap, inspect its dependencies before changing that service’s manifest.

### 15. RabbitMQ needed more time even though the container itself was healthy

Issue:
- RabbitMQ logs showed normal broker startup progression, but Kubernetes kept failing the startup probe too early.

Resolution:
- Increased RabbitMQ startup probe tolerance so the broker could complete boot and expose port `5672`.

Lesson learned:
- Message brokers can have healthy startup logs well before their probe port is actually available.

## Final Outcome

- Helm chart renders cleanly with `helm lint` and `helm template`.
- Helm release `roboshop` is deployed successfully in namespace `roboshop`.
- All application Deployments became healthy:
  - `cart`
  - `catalogue`
  - `frontend`
  - `mongodb`
  - `mysql`
  - `payment`
  - `rabbitmq`
  - `redis`
  - `shipping`
  - `user`
- The `debug` pod is also running.

## Recommended Practices For Future Work

- Compare raw manifests against Helm output resource-by-resource before first install.
- Keep Helm names aligned with existing production resource names when doing adoption.
- Add `startupProbe` early for services with large images, database initialization, or broker startup steps.
- Validate rollout with both `helm` and `kubectl`:
  - `helm lint`
  - `helm template`
  - `kubectl describe pod`
  - `kubectl get events`
  - `kubectl logs`
- Treat dependency failures as part of rollout sequencing, not always as app defects.
