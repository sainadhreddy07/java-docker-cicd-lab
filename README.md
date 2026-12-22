# Java + Docker + CI/CD Lab

A small Spring Boot REST API used to understand how a Java application is built,
packaged, containerized, and delivered through GitHub Actions or Azure DevOps.

The lab intentionally uses a tiny application. The goal is to understand the
delivery workflow, not to learn Java programming in depth.

## 0. What is included?

```text
java-docker-cicd-lab/
├── .github/workflows/java-docker-ci.yml  # GitHub Actions pipeline
├── src/
│   ├── main/java/com/example/hello/
│   │   ├── HelloApiApplication.java      # Application entry point
│   │   └── HelloController.java          # HTTP endpoints
│   ├── main/resources/application.properties
│   └── test/java/com/example/hello/
│       └── HelloControllerTest.java      # Automated tests
├── .dockerignore
├── .gitignore
├── Dockerfile                            # Multi-stage image build
├── azure-pipelines.yml                   # Azure DevOps pipeline
├── compose.yaml
└── pom.xml                               # Maven project/build definition
```

## 1. Prerequisites

For the local build:
- Docker Desktop, running with Linux containers.
- JDK 17.
- Apache Maven 3.9 or later.
- Git (only needed for the CI pipeline steps).

Check the installations in PowerShell:

```powershell
java -version
mvn -version
docker version
docker compose version
```

You do not need to install Java or Maven on your Windows machine to perform
the Docker multi-stage build in Step 5. Docker downloads the build and runtime
images and performs the Java build inside the build container.

## 2. Understand the Java files

- `pom.xml`: Maven's project manifest. It declares the project version,
  Java version, dependencies, and build plugins.
- `HelloApiApplication.java`: starts the Spring Boot application.
- `HelloController.java`: exposes two HTTP GET endpoints:
  - `/` returns a JSON welcome response.
  - `/api/health` returns `{"status":"UP"}`.
- `application.properties`: configures the port and message. Environment
  variables can override these values.
- `HelloControllerTest.java`: automated tests that make HTTP requests to the
  application in a test context.

You only need to recognize these files and their roles for this lab.

## 3. Build and test the application on your machine

Open PowerShell in the project root (the directory containing `pom.xml`).

```powershell
mvn clean package
```

What happens:
1. Maven reads `pom.xml`.
2. Maven downloads required libraries (dependencies).
3. It compiles `src/main/java`.
4. It compiles and runs tests under `src/test/java`.
5. It packages the application as a JAR.

Expected output file:

```text
target/hello-api-1.0.0.jar
```

Run the JAR:

```powershell
java -jar target/hello-api-1.0.0.jar
```

In another PowerShell window, test the endpoints:

```powershell
Invoke-RestMethod http://localhost:8080/
Invoke-RestMethod http://localhost:8080/api/health
```

Stop the application with `Ctrl+C`.

Useful Maven lifecycle commands:

```powershell
mvn compile
mvn test
mvn package
mvn verify
mvn clean
```

For this project, `mvn clean verify` is the preferred CI command. `clean`
removes the previous `target` directory; `verify` runs the earlier lifecycle
phases, including compilation, tests and packaging, and performs verification.

## 4. Build and run with Docker Compose

From the project root:

```powershell
docker compose up --build -d
docker compose ps
docker compose logs -f hello-api
```

Test the running container:

```powershell
Invoke-RestMethod http://localhost:8080/
Invoke-RestMethod http://localhost:8080/api/health
```

Change the response message without changing Java code:

```powershell
docker compose down
```

Edit `APP_MESSAGE` in `compose.yaml`, then run:

```powershell
docker compose up --build -d
```

Stop and remove the container/network:

```powershell
docker compose down
```

## 5. Build and run the image directly

The Dockerfile uses a **multi-stage build**:
- Build stage: Maven + JDK compile, test and package the source.
- Runtime stage: a Java 17 JRE runs the resulting JAR.
- The final image does not contain the source tree or Maven build environment.

Build:

```powershell
docker build -t hello-api:1.0.0 .
```

List the image:

```powershell
docker image ls hello-api
```

Run in the foreground:

```powershell
docker run --rm -p 8080:8080 hello-api:1.0.0
```

Open another terminal and test the endpoints. Stop with `Ctrl+C`.

Run in the background:

```powershell
docker run -d --name hello-api -p 8080:8080 `
  -e APP_MESSAGE="Hello from a background container" `
  hello-api:1.0.0
```

Inspect it:

