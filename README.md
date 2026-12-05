# CEG3120 - CI/CD Projects - Nathan Fairweather

## Description
This class repository houses a small, kinda dumb website, but, it also houses a bigger, cooler pipeline that can automatically build and deploy it whenever changes are pushed to it. In short, GitHub Actions builds the website and makes it a Docker image, and that image is pushed to DockerHub. GitHub proceeds to use a webhook with an AWS EC2 server, and that server pulls the new image and restarts the website with it.

*Continuous integration and continuous deployment for fancy terms I should get better at using immediately*

## Repo Contents
|Location|What it does :O|
|--------|---------------|
|[`web-content`](./web-content/)||
|.github/workflows||
|[`EC2 Template`](./cd-ec2-template.yml)||
|[`Container Refresh Script`](./deployment/container-refresh.sh)||
|[`hooks.json`](./deployment/hooks.json)||
|[`webhook.service`](./deployment/webhook.service)||
|[`README-CD.md`](./README-CD.md)||
|[`README-CI.md`](./README-CI.md)||


## Extra Documentation