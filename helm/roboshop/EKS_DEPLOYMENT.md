# Deploying Roboshop Helm Chart On AWS EKS

## Overview

This document explains how to use the `helm/roboshop` chart to deploy the Roboshop application on Amazon EKS.

## Prerequisites

- An AWS account
- AWS CLI configured with valid credentials
- `kubectl` installed
- `helm` installed
- `eksctl` installed

## 1. Create Or Use An EKS Cluster

You can create a new EKS cluster with `eksctl`:

```powershell
eksctl create cluster --name roboshop-eks --region us-east-1 --nodes 2
```

If you already have an EKS cluster, you can use that instead.

## 2. Configure kubectl For The EKS Cluster

Update your kubeconfig so `kubectl` points to the EKS cluster:

```powershell
aws eks update-kubeconfig --region us-east-1 --name roboshop-eks
kubectl get nodes
```

If the cluster is configured correctly, `kubectl get nodes` should show your EKS worker nodes.

## 3. Review The Helm Values

Before deploying, review [values.yaml](/c:/Users/bhask/DevOps/repos/rsmk8/k8-roboshop/helm/roboshop/values.yaml).

Important settings for EKS:

- `frontend.service.type`
  Keep this as `LoadBalancer` if you want AWS to provision an external load balancer.
- `imagePullPolicy`
  `Always` is acceptable for demos, but fixed image tags are better for repeatable deployments.
- container images
  Make sure all images in the chart are accessible from EKS.
- credentials
  Current values are demo-friendly. For real environments, move passwords and sensitive values to Kubernetes `Secret`s.
- persistence
  Database services are not yet using persistent volumes, so current behavior is best suited for testing or learning environments.

## 4. Validate The Chart

From the repository root:

```powershell
cd c:\Users\bhask\DevOps\repos\rsmk8\k8-roboshop
helm lint .\helm\roboshop
helm template roboshop .\helm\roboshop --namespace roboshop
```

This helps catch issues before applying the chart to EKS.

## 5. Install The Chart On EKS

Deploy the application with:

```powershell
helm upgrade --install roboshop .\helm\roboshop --namespace roboshop --create-namespace
```

## 6. Verify The Deployment

Check the release and Kubernetes resources:

```powershell
helm status roboshop -n roboshop
kubectl get pods,svc -n roboshop
```

Wait until all pods are in `Running` state and ready.

## 7. Access The Frontend

Because the frontend service is configured as `LoadBalancer`, AWS should provision an external load balancer for it.

Check the external endpoint:

```powershell
kubectl get svc frontend -n roboshop
```

Look for the external hostname or IP in the `EXTERNAL-IP` column.

## Current Fit For EKS

This chart can be deployed on EKS and is suitable for:

- demos
- learning
- functional testing

## Recommended Improvements Before Production Use

- move sensitive values to Kubernetes `Secret`s
- add persistent storage for MySQL, MongoDB, and RabbitMQ if required
- add resource requests and limits
- add ingress support
- add TLS and DNS integration
- add monitoring and logging

## Helpful Commands

Check all Roboshop resources:

```powershell
kubectl get all -n roboshop
```

Upgrade after chart changes:

```powershell
helm upgrade roboshop .\helm\roboshop --namespace roboshop
```

Remove the release:

```powershell
helm uninstall roboshop -n roboshop
```
