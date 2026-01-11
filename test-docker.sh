#!/bin/bash

set -eux -o pipefail

CONTAINER_HANDLER=${CONTAINER:=docker}

${CONTAINER_HANDLER} build -f docker/steamcmd-minimal.Dockerfile docker -t starrupture
${CONTAINER_HANDLER}-compose -f srr-docker-compose.yaml up
