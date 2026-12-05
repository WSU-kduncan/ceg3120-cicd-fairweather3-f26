# CEG3120 - CI/CD Projects - Nathan Fairweather

## Description
This class repository houses a small, kinda dumb website, but, it also houses a bigger, cooler pipeline that can automatically build and deploy it whenever changes are pushed to it. In short, GitHub Actions builds the website and makes it a Docker image, and that image is pushed to DockerHub. GitHub proceeds to use a webhook with an AWS EC2 server, and that server pulls the new image and restarts the website with it.

*Continuous integration and continuous deployment for fancy terms I should get better at using immediately*

## Repo Contents
|Location|What it does :O|
|--------|---------------|
|[`web-content`](./web-content/)|Website and Dockerfile used to make the image|
|.github/workflows|The GitHub Actions workflow that can build and push the image to DockerHub|
|[`EC2 Template`](./cd-ec2-template.yml)|CF Template to build the EC2 server|
|[`Container Refresh Script`](./deployment/container-refresh.sh)|Bash script to pull the latest image and replace the currently running one|
|[`hooks.json`](./deployment/hooks.json)|Hook definition to run the script when a correct payload arrives from GitHub|
|[`webhook.service`](./deployment/webhook.service)|systemd service file to start the webhooks when the server turns on|
|[`README-CD.md`](./README-CD.md)|Documentation for continuous deployment, how it was created, and how it works|
|[`README-CI.md`](./README-CI.md)|Documentation for continuous integration, how it was created, and how it works|

## Extra Explanation

- **README-CI.md: Continuous Integration**
    - Specifically talks about how the website was containerized by Docker, and how GitHub Actions is able to build and push versions of the image to DockerHub when a tag is pushed.
- **README-CD.md: Continuous Deployment**
    - Specifically talks about how the EC2 server is created and set up with Docker, how the container-refresh script works, and how and why the webhook listener works.
