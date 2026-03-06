REGISTRY ?= ghcr.io/bohunn
SERVER_IMAGE ?= $(REGISTRY)/quake-server:latest
DOWNLOAD_IMAGE ?= $(REGISTRY)/quake-download:latest

.PHONY: build-server build-download build push deploy undeploy info

## Build both images
build: build-server build-download

build-server:
	docker build -t $(SERVER_IMAGE) -f server/Dockerfile server/

build-download:
	docker build -t $(DOWNLOAD_IMAGE) -f download/Dockerfile download/

## Push images to registry
push:
	docker push $(SERVER_IMAGE)
	docker push $(DOWNLOAD_IMAGE)

## Deploy all resources
deploy:
	oc apply -f k8s/namespace.yaml
	oc apply -f k8s/configmap.yaml
	oc apply -f k8s/deployment-server.yaml
	oc apply -f k8s/service-server.yaml
	oc apply -f k8s/deployment-download.yaml
	oc apply -f k8s/service-download.yaml
	oc apply -f k8s/route-download.yaml

## Remove everything
undeploy:
	oc delete -f k8s/route-download.yaml --ignore-not-found
	oc delete -f k8s/service-download.yaml --ignore-not-found
	oc delete -f k8s/deployment-download.yaml --ignore-not-found
	oc delete -f k8s/service-server.yaml --ignore-not-found
	oc delete -f k8s/deployment-server.yaml --ignore-not-found
	oc delete -f k8s/configmap.yaml --ignore-not-found
	oc delete -f k8s/namespace.yaml --ignore-not-found

## Show connection info
info:
	@echo "Download site:"
	@oc get route quake-download -n quake -o jsonpath='https://{.spec.host}{"\n"}'
	@echo "Game server:"
	@oc get svc quake-server -n quake -o jsonpath='{.spec.clusterIP}:{.spec.ports[0].nodePort}{"\n"}'
