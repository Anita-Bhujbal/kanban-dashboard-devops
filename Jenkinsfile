
pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
    }

    environment {
        DOCKER_IMAGE = 'anitabhujbal/kanban-dashboard'
        DOCKER_CREDENTIALS = 'dockerhub-creds'

        APP_CONTAINER = 'kanban-dashboard'
        APP_PORT = '8081'
    }

    stages {

        // 1. Checkout source code
        stage('Checkout Source') {
            steps {
                checkout scm

                script {
                    def gitSha = sh(
                        script: 'git rev-parse --short=7 HEAD',
                        returnStdout: true
                    ).trim()

                    env.GIT_SHA = gitSha
                    env.IMAGE_TAG = "${env.BUILD_NUMBER}-${gitSha}"

                    echo "Git commit: ${gitSha}"
                    echo "Docker image tag: ${env.IMAGE_TAG}"
                }
            }
        }

        // 2. Install dependencies
        stage('Install Dependencies') {
            steps {
                sh 'npm ci'
            }
        }

        // 3. Run lint
        stage('Lint') {
            steps {
                sh 'npm run lint'
            }
        }

        // 4. Build React application
        stage('Build Application') {
            steps {
                sh 'npm run build'
            }
        }

        // 5. Build Docker image
        stage('Build Docker Image') {
            steps {
                sh '''
                    echo "Building Docker image: ${DOCKER_IMAGE}:${IMAGE_TAG}"

                    docker build \
                        -t ${DOCKER_IMAGE}:${IMAGE_TAG} .
                '''
            }
        }

        // 6. Scan Docker image using Trivy
        stage('Security Scan - Trivy') {
            steps {
                sh '''
                    docker run --rm \
                        -v /var/run/docker.sock:/var/run/docker.sock \
                        aquasec/trivy:latest image \
                        --scanners vuln \
                        --severity HIGH,CRITICAL \
                        --exit-code 1 \
                        ${DOCKER_IMAGE}:${IMAGE_TAG}
                '''
            }
        }

        // 7. Push image to Docker Hub
        stage('Push to Docker Hub') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_TOKEN'
                    )
                ]) {
                    sh '''
                        set +x

                        trap 'docker logout >/dev/null 2>&1 || true' EXIT

                        echo "$DOCKER_TOKEN" | docker login \
                            -u "$DOCKER_USER" \
                            --password-stdin

                        docker push ${DOCKER_IMAGE}:${IMAGE_TAG}
                    '''
                }
            }
        }

        // 8. Deploy application to EC2
        stage('Deploy to EC2') {
            steps {
                script {
                    // Capture currently running image before deployment
                    env.PREVIOUS_IMAGE = sh(
                        script: """
                            docker inspect ${APP_CONTAINER} \
                                --format='{{.Config.Image}}' 2>/dev/null || true
                        """,
                        returnStdout: true
                    ).trim()

                    echo "Previous image: ${env.PREVIOUS_IMAGE ?: 'None'}"

                    // Mark deployment as attempted
                    env.DEPLOY_ATTEMPTED = 'true'

                    sh '''
                        docker rm -f ${APP_CONTAINER} || true

                        docker run -d \
                            --name ${APP_CONTAINER} \
                            --memory=256m \
                            --cpus=0.50 \
                            -p ${APP_PORT}:8080 \
                            --restart unless-stopped \
                            ${DOCKER_IMAGE}:${IMAGE_TAG}
                    '''
                }
            }
        }

        // 9. Verify application health
        stage('Health Check') {
            steps {
                sh '''
                    echo "Checking application health..."

                    for i in $(seq 1 12); do

                        STATUS=$(docker inspect ${APP_CONTAINER} \
                            --format='{{.State.Health.Status}}' 2>/dev/null || true)

                        if [ "$STATUS" = "healthy" ]; then

                            if curl --fail --silent \
                                http://localhost:${APP_PORT}/ > /dev/null; then

                                echo "Application is healthy!"
                                exit 0
                            fi
                        fi

                        echo "Waiting for application... ($i/12)"
                        sleep 10
                    done

                    echo "Application health check failed!"

                    docker logs ${APP_CONTAINER} || true

                    exit 1
                '''
            }
        }
    }

    // Post-build actions
    post {

        success {
            echo "=================================="
            echo "PIPELINE SUCCESSFUL!"
            echo "Image: ${DOCKER_IMAGE}:${env.IMAGE_TAG}"
            echo "Git commit: ${env.GIT_SHA}"
            echo "Application deployed successfully."
            echo "=================================="
        }

        failure {
            echo "Pipeline failed. Checking rollback..."

            script {
                if (env.DEPLOY_ATTEMPTED == 'true') {

                    if (env.PREVIOUS_IMAGE?.trim()) {

                        echo "Restoring previous image: ${env.PREVIOUS_IMAGE}"

                        sh '''
                            docker rm -f ${APP_CONTAINER} || true

                            docker run -d \
                                --name ${APP_CONTAINER} \
                                --memory=256m \
                                --cpus=0.50 \
                                -p ${APP_PORT}:8080 \
                                --restart unless-stopped \
                                ${PREVIOUS_IMAGE}
                        '''

                        // Verify restored application
                        sh '''
                            for i in $(seq 1 12); do

                                STATUS=$(docker inspect ${APP_CONTAINER} \
                                    --format='{{.State.Health.Status}}' 2>/dev/null || true)

                                if [ "$STATUS" = "healthy" ] && \
                                   curl --fail --silent \
                                   http://localhost:${APP_PORT}/ > /dev/null; then

                                    echo "Rollback successful. Previous application is healthy."
                                    exit 0
                                fi

                                sleep 10
                            done

                            echo "Rollback attempted, but restored application is not healthy."
                            docker logs ${APP_CONTAINER} || true
                            exit 1
                        '''

                    } else {
                        echo "No previous image available. Rollback cannot be performed."
                    }

                } else {
                    echo "Deployment was not attempted. Rollback not required."
                }
            }
        }

        always {
            echo "Jenkins pipeline execution finished."
        }
    }
}

