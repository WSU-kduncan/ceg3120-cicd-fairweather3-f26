#!/bin/bash
# container refresher script (should replace the latest website with the latest image)

# Vars
IMAGE="nfairweather93/count-up:latest"

docker stop website
docker rm website

docker pull "$IMAGE"

docker run -d --name website --restart unless-stopped -p 80:80 "$IMAGE"