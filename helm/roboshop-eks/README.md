# Roboshop Helm Chart For AWS EKS

This chart is a separate EKS-focused version of the Roboshop Helm deployment.

It keeps the original service layout, but adds AWS-oriented features such as:

- optional ALB ingress support
- AWS load balancer annotations on Services
- Kubernetes `Secret` resources for sensitive values
- persistent volume claims for stateful services
- more EKS-friendly replica counts and resource requests

## Chart Location

```powershell
.\helm\roboshop-eks
```

## Validate

From the repository root:

```powershell
helm lint .\helm\roboshop-eks
helm template roboshop-eks .\helm\roboshop-eks --namespace roboshop
```

## Install On EKS

```powershell
helm upgrade --install roboshop-eks .\helm\roboshop-eks --namespace roboshop --create-namespace
```

## Verify

```powershell
helm status roboshop-eks -n roboshop
kubectl get pods,svc,pvc -n roboshop
```

## Notes

- The chart defaults to `LoadBalancer` for `frontend`.
- If you prefer ALB ingress, set `frontend.ingress.enabled=true`.
- Review secret values in `values.yaml` before deploying to AWS.
- Review storage class names before deploying to your EKS cluster.
