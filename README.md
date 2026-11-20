# Deploying Apache Airflow on Kubernetes

[![Kubernetes](https://img.shields.io/badge/Kubernetes-Orchestration-326CE5?logo=kubernetes&logoColor=white)](https://kubernetes.io/)
[![Apache Airflow](https://img.shields.io/badge/Apache%20Airflow-Workflow%20Orchestration-017CEE?logo=apacheairflow&logoColor=white)](https://airflow.apache.org/)
[![Helm](https://img.shields.io/badge/Helm-Package%20Manager-0F1689?logo=helm&logoColor=white)](https://helm.sh/)
[![Kind](https://img.shields.io/badge/Kind-Local%20Kubernetes-326CE5?logo=kubernetes&logoColor=white)](https://kind.sigs.k8s.io/)
[![Docker](https://img.shields.io/badge/Docker-Containerization-2496ED?logo=docker&logoColor=white)](https://www.docker.com/)
[![Make](https://img.shields.io/badge/Make-Automation-427819?logo=gnu&logoColor=white)](https://www.gnu.org/software/make/)
![Persistent Storage](https://img.shields.io/badge/Persistent_Storage-PVC%20%7C%20PV-4CAF50)
![YAML](https://img.shields.io/badge/YAML-Manifests-CB171E?logo=yaml&logoColor=white)
![Build Status](https://github.com/zablon-oigo/k8-airflow/actions/workflows/ci.yaml/badge.svg)
![Build Status](https://github.com/zablon-oigo/k8-airflow/actions/workflows/deploy.yaml/badge.svg)

This project demonstrates how to deploy Apache Airflow on a multi-node Kubernetes cluster using Kind and Helm.

It uses a PersistentVolumeClaim (PVC) to manage DAG storage, allowing DAG files to be shared across Airflow components. Airflow is configured through custom Helm values.


### Architecture

<img width="741" height="426" alt="airflow excalidraw" src="https://github.com/user-attachments/assets/52b4255b-6eda-4ce0-9144-759135bcfec8" />


#### 1. Prerequisites

Ensure the following tools are installed:

```bash
docker --version
kind version
kubectl version --client
helm version
```

#### 2. Create a Kubernetes Cluster

Create a multi-node Kubernetes cluster using Kind:

```bash
kind create cluster --config kind-multi-node.yaml
```

Verify that the cluster is running:

```bash
kubectl get nodes
```

#### 3. Add the Apache Airflow Helm Repository

Add the official Apache Airflow Helm chart repository:

```bash
helm repo add apache-airflow https://airflow.apache.org
```

Update the Helm repositories:

```bash
helm repo update
```

Verify that the Airflow chart is available:

```bash
helm search repo apache-airflow
```

#### 4. Create the Airflow Namespace

Create a dedicated Kubernetes namespace for Airflow:

```bash
kubectl create namespace airflow
```

Verify the namespace:

```bash
kubectl get namespace airflow
```

#### 5. Configure Airflow Using Custom Helm Values

Export the default Airflow Helm chart configuration:

```bash
helm show values apache-airflow/airflow > custom_values.yaml
```

Edit `custom_values.yaml` to configure the Airflow deployment.

##### Configure DAG Persistence

Enable DAG persistence and reference an existing PersistentVolumeClaim:

```yaml
dags:
  persistence:
    enabled: true
    existingClaim: airflow-dags
```

This configuration instructs Airflow to use the existing `airflow-dags` PVC for DAG storage instead of relying on the default DAG storage configuration.

#### 6. Create the PersistentVolumeClaim

Apply the PVC manifest:

```bash
kubectl apply -f pvc.yaml -n airflow
```

Verify that the PVC has been created:

```bash
kubectl get pvc -n airflow
```

Ensure the claim is bound before proceeding.

#### 7. Deploy Airflow Using Helm

Install Airflow using the custom configuration:

```bash
helm upgrade --install airflow apache-airflow/airflow \
  --namespace airflow \
  --values custom_values.yaml
```

Check the deployment status:

```bash
kubectl get pods -n airflow
```

Wait until the Airflow components are running:

```bash
kubectl get pods -n airflow -w
```

#### 8. Deploy DAG Files

With PVC-based DAG persistence enabled, DAG files can be copied into the shared DAG volume through a running Airflow pod.

First, identify the DAG processor pod:

```bash
kubectl get pods -n airflow
```

Copy the DAG file into the DAG processor container:

```bash
kubectl cp ./dags/titanic_dag.py \
  airflow/<airflow-dag-processor-id>:/opt/airflow/dags/titanic_dag.py \
  -c dag-processor
```

Verify that the DAG file exists:

```bash
kubectl exec -n airflow <airflow-dag-processor-id> \
  -c dag-processor -- ls -lah /opt/airflow/dags
```

Because the DAG directory uses persistent shared storage, the file is accessible to the other Airflow components mounting the same PVC.

#### 9. Expose the Airflow Webserver

Apply the Kubernetes Service manifest:

```bash
kubectl apply -f svc.yaml -n airflow
```

Verify the service:

```bash
kubectl get svc -n airflow
```

Access the Airflow web interface:

>http://localhost:30080

#### 10. Clean Up Resources

When finished, uninstall the Airflow Helm release:

```bash
helm uninstall airflow -n airflow
```

Delete the Airflow namespace and its remaining resources:

```bash
kubectl delete namespace airflow
```

Delete the Kind cluster:

```bash
kind delete cluster
```

This removes the Kubernetes cluster and its associated resources.
