pipeline {
    agent any
    tools {
        maven 'maven'
        jdk 'jdk21'
    }
    environment {
        BACKEND_IMAGE   = "bank-backend"
        IMAGE_TAG       = "latest"
        FRONTEND_IMAGE  = "bank-frontend"
        AWS_REGION  = "us-east-1"
        ECR_REGISTRY = "175157388210.dkr.ecr.us-east-1.amazonaws.com"
        BACKEND_FULL = "${ECR_REGISTRY}/${BACKEND_IMAGE}:${IMAGE_TAG}"
        FRONTEND_FULL = "${ECR_REGISTRY}/${FRONTEND_IMAGE}:${IMAGE_TAG}"

    }

    stages {
        stage ('CheckOut from Git') {
            steps {
                git branch: 'prod', url:'https://github.com/bkrrajmali/bankapp.git'
            }
        }

        stage ('Maven Compile') {
            steps {
                echo "This is Maven Compile Stage"
                dir('backend') {
                    sh 'mvn -B compile'
                }
            }
        }
      stage ('Maven Test') {
            steps {
                echo "This is Maven test Stage"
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
    stage ('Frontend Test') {
            steps {
                echo "This is Frontend NODEJS  Test Stage"
                dir('frontend') {
                   sh 'npm install'
                   sh 'npm test'
                }
            }
        }
    stage ('File System Scan By Trivy') {
            steps {
                echo "Trivy Scan Started"
                sh 'trivy fs --format table --output trivy-fs-report.txt  --severity HIGH,CRITICAL .'
            }
        post {
        always {
            archiveArtifacts artifacts: 'trivy-fs-report.txt', allowEmptyArchive: true
        }
      }
    }
   stage (' Sonar Analysis and Quality Gate') {
    environment {
        SCANNER_HOME = tool 'sonarscanner'
    }
    steps {
        withSonarQubeEnv('sonarserver') { // Name configured in Jenkins System Config
                    sh '''
                      $SCANNER_HOME/bin/sonar-scanner \
                          -Dsonar.organization=bkrrajmali \
                          -Dsonar.projectKey=bkrrajmali_novabank \
                          -Dsonar.projectName=novabank \
                          -Dsonar.sources=backend/src/main/java,frontend/server.js,frontend/public \
                          -Dsonar.test=backend/src/test/java \
                          -Dsonar.java.binaries=backend/target/classes \
                          -Dsonar.exclusions=**/node_modules/**,**/trivy-*.txt \
                          -Dsonar.qualitygate.wait=true \
                          -Dsonar.qualitygate.timeout=60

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
     stage ('Docker Build'){
        steps {
            echo "Docker Build Started"
            sh '''
                    docker build --pull -t ${BACKEND_IMAGE}:${IMAGE_TAG} backend
                    docker build --pull -t ${FRONTEND_IMAGE}:${IMAGE_TAG} frontend
                '''
        }
      }
      stage ('Image scan by Trivy') {
        steps {
            echo "trivy scan started"
            sh '''
                for IMAGE in ${BACKEND_IMAGE}:${IMAGE_TAG} ${FRONTEND_IMAGE}:${IMAGE_TAG}; do
                trivy image --no-progress --severity HIGH,CRITICAL --exit-code 0 $IMAGE
                done
             '''
        }
      }
     stage('AWS login to ECR') {
        steps {
              withCredentials([[ $class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-cred']]){
                echo "AWS ECR Login Started"
                sh '''
                aws ecr get-login-password --region $AWS_REGION | \
                docker login --username AWS --password-stdin $ECR_REGISTRY
                '''
        }
      }
     }
     stage ('Docker PUSH to ECR'){
        steps {
            echo "Docker Push Started"
            sh '''
            docker tag ${BACKEND_IMAGE}:${IMAGE_TAG} $BACKEND_FULL
            docker tag ${FRONTEND_IMAGE}:${IMAGE_TAG} $FRONTEND_FULL
            docker push $BACKEND_FULL
            docker push $FRONTEND_FULL
            '''
         }
     }
     stage ('Kubernetes Deployment') {
        environment {
            EKS_CLUSTER ="demoeks"
            K8S_NAMESPACE="bank"
        }
        steps {
         withCredentials([[ $class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-cred']]){
            script {
                echo "AWS Login to EKS Started" 
                sh 'aws eks update-kubeconfig --region $AWS_REGION --name $EKS_CLUSTER'
                echo "Namespace and deployment in progress"
                sh '''
                kubectl apply -f k8s-simple/ns.yaml
                kubectl apply -f k8s-simple/secret.yaml
                kubectl apply -f k8s-simple/backend.yaml
                kubectl apply -f k8s-simple/frontend.yaml
                '''
            }
         }
      }
    }
    }
}