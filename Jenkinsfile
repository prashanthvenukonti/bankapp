pipeline {
    agent any

    tools {
        maven 'maven'
        jdk 'jdk21'
    }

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
        timeout(time: 45, unit: 'MINUTES')
    }

    stages {
        stage('CheckOut from Git') {
            steps {
                git branch: 'main', url: 'https://github.com/prashanthvenukonti/bankapp.git'
            }
        }
        stage('Maven Compile') {
            steps {
                dir('backend') { sh 'mvn -B compile' }
            }
        }
        stage('Maven Test') {
            steps {
                dir('backend') { sh 'mvn -B test' }
            }
            post {
                always { junit '**/target/surefire-reports/*.xml' }
            }
        }
        stage('Frontend Test') {
            steps {
                dir('frontend') {
                    sh 'npm install'
                    sh 'npm test'
                }
            }
        }
        stage('File System Scan By Trivy') {
            steps {
                sh 'trivy fs --format table --output trivy-fs-report.txt --severity HIGH,CRITICAL .'
            }
            post {
                always { archiveArtifacts artifacts: 'trivy-fs-report.txt', allowEmptyArchive: true }
            }
        }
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
        stage('Maven Package') {
            steps {
                dir('backend') { sh 'mvn -B package -DskipTests' }
            }
        }
        stage('Docker Build') {
            steps {
                sh '''
                    docker build -t "$ECR_REGISTRY/$BACKEND_REPO:$IMAGE_TAG" backend
                    docker build -t "$ECR_REGISTRY/$FRONTEND_REPO:$IMAGE_TAG" frontend
                '''
            }
        }
        stage('Docker Image Scan By Trivy') {
            steps {
                sh '''
                    trivy image --severity HIGH,CRITICAL --format table --output trivy-backend-report.txt "$ECR_REGISTRY/$BACKEND_REPO:$IMAGE_TAG"
                    trivy image --severity HIGH,CRITICAL --format table --output trivy-frontend-report.txt "$ECR_REGISTRY/$FRONTEND_REPO:$IMAGE_TAG"
                '''
            }
            post {
                always { archiveArtifacts artifacts: 'trivy-*-report.txt', allowEmptyArchive: true }
            }
        }
        stage('Push Docker Images to AWS ECR') {
            steps {
                sh '''#!/bin/bash
set -euo pipefail
umask 077
export DOCKER_CONFIG="$(mktemp -d)"
trap 'rm -rf "$DOCKER_CONFIG"' EXIT
aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$ECR_REGISTRY"
docker push "$ECR_REGISTRY/$BACKEND_REPO:$IMAGE_TAG"
docker push "$ECR_REGISTRY/$FRONTEND_REPO:$IMAGE_TAG"
'''
            }
        }
    }
    post {
        success { echo 'BankApp images published to AWS ECR' }
        failure { echo 'BankApp pipeline failed' }
    }
}
