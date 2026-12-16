
pipeline {
    agent any

    tools {
        maven 'maven'
        jdk 'jdk21'
    }

    // AWS ECR Configuration
    environment {
        AWS_REGION = 'us-east-1'
        ECR_REGISTRY = '426499248959.dkr.ecr.us-east-1.amazonaws.com'
        BACKEND_REPO = 'demoeks-backend'
        FRONTEND_REPO = 'demoeks-frontend'
        IMAGE_TAG = "${BUILD_NUMBER}"
    }

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
    }

    stages {

        // Stage 1: Git Checkout
        stage('CheckOut from Git') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/prashanthvenukonti/bankapp.git'
            }
        }

        // Stage 2: Maven Compile
        stage('Maven Compile') {
            steps {
                echo 'This is Maven Compile Stage'
                dir('backend') {
                    sh 'mvn -B compile'
                }
            }
        }

        // Stage 3: Maven Test
        stage('Maven Test') {
            steps {
                echo 'This is Maven Test Stage'
                dir('backend') {
                    sh 'mvn -B test'
                }
            }
            post {
                always {
                    junit '**/target/surefire-reports/*.xml'
                }
            }
        }

        // Stage 4: Frontend Test
        stage('Frontend Test') {
            steps {
                echo 'This is Frontend NODEJS Test Stage'
                dir('frontend') {
                    sh 'npm install'
                    sh 'npm test'
                }
            }
        }

        // Stage 5: Trivy File System Scan
        stage('File System Scan By Trivy') {
            steps {
                echo 'Trivy Scan Started'
                sh 'trivy fs --format table --output trivy-fs-report.txt --severity HIGH,CRITICAL .'
            }
            post {
                always {
                    archiveArtifacts artifacts: 'trivy-fs-report.txt',
                                     allowEmptyArchive: true
                }
            }
        }

        // Stage 6: SonarCloud Analysis
        stage('Sonar Analysis and Quality Gate') {
            environment {
                SCANNER_HOME = tool 'sonarscanner'
            }
            steps {
                withSonarQubeEnv('sonarserver') {
                    sh '''
                        "$SCANNER_HOME/bin/sonar-scanner" \\
                            -Dsonar.organization=prashanthvenukonti \\
                            -Dsonar.projectKey=prashanthvenukonti_novabank \\
                            -Dsonar.projectName=novabank \\
                            -Dsonar.sources=backend/src/main/java \\
                            -Dsonar.tests=backend/src/test/java \\
                            -Dsonar.java.binaries=backend/target/classes \\
                            -Dsonar.java.test.binaries=backend/target/test-classes \\
                            -Dsonar.junit.reportPaths=backend/target/surefire-reports \\
                            -Dsonar.sourceEncoding=UTF-8 \\
                            -Dsonar.qualitygate.wait=true \\
                            -Dsonar.qualitygate.timeout=300
                    '''
                }
            }
        }

        // Stage 7: Maven Package
        stage('Maven Package') {
            steps {
                echo 'This is Maven Package Stage'
                dir('backend') {
                    sh 'mvn -B package -DskipTests'
                }
            }
        }

        // Stage 8: Docker Build
        stage('Docker Build') {
            steps {
                echo 'Building Backend Docker Image'

                sh '''
                    docker build \\
                        -t "$ECR_REGISTRY/$BACKEND_REPO:$IMAGE_TAG" \\
                        ./backend
                '''

                echo 'Building Frontend Docker Image'

                sh '''
                    docker build \\
                        -t "$ECR_REGISTRY/$FRONTEND_REPO:$IMAGE_TAG" \\
                        ./frontend
                '''
            }
        }

        // Stage 9: Docker Image Scan By Trivy
        stage('Docker Image Scan By Trivy') {
            steps {
                echo 'Scanning Backend Docker Image'

                sh '''
                    trivy image \\
                        --severity HIGH,CRITICAL \\
                        --format table \\
                        --output trivy-backend-report.txt \\
                        "$ECR_REGISTRY/$BACKEND_REPO:$IMAGE_TAG"
                '''

                echo 'Scanning Frontend Docker Image'

                sh '''
                    trivy image \\
                        --severity HIGH,CRITICAL \\
                        --format table \\
                        --output trivy-frontend-report.txt \\
                        "$ECR_REGISTRY/$FRONTEND_REPO:$IMAGE_TAG"
                '''
            }

            post {
                always {
                    archiveArtifacts artifacts: 'trivy-*-report.txt',
                                     allowEmptyArchive: true
                }
            }
        }

        // Stage 10: Push Docker Images to AWS ECR
        stage('Push Docker Images to AWS ECR') {
            steps {
                echo 'Authenticating with AWS ECR using IAM Role'

                sh '''#!/bin/bash
                    set -euo pipefail

                    export DOCKER_CONFIG="$(mktemp -d)"
                    trap 'rm -rf "$DOCKER_CONFIG"' EXIT

                    aws ecr get-login-password --region "$AWS_REGION" |
                        docker login --username AWS \
                        --password-stdin "$ECR_REGISTRY"

                    echo "Pushing Backend Docker Image"

                    docker push "$ECR_REGISTRY/$BACKEND_REPO:$IMAGE_TAG"

                    echo "Pushing Frontend Docker Image"

                    docker push "$ECR_REGISTRY/$FRONTEND_REPO:$IMAGE_TAG"

                    echo "Both Docker Images Pushed Successfully"
                '''
            }
        }
    }

    // Pipeline Result
    post {
        success {
            echo 'BankApp CI Pipeline Completed Successfully'
        }

        failure {
            echo 'BankApp CI Pipeline Failed'
        }

        always {
            echo 'Pipeline Execution Completed'
        }
    }
}
