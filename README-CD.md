# Project 7 - Nathan Fairweather - CEG 3120
*Presentation Scheduled for December 7th, 2:30pm*

---

# Part 4 - Project Description and Diagram

### Project Goal

Project 7: The goal of my project is to automatically deploy a new version of my little webpage whenever I release one. Whenever a new version tag is pushed to GitHub, a new container image builds and is pushed to DockerHub. From there, GitHub tells my AWS EC2 server to pull the new image and replace the running container with the new one.

### Tools
|Tool|Purpose|
|----|-------|
|GitHub|Houses my code, workflow, and deployment files. Sends a webhook when the build finishes|
|GitHub Actions|Builds my website, pushes the website to DockerHub|
|DockerHub|Stores the `nfairweather93/count-up:latest` image|
|AWS CloudFormation|Builds from my `cd-ec2-template.yml` file.|
|Docker|Runs the website|
|adnanh's webhook|Listens on port 9000 for requests from GitHub, runs the refresh container script|
|AWS EC2|Server that runs the website and webhooks|
|Everyone's favorite, Bash|Pulls the latest version of the website image, gets rid of the old one, starts a new one|

### Diagram
```mermaid
flowchart TB
    dev["Developer<br/>git push origin vX.Y.Z"]

    subgraph GH["GitHub"]
        repo["Repo receives version tag"]
        action["GitHub Actions starts"]
        build["Build image from ./web-content/"]
        hook["Workflow run completed successfully. Webhook sends payload, signed with secret signature"]
    end

    subgraph DH["DockerHub"]
        image["nfairweather93./count-up<br/>tags:latest, X, X.Y"]
    end

    subgraph AWS["AWS EC2 Instance"]
        listener["webhook service on port 9000"]
        rules{"hooks.json rules pass. Valid signature and conclusion is success"}
        reject["Rejected, script does not run"]
        script["container-refresh.sh"]
        pull["docker pull: latest"]
        swap["docker stop and docker remove the old website"]
        run["docker run -d --restart unless-stopped -p 80:80 --name website"]
        site["New container creates the website on port 80"]
    end

    dev --> repo --> action --> build
    build -- "docker push" --> image
    build --> hook
    hook -- "HTTP /hooks/container-refresh" --> listener
    listener --> rules
    rules -- "no" --> reject
    rules -- "yes" --> script --> pull
    image -- "image pulled" --> pull
    pull --> swap --> run --> site
```

## Issues

The project is inherently flawed. The webhook secret is in the public repo. Technically, the assignment is fine with this (Thank you for making our lives easier), but as the assignment also states, that would not be smart in the corporate world.

## Resources:

- Docker pruning: `docs.docker.com/engine/manage-resources/pruning/`
- Docker webhooks: `https://docs.docker.com/docker-hub/repos/manage/webhooks/`
- More docker webhooks: `https://hookdeck.com/webhooks/platforms/guide-to-docker-hub-webhooks-features-and-best-practices`
- Making a GitHub webhook: `https://docs.github.com/en/webhooks/using-webhooks/creating-webhooks`
- About events and payloads: `https://docs.github.com/en/webhooks/webhook-events-and-payloads`
- Viewing the deliveries: `https://docs.github.com/en/webhooks/testing-and-troubleshooting-webhooks/viewing-webhook-deliveries`

---

# Part 1 - Script a Refresh

### EC2 Instance Details

The CD Host is built with the template [cd-ec2-template.yml](./.github/workflows/cd-ec2-template.yml). The template should be making:

- **VPC**: `Fairweather-CD-VPC`
- **Public Subnet**: `Fairweather-CD-PublicSubnet`
- **InternetGateway**: `Fairweather-CD-IGW`, which should be attacked to the VPC
- **Route Table**: `Fairweather-CD-PublicRT`, defaulted to *0.0.0.0/0*.
- **Security Group**: `Fairweather-CD-SG`, which is explained below **ME: EXPLAIN IT BELOW LATER, NOT DOING THAT NOW**
- **EC2 Instance**: `Fairweather-CD-Host`, hostname *Fairweather-CD*
- **Elastic IP**: `Fairweather-CD-EIP`, associated with the created instance.

References I like:
- https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-eipassociation.html`

### AMI Info
- **OS**: `Ubuntu 24.04`
- **AMI ID** (us-east-1): `ami-0d97d7f07b25dd693`
    - This gets read in through `Mappings` in the template. It should get read with `!FindInMap [AWSRegionAMI, !Ref 'AWS::Region', HVM64]`.
- **Default user**: `ubuntu`

### Instance Info
- `t2.medium`: 2 CPU Cores, 4 GB Ram. Extra memory to help with the host
    - Even though that's the default, `t2.micro`, `t2.small`, `t3.micro`, `t3.small`, and `t3.medium` are listed as allowed in case it's goofed and I mess with it at stack creation.

Here is a screenshot of the instance running:

![Instance Running](./Images-Lab7/InstanceRunning.png)

Here is a screenshot of the website that the instance houses, running:

![Website Running](./Images-Lab7/WebsiteRunning.png)

### Security Groups

| Port | Protocol | Source | Reason |
|------|----------|--------|--------|
|22    |TCP       |HomeIP  |SSH Home|
|22    |TCP       |`130.180.0.0/16`|SSH WSU|
|80    |TCP       |`0.0.0.0/0`|Any IPv4 for Web|
|80    |TCP       |`::/0`|Any IPv6 for Web|
|9000  |TCP       |HomeIP|Webhook from home|
|9000  |TCP       |Webhook IP Ranges|GitHub webhook deliveries IPv4|
|9000  |TCP       |`2a0a:a440::/29`,` 2606:50c0::/32`|GitHub webhook deliveries IPv6|

#### SG Justifications
- **SSH (22)** allows admin access. With that, I have it limited to places I work, aka my home IP and the WSU campus, since I most frequently work in the library.
- **Web (80)** holds the website, so it should be accessible from anywhere, both IPv4 and IPV6.
- **Webhook (9000)**: This one is a little more confusing, but it should be an endpoint for a redeploy (I think..?). It's reachable by GitHub's webhook servers and my home ip, since anyone with access could then make the server restart the container repeatedly.
- **Elastic IP**: the elastic ip is just a permanent IP address so that the instance doesn't change IP's every time it starts and stops. The IP just gets pulled from the stack when it's created in `CloudFormation`'s outputs.

Here is a screenshot of the security group on the instance:

![security rules](./Images-Lab7/SecurityRules.png)

### Docker Installation

*How to install docker into the instance*

```bash
# SSH Into the CD host
ssh -i ~/.ssh/labsuser.pem ubuntu@32.194.189.116

sudo apt update
sudo apt install -y docker.io
sudo systemctl enable --now docker
sudo usermod -aG docker ubuntu
exit
```

*How to confirm Docker is installed and can run a container*

```bash
docker --version
systemctl is-enabled docker
docker run --rm hello-world
```

Realistically speaking, these commands should show docker's version to prove it's installed, print "enabled", and pull a test image that should also print "hello from docker" or whatever that image actually does.

*Testing my container repo image from DockerHub*

```bash
# Getting the image
docker pull nfairweather93/count-up:latest
docker images

#Running a container from the image
docker run -it --rm -p 80:80 --name web-testing nfairweather93/count-up:latest
```

Docker can be seen running in the screenshot below:

![docker](./Images-Lab7/FirstDocker.png)

- `-it` and `-d`
    - `-it` is interactive, the container stays in the foreground on the terminal. You can see whatever the server is logging in the terminal, and ctrl+c will kill it like other commands.
    - `-d` is detached, which keeps the container in the background and only prints the ID. After disconnecting from the terminal, it should keep running, but the logs have to be read through `docker logs`.
    - Realistically speaking, `-d` is the better option to use after testing so that the website will keep running after I log out or if anything reboots.

From this point, the website should be up at `http://32.194.189.116`

---

### Bash Script Stuffs

**Description of the bash script**

[deployment/container-refresh.sh](./deployment/container-refresh.sh) should replace the running website with whatever is the `latest` version on DockerHub.

*How it works:*

1. Pulls the image (`nfairweather93/count-up:latest`). That pull is followed by the `|| exit ``, so that if the pulls fails, for I believe any reason, the script should exit immediately and leave the old container, so that something keeps running.
2. The old container is stopped and removed. On the first run, I don't believe there should be a container, so nothing should happen from this and the script should continue.
3. The new container is ran with:
    - `-d`, detached so it's in the background
    - `--restart unless-stopped` so that Docker restarts the container whenever the docker daemon starts.
    - `-p 80:80` to actually publish the site
4. Old image layers are pruned so repeated deploys don't cram the disk full of layers on layers.

A couple of variables are listed at the top of my script.

- **IMAGE** is just the image being pulled.
- **CONTAINER_NAME** is whatever I want the container to be named.

After the script runs, here is a screenshot of the image resetting:

![refresh ran](./Images-Lab7/RefreshRan.png)

The reboot policy (unless-stopped) can also be seen here:

![reboot policy](./Images-Lab7/RebootPolicy.png)

---

**Putting the script on my instance**

I kinda just brute forced it? *On the instance I:*

```bash
mkdir -p ~/deployment

cd ~/deployment

wget https://raw.githubusercontent.com/WSU-kduncan/ceg3120-cicd-fairweather3-f26/refs/heads/main/deployment/container-refresh.sh

chmod +x container-refresh.sh
```

**Making sure the script works on the instance**

The script seems to be working. This was done through:

```bash
# Running the script without a change
~/deployment/container-refresh.sh

# Making a change to the docker image
# This required a change to index.html and being located in that folder as the current working directory
docker build -t nfairweather93/count-up:latest .
docker push nfairweather93/count-up:latest

# Runn da script again
~/deployment/container-refresh.sh
```

After running the script the second time, I was able to open `http://32.194.189.116` and the change appeared in my browser.

I was even able to reboot and re-ssh in to see the image being listed as 'up'. To do so, I ran:

```bash
sudo reboot
#Waited a sec
docker ps
```

At this point, *website* was listed as `up` for a a few seconds without me having to start it.

When the site is updated for any reason, changes appear in the browser. Here are two screenshots of a before and after from an update:

![before](./Images-Lab7/SiteBefore.png)
![after](./Images-Lab7/SiteAfter.png)
--- 

# Part 2 - Listen

**Installing adnanh's webhook**

To install the webhook, I SSH'd back into the instance, and then ran

```bash
# Installation
sudo apt update
sudo apt install -y webhook

# Verification jazz
webhook --version
which webhook
```

### Webhook definition file

The hook definition is in my file [`deployment/hooks.json`](./deployment/hooks.json). On the instance, it should be stored at the filepath `/home/ubuntu/deployment/hooks.json`.

There is one hook defined which should contain this stuff:
- **ID**: *container-refresh*, which is the hooks name
- **execute-command**: the path to the refresh script on the instance
- **command-working-directory**: the folder that the script runs inside of
- **response-message**: the text returned to the user who triggers the hook
- **trigger-rule**: An and of two checks (so that both have to pass, or the script gets nuked).
    - `payload-hmac-sha256` so that each delivery is signed with HMAC-SHA256. The result should be sent inside of `X-Hub-Signature-256`. Webhook should compare with its secret, thus proving the connection to GitHub.
    - `workflow_run.conclusion` needs to be "success", as GitHub should only return that when the Action finishes, meaning everything was successful and the new image is good to go.

**Settings get to match inside of GitHub (Repository/Settings/Webhooks)**:

Had to create a webhook inside of GitHub:
- **Payload URL**: `http://32.194.189.116:9000/hooks/container-refresh`
- **Content Type**: `application/json`
- **Secret**: same secret in hooks.json
- **SSL Verification**: `Disabled`
- **Which Events**: "Workflow Runs" enabled; "Pushes" disabled.

---

**To verify the definition file was loaded by `webhook`**

Actually get the file into the instance, as I forgot to until now... :
```bash
cd ~/deployment
wget -O hooks.json https://raw.githubusercontent.com/WSU-kduncan/ceg3120-cicd-fairweather3-f26/refs/heads/main/deployment/hooks.json
```
Start webhook:
```bash
webhook -hooks /home/ubuntu/deployment/hooks.json -verbose
```
It shows that it found the webhook, and it's running in the correct location.

### To run a test of it working:
- I created a tag of a commit to the website with `git tag v1.1.2`
- I created one SSH terminal. This terminal had a webhook in the foreground
    - `webhook -hooks /home/ubuntu/deployment/hooks.json -verbose`
- I created another SSH terminal to watch the containers
    - `watch docker ps`
- In a third terminal (in my case my vscode), I pushed the commit and tag.

In this instance, my results were this:
- **GitHub Actions Tab**: The commit message turned to green
- **First terminal** showed the script output once the action went green
- **Second terminal** showed the website in `docker ps` (it's uptime was a few seconds, as it reset)
- **Settings/Webhooks/Recent Deliveries** in GitHub showed me my "Refreshing Container Yippee!" message.

Here is evidence of the message actually appearing in delivery contents:

![contents](./Images-Lab7/DeliveryContents.png)

Here is the `docker ps` command ran before and after a tag was made:

![docker ps change](./Images-Lab7/DockerPS_before_after.png)

Here is GitHub's recent deliveries page:

![Recent Deliveries Page](./Images-Lab7/RecentDeliveries.png)

---

The [webhook.service](./deployment/webhook.service) file also needs added to the instance

```bash
cd ~/deployment
wget -O webhook.service https://raw.githubusercontent.com/WSU-kduncan/ceg3120-cicd-fairweather3-f26/refs/heads/main/deployment/webhook.service
sudo cp webhook.service /etc/systemd/system/webhook.service
sudo systemctl daemon-reload
sudo systemctl enable webhook
sudo systemctl start webhook
systemctl status webhook
```

Here is a screenshot of the webhook being loaded:

![Hook Loaded](./Images-Lab7/HookLoaded.png)

Additionally, here is a screenshot of the hook's active status:
![Hook Active](./Images-Lab7/WebhookStatus.png)

*For my own sake, I am marking that right here my dang AWS timed out. Resetting it now*

After running this, my *status* is marked as running. 

**to summarize the `webhook` service file contents:**
- `[Unit]` is a simple description, which can be seen in `systemctl status`
- `[Service]`:
    - `User=ubuntu` is pretty self-explanatory. Ubuntu is the user instead of root, and ubuntu has access to docker
    - `ExecStart` is the command system runs which should load the hook definition. `-verbose` is added to its log is able to be read in `journalctl`.
- `[Install]`: uses `WantedBy=multi-user.target` which makes webhook start during boot once the service is on.

It can be checked with a couple of commands:
```bash
systemctl status webhook #should show "active (running)"
systemctl is-enabled webhook # should output "enabled"
```

---

# Part 3 - Send a Payload

*I already did task 1 for the most part before..*

But, for the sake of my own brain, here's the settings of that webhook:

|Setting|Value|Reason|
|-------|-----|------|
|Payload URL|http://32.194.189.116:9000/hooks/container-refresh|The elastic IP doesn't change, and then it's combined with the webhook port and the hook id from `hooks.json`|
|Content Type|`application/json`|`webook` parses through a JSON file `hooks.json`|
|Secret|the same secret as `hooks.json`|GitHub signs each payload with it to verify|
|SSL Verification|`Disabled`|the listener uses HTTP, it doesn't need to verify anything else|
|Events|`Workflow runs only`|workflow runs fire after the image is on DockerHub|

GitHub can only reach the listener through the security group. It allows port 9000 from the webhook ip's (from `https://api.github.com/meta`)

**Chosen Event:**

I chose `workflow_run` as GitHub sends a payload whenever a GitHub Actions workflow in the repo is completed. My workflow runs whenever I push a version tag (such as v1.1.1 from the last project). That builds the image and pushes the most recent one to DockerHub as `latest`.

My hook's trigger rule makes it so that `workflow_run.conclusion` has to be `success`, meaning the entire run finished.

**Not chosen events**:
|Event|Fire Timing|Why not|
|-----|-----------|-------|
|`push`|When the commit or tag gets to GitHub|This fires before the Actions has started. The script would pull `latest`, but latest would be the old version because of the time it actually takes to build.|
|`create`|When a tag or branch is made|Exact same issue as above|
|`release`|When a GitHub release is published|I don't use releases, and I'm also pretty sure it would have the same issue as above.|
|`workflow_job`|When a job in a workflow is started or completed|If multiple jobs were added, it would make sense that a job could be finished before the image is actually pushed, which would create the same problem the other events face|

---

**Verifying a successful payload delivery**

*To check on GitHub:*
- Go to settings > webhooks > recent deliveries
    - The latest `workflow run` delivery can be opened to show the following:
        - The request tab says that the action is "completed" and the conclusion is "success"
        - The response tab has status `200` and my message `Refreshing Container Yippee!`.

*To check in a terminal:*
- The instance logs (`journalctl -u webhook -f`) show the request, `container-refresh` actually triggering, and the script's outputs.
- `docker ps` shows the website's name with a new container id and a fresh uptime. 
    - With this, the website in the browser (might have the ctrl+shift+r) shows any changes.
- Redeliver can be selected on GitHub to re-send a delivery and not push a new tag

---

**Validating the webhook is only requests from GitHub**

The hook needs a valid `X-Hub-Signature-256` header. GitHub uses a HMAC-SHA256 header, using a secret as the key (the secret in `hooks.json`). GitHub must sign the delivery with once of those headers, and if the two don't match, the script doesn't run.

To validate, the webhook can be sent a request from a command like `curl` that isn't from GitHub. If it has the wrong secret or no signature, it will yell at you and say that the hook rules are not satisfied.

A bad request not working can be seen in the screenshots below (first screenshot is a failed request, second is the image not changing post-bad request):

![bad request](./Images-Lab7/BadRequest.png)
![bad request 2](./Images-Lab7/BadRequest2.png)

---

### GitHub Webhooks vs. DockerHub Webhooks

**GitHub**
- Uses many event types. My app uses `workflow_run` which sends a payload whenever the Build / Push to DockerHub workflow is completed. When `completed` and it returns `success`, it arrives at the end of the pipeline.

**DockerHub**
- Repo webhooks trigger off of image *pushes*. The payload holds the tag that was pushed and also repo details. This would also fire whenever a `docker push` was ran from any device on top of whenever a tag was pushed.
    - https://docs.docker.com/docker-hub/repos/manage/webhooks/

**Verification**
- **GitHub** verifies each delivery through a signature. It computes an HMAC-SHA256 of the payload with the webhook's given secret, and that is sent through the `X-Hub-Signature-256` header. The receiver compares the two, and if they match, it proves that the sender knew the secret.

- **DockerHub** does not sign payloads. There's no secret, so it can't prove that it came from where it wanted it from.

**Which should be used**
Since timing of the event isn't really a problem, **GitHub** should be used as it sign's payloads and can be a far more secure system than using **DockerHub**. I also find it way easier to test with GitHub, since it has a redeliver button and I don't have to keep tagging things over and over again to see functionality.

---