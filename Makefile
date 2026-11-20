NAMESPACE := airflow
CLUSTER_NAME := demo
RELEASE := airflow
CHART := apache-airflow/airflow
DAG_FILE := ./dags/titanic_dag.py

.PHONY: help cluster namespace pvc service airflow dags status clean

help:
	@echo "Airflow Kubernetes Deployment"
	@echo ""
	@echo "Available commands:"
	@echo "  make cluster    - Create Kind cluster"
	@echo "  make namespace  - Create Airflow namespace"
	@echo "  make pvc        - Create DAG PersistentVolumeClaim"
	@echo "  make airflow    - Install/upgrade Airflow using Helm"
	@echo "  make dags       - Copy DAG files to PVC"
	@echo "  make service    - Create Airflow webserver service"
	@echo "  make status     - Check Kubernetes resources"
	@echo "  make clean      - Remove Airflow and Kind cluster"

cluster:
	kind create cluster --name $(CLUSTER_NAME) --config kind-multi-node.yaml

namespace:
	kubectl create namespace $(NAMESPACE) --dry-run=client -o yaml | kubectl apply -f -

pvc:
	kubectl apply -f pvc.yaml -n $(NAMESPACE)

airflow:
	helm upgrade --install $(RELEASE) $(CHART) \
		-n $(NAMESPACE) \
		-f custom_values.yaml

service:
	kubectl apply -f svc.yaml -n $(NAMESPACE)

dags:
	@POD=$$(kubectl get pods -n $(NAMESPACE) \
		-l component=dag-processor \
		-o jsonpath='{.items[0].metadata.name}'); \
	kubectl cp $(DAG_FILE) \
		$(NAMESPACE)/$$POD:/opt/airflow/dags/ \
		-c dag-processor

status:
	kubectl get nodes
	kubectl get pods -n $(NAMESPACE)
	kubectl get pvc,svc -n $(NAMESPACE)

clean:
	helm uninstall $(RELEASE) -n $(NAMESPACE) || true
	kubectl delete namespace $(NAMESPACE) --ignore-not-found
	kind delete cluster --name $(CLUSTER_NAME)
