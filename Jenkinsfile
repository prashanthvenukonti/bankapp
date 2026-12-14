
pipeline {
    agent any

    tools {
        maven 'maven'
        jdk 'jdk21'
    }

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 20, unit: 'MINUTES')
    }

    stages {
        stage('CheckOut from Git') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/prashanthvenukonti/bankapp.git'
            }
        }

        stage('Maven Compile') {
            steps {
                echo 'This is Maven Compile Stage'
                dir('backend') {
                    sh 'mvn -B compile'
                }
            }
        }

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

        stage('Frontend Test') {
            steps {
                echo 'This is Frontend NODEJS Test Stage'
                dir('frontend') {
                    sh 'npm install'
                    sh 'npm test'
                }
            }
        }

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

        stage('Sonar Analysis and Quality Gate') {
            environment {
                SCANNER_HOME = tool 'sonarscanner'
            }
            steps {
                withSonarQubeEnv('sonarserver') {
                    sh '''
                        "$SCANNER_HOME/bin/sonar-scanner" \
                            -Dsonar.organization=prashanthvenukonti \
                            -Dsonar.projectKey=prashanthvenukonti_novabank \
                            -Dsonar.projectName=novabank \
                            -Dsonar.sources=backend/src/main/java \
                            -Dsonar.tests=backend/src/test/java \
                            -Dsonar.java.binaries=backend/target/classes \
                            -Dsonar.java.test.binaries=backend/target/test-classes \
                            -Dsonar.junit.reportPaths=backend/target/surefire-reports \
                            -Dsonar.sourceEncoding=UTF-8 \
                            -Dsonar.qualitygate.wait=true \
                            -Dsonar.qualitygate.timeout=300
                    '''
                }
            }
        }
        stage ('Maven Package') {
            steps {
                echo "This is Maven Package Stage"
                dir('backend') {
                    sh 'mvn -B package -DskipTests'
                }
            }
        }
    }
}
