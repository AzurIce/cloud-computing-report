#!/bin/bash
set -e

echo "Building Docker image..."

docker build -t wasmedge-demo:latest .

echo "Docker image built."
echo ""
echo "Run:"
echo "  docker run --rm wasmedge-demo:latest health"
echo "  docker run --rm wasmedge-demo:latest bench"
echo "  echo '{\"n\":35}' | docker run --rm -i wasmedge-demo:latest compute"