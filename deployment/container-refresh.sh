#!/bin/bash
# container refresher script (should replace the latest website with the latest image)

# Steps from da lab
# pull image
# stop and remove container (if it's real)
# run detached container that restarts when docker starts

# Vars
IMAGE="nfairweather93/count-up:latest"
CONTAINER_NAME="website"

# output to see if it's actually working
# if the pull doesn't work, I believe this should quit and make the old site keep running
echo "Pulling $IMAGE"
docker pull "$IMAGE" || exit 1

echo "Old container needs stopped and removed."
docker stop $CONTAINER_NAME
docker rm $CONTAINER_NAME

echo "starting a new container"
docker run -d --name "$CONTAINER_NAME" --restart unless-stopped -p 80:80 "$IMAGE"

# Get rid of old image layers
docker image prune -f
docker ps --filter "name=$CONTAINER_NAME"