Here you go—drop this in your repo as `README.md`:

---

# Jenkins Exercises — Node.js + Docker + GitLab CI/CD

A simple Node.js app packaged as a Docker image and delivered via a **GitLab CI/CD** pipeline that:

1. **Bumps the app version** (`npm version minor --no-git-tag-version`),
2. **Runs tests**,
3. **Builds & pushes** a versioned Docker image to the **GitLab Container Registry**, and
4. Offers a **manual deploy** job to pull/run the new image on a remote server (droplet).

---

## Repo Structure

```
.
├── app
│   ├── images/
│   ├── index.html
│   ├── package-lock.json
│   ├── package.json
│   ├── server.js
│   └── server.test.js
├── Dockerfile
└── README.md
```

* App code lives in `app/`.
* `Dockerfile` is at the repo root and copies `app/` into the image.

---

## Prerequisites

* Node.js (optional for local dev)
* Docker (for local container builds)
* GitLab project with:

  * **Container Registry** enabled
  * CI/CD variables configured (see below)

---

## Local Development

Install dependencies and run tests:

```bash
cd app/
npm ci
npm test
```

Run the app locally:

```bash
npm start
# defaults to PORT=3000; open http://localhost:3000
```

---

## Build & Run with Docker (locally)

```bash
# Build (uses Dockerfile at repo root)
docker build -t my-node-app:dev .

# Run
docker run --rm -p 3000:3000 my-node-app:dev
# open http://localhost:3000
```

---

## CI/CD Pipeline (GitLab)

The pipeline has 4 stages:

1. **increment_version**

   * Runs `npm version minor --no-git-tag-version` in `app/`
   * Commits the updated `package.json` back to the same branch
   * Exposes the new `VERSION` via a dotenv artifact (`version.env`)

2. **test**

   * Installs deps and runs tests in `app/`

3. **build**

   * Logs in to GitLab Container Registry
   * Builds the image and tags it as:

     * `$CI_REGISTRY_IMAGE:$VERSION`
     * `$CI_REGISTRY_IMAGE:latest`
   * Pushes both tags

4. **deploy** (manual)

   * SSHes into your droplet
   * Pulls the new image, replaces the running container, and maps `:80` → app port (`3000`)

### Required CI/CD Variables

Set these in **Settings → CI/CD → Variables**:

| Key               | Example / Notes                                                                   |
| ----------------- | --------------------------------------------------------------------------------- |
| `CI_PUSH_TOKEN`   | Project Access Token with **write_repository**. Not Protected (unless branch is). |
| `EMAIL`           | Your email for the version-bump commit (e.g., `you@example.com`).                 |
| `SSH_PRIVATE_KEY` | Private key used by the deploy job to SSH to droplet (masked).                    |
| `DROPLET_HOST`    | IP or hostname of the server you deploy to.                                       |
| `DROPLET_USER`    | `root` or `ubuntu` (match your server).                                           |

> GitLab provides these automatically in jobs: `CI_REGISTRY`, `CI_REGISTRY_USER`, `CI_REGISTRY_PASSWORD`, `CI_REGISTRY_IMAGE`, `CI_COMMIT_REF_NAME`.

### Triggering the Pipeline

* Any push to the branch runs **increment_version → test → build** automatically.
* Start **deploy_to_server** manually from the pipeline UI when you’re ready to release.

---

## Deploying Manually (outside CI)

SSH to your server and run:

```bash
docker login $CI_REGISTRY -u "$CI_REGISTRY_USER" -p "$CI_REGISTRY_PASSWORD"
docker pull $CI_REGISTRY_IMAGE:<VERSION>
docker rm -f my-node-app || true
docker run -d --name my-node-app -p 80:3000 --restart unless-stopped $CI_REGISTRY_IMAGE:<VERSION>
docker ps --filter "name=my-node-app"
```

Replace `<VERSION>` with the version printed in the pipeline logs (or visible under Container Registry tags).

---

## Versioning Model

* The **increment_version** job updates `app/package.json` using:

  ```bash
  npm version minor --no-git-tag-version
  ```
* The new version is exported as `VERSION` (dotenv) so subsequent jobs (build/push/deploy) use the same tag consistently.

---

## Troubleshooting

* **Pipeline shows “skipped”**: ensure your most recent commit message **does not** contain `[skip ci]`.
* **Auth error on `git push` in increment job**: confirm `CI_PUSH_TOKEN` exists, is not expired, and is **visible to this branch** (uncheck “Protected” unless the branch is protected).
* **Docker can’t connect to daemon in build stage**: make sure these variables are set in the pipeline (already included in YAML):

  ```
  DOCKER_HOST=tcp://docker:2375
  DOCKER_TLS_CERTDIR=""
  ```
* **Image builds but push fails**: ensure you logged into **GitLab Container Registry** in the build job and that you’re pushing the **same repo/tag** you built (`$CI_REGISTRY_IMAGE:$VERSION`).

---

## Make It Yours

* Add real tests in `app/server.test.js` (Jest or your preferred framework).
* Harden the `Dockerfile` (non-root user, healthcheck, smaller base).
* Add environments (staging/production) and approvals.
* Use GitLab **includes** to share pipeline templates across repos.

---

## License

MIT (or your choice).
