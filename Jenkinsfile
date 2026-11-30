
pipeline {
    agent any

    environment {
        DOCKER_IMAGE = 'anitabhujbal/kanban-dashboard'
        DOCKER_CREDENTIALS = 'dockerhub-creds'

        APP_CONTAINER = 'kanban-dashboard'
        APP_PORT = '8081'

        IMAGE_TAG = ''
        GIT_SHA = ''
        PREVIOUS_IMAGE = ''
        DEPLOY_ATTEMPTED = 'false'
    }

    stages {

        stage('Checkout Source') {
            steps {
                checkout scm

                script {
                    env.GIT_SHA = sh(
                        script: 'git rev-parse --short=7 HEAD',
                        returnStdout: true
                    ).trim()

                    env.IMAGE_TAG = "${BUILD_NUMBER}-${env.GIT_SHA}"

                    echo "Git commit: ${env.GIT_SHA}"
                    echo "Docker image tag: ${env.IMAGE_TAG}"
                }
            }
        }

        stage('Install Dependencies') {
            steps {
                sh 'npm ci'
            }
        }

        stage('Lint') {
            steps {
                sh 'npm run lint'
            }
        }

        stage('Build Application') {
            steps {
                sh 'npm run build'
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                    docker build \
                        -t ${DOCKER_IMAGE}:${IMAGE_TAG} .
                '''
            }
        }

        stage('Security Scan') {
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

        stage('Login and Push to Registry') {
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

        stage('Deploy to EC2') {
            steps {
                script {
                    // Remember the currently deployed image for rollback.
                    env.PREVIOUS_IMAGE = sh(
                        script: """
                            docker inspect ${APP_CONTAINER} \
                                --format='{{.Config.Image}}' 2>/dev/null || true
                        """,
                        returnStdout: true
                    ).trim()

                    echo "Previously deployed image: ${env.PREVIOUS_IMAGE ?: 'None'}"

                    // Mark deployment as attempted before replacing the container.
                    env.DEPLOY_ATTEMPTED = 'true'

                    sh '''
                        docker rm -f ${APP_CONTAINER} || true

                        docker run -d \
                            --name ${APP_CONTAINER} \
                            -p ${APP_PORT}:8080 \
                            --restart unless-stopped \
                            ${DOCKER_IMAGE}:${IMAGE_TAG}
                    '''
                }
            }
        }

        stage('Health Check') {
            steps {
                sh '''
                    for i in $(seq 1 12); do

                        STATUS=$(docker inspect ${APP_CONTAINER} \
                            --format='{{.State.Health.Status}}' 2>/dev/null || true)

                        if [ "$STATUS" = "healthy" ]; then
                            if curl --fail --silent \
                                http://localhost:${APP_PORT}/ > /dev/null; then

                                echo "Application health check passed!"
                                exit 0
                            fi
                        fi

                        echo "Waiting for application health... ($i/12)"
                        sleep 10
                    done

                    echo "Health check failed!"
                    docker logs ${APP_CONTAINER} || true
                    exit 1
                '''
            }
        }
    }

    post {

        success {
            echo "CI/CD pipeline completed successfully!"
            echo "Deployed image: ${DOCKER_IMAGE}:${IMAGE_TAG}"
        }

        failure {
            echo "Pipeline failed. Checking whether rollback is required..."

            script {
                if (env.DEPLOY_ATTEMPTED == 'true') {

                    if (env.PREVIOUS_IMAGE?.trim()) {

                        echo "Rolling back to: ${env.PREVIOUS_IMAGE}"

                        sh '''
                            docker rm -f ${APP_CONTAINER} || true

                            docker run -d \
                                --name ${APP_CONTAINER} \
                                -p ${APP_PORT}:8080 \
                                --restart unless-stopped \
                                ${PREVIOUS_IMAGE}
                        '''

                        echo "Rollback command executed."
                    } else {
                        echo "No previous application image was available for rollback."
                    }
                } else {
                    echo "Deployment was not attempted. No rollback required."
                }
            }
        }

        always {
            echo "Jenkins pipeline execution finished."
        }
    }
}