```powershell
docker ps
docker logs hello-api
docker inspect hello-api
```

Remove it:

```powershell
docker rm -f hello-api
```

## 6. Push the image to Docker Hub manually

1. Create a Docker Hub repository named `hello-api`.
2. Create a Docker Hub access token. Use the token instead of your account password.
3. Sign in:

```powershell
docker login
```

4. Tag the local image. Replace `YOUR_DOCKERHUB_USERNAME`:

```powershell
docker tag hello-api:1.0.0 YOUR_DOCKERHUB_USERNAME/hello-api:1.0.0
```

5. Push it:

```powershell
docker push YOUR_DOCKERHUB_USERNAME/hello-api:1.0.0
```

6. To test pulling the published image, remove the local tagged copy and pull it again:

```powershell
docker pull YOUR_DOCKERHUB_USERNAME/hello-api:1.0.0
docker run --rm -p 8080:8080 YOUR_DOCKERHUB_USERNAME/hello-api:1.0.0
```

Do not put registry credentials in the Dockerfile, source code, or Git repository.

## 7. GitHub Actions pipeline

The workflow is `.github/workflows/java-docker-ci.yml`.

It has two jobs:

**build-test**
- Checks out the repository.
- Sets up Java 17.
- Uses Maven to run `mvn clean verify`.
- Uploads the generated JAR as a workflow artifact.

**docker-publish**
- Runs only after `build-test` succeeds.
- Runs only for a push to `main`, not for pull requests.
- Logs in to Docker Hub using GitHub Actions secrets.
- Builds and pushes the Docker image with `latest` and a short commit-SHA tag.

Setup:
1. Push this project to a GitHub repository.
2. In the GitHub repository, open **Settings → Secrets and variables → Actions**.
3. Add:
   - `DOCKERHUB_USERNAME`: your Docker Hub username.
   - `DOCKERHUB_TOKEN`: your Docker Hub access token.
4. Check that the workflow file is present on the `main` branch.
5. Push a commit to `main` or open a pull request targeting `main`.
6. Open the repository's **Actions** tab and inspect the run.

A pull request runs the build and tests. A push to `main` runs build/tests and,
if successful, publishes the image.

## 8. Azure DevOps pipeline

The file `azure-pipelines.yml` provides an equivalent Azure Pipelines example.

Before running it:
1. Push the project to an Azure Repos Git repository, or connect the GitHub repository to Azure Pipelines.
2. In Azure DevOps, open **Project settings → Service connections**.
3. Create a **Docker Registry** service connection for Docker Hub.
4. Name it exactly `dockerhub-connection` (or change the YAML variable).
5. Replace `REPLACE_WITH_DOCKERHUB_USERNAME` in `azure-pipelines.yml`.
6. Create a pipeline pointing to this YAML file.
7. Run it and inspect the Maven and Docker task logs.

The YAML builds and tests the Java application, publishes the JAR as a pipeline
artifact, and builds/pushes the image on `main`.

Note: Azure DevOps task availability and organization policies can vary. If
your organization uses a different Docker service-connection name, update the
`dockerRegistryServiceConnection` variable accordingly.

## 9. Commands to remember

| Command | Purpose |
|---|---|
| `mvn clean verify` | Compile, test and package the Java application |
| `java -jar target/hello-api-1.0.0.jar` | Run the packaged JAR |
| `docker build -t hello-api:1.0.0 .` | Build a Docker image |
| `docker run -p 8080:8080 hello-api:1.0.0` | Run a container |
| `docker ps` | List running containers |
| `docker logs <container>` | View container logs |
| `docker compose up --build -d` | Build and start Compose services |
| `docker compose down` | Stop and remove Compose resources |
| `docker push <image>:<tag>` | Push an image to a registry |

## 10. What you should be able to explain after this lab

1. What is the difference between Java source code, a JAR file and a Docker image?
2. What role does `pom.xml` play?
3. What does Maven do when `mvn clean verify` runs?
4. Why does the Dockerfile have two `FROM` instructions?
5. Why does the final image use a JRE rather than a full JDK/Maven image?
6. What is the purpose of a container registry?
7. Why should CI run tests before publishing an image?
8. Why should registry credentials be stored as pipeline secrets/service connections?

## Important scope note

This is a learning/demo application, not a production reference architecture. A
production service would need additional work such as dependency/security
scanning, image signing, non-root runtime hardening, resource limits, secrets
management, observability, vulnerability patching, and deployment/rollback
controls. The pipeline examples also use illustrative action/task versions;
review and pin dependencies according to your organization's standards.
