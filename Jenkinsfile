pipeline {
    agent any
    
    environment {
        AWS_REGION = 'ap-south-1'
        ECR_REGISTRY = '123456789.dkr.ecr.ap-south-1.amazonaws.com'
        CLUSTER_NAME = 'prod-cluster'      // Change per Jenkinsfile
        NAMESPACE = 'prod-spring-app'      // Change per Jenkinsfile
        IMAGE_TAG = "${BUILD_NUMBER}"
        IMAGE_NAME = "${ECR_REGISTRY}/spring-app:${IMAGE_TAG}"
    }
    
    tools {
        maven 'maven-3.9'
        jdk 'jdk-17'
        helm 'helm'
    }
    
    options {
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timestamps()
    }
    
    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }
        
        stage('Maven Build') {
            steps {
                dir('java-source-code') {
                    sh 'mvn clean package -DskipTests'
                }
            }
            post {
                always {
                    archiveArtifacts artifacts: 'java-source-code/target/*.jar', allowEmptyArchive: true
                }
            }
        }
        
        stage('SonarQube Analysis') {
            steps {
                withSonarQubeEnv('SonarQube') {
                    dir('java-source-code') {
                        sh 'mvn sonar:sonar -Dsonar.projectKey=spring-app'
                    }
                }
            }
        }
        
        stage('Docker Build') {
            steps {
                dir('java-source-code') {
                    sh """
                        docker build -t spring-app:${IMAGE_TAG} .
                    """
                }
            }
        }
        
        stage('Push to ECR') {
            steps {
                sh """
                    aws ecr get-login-password --region ${AWS_REGION} | \
                    docker login --username AWS --password-stdin ${ECR_REGISTRY}
                    
                    docker tag spring-app:${IMAGE_TAG} ${IMAGE_NAME}
                    docker push ${IMAGE_NAME}
                """
            }
        }
        
        stage('Deploy to EKS') {
            steps {
                sh """
                    aws eks update-kubeconfig --region ${AWS_REGION} --name ${CLUSTER_NAME}
                    
                    # Ensure namespace exists
                    kubectl create namespace ${NAMESPACE} --dry-run=client -o yaml | kubectl apply -f -
                    
                    # Helm deploy with --set override (Production Standard)
                    helm upgrade --install spring-app helm-charts/myapp \
                      --namespace ${NAMESPACE} \
                      --values helm-charts/myapp/values.yaml \
                      --set image.repository=${ECR_REGISTRY}/spring-app \
                      --set image.tag=${IMAGE_TAG} \
                      --atomic \
                      --timeout 5m \
                      --wait \
                      --history-max 10
                """
            }
        }
        
        stage('Verify Deployment') {
            steps {
                sh """
                    kubectl rollout status deployment/spring-app -n ${NAMESPACE} --timeout=120s
                    
                    echo "✅ Pods status:"
                    kubectl get pods -n ${NAMESPACE} -l app.kubernetes.io/name=spring-app -o wide
                    
                    echo "✅ Helm release info:"
                    helm list -n ${NAMESPACE}
                """
            }
        }
    }
    
    post {
        success {
            echo "🎉 SUCCESS: Deployed ${IMAGE_NAME} to ${NAMESPACE}"
            echo "   Check Helm history: helm history spring-app -n ${NAMESPACE}"
        }
        failure {
            echo "❌ FAILURE: Pipeline failed - check logs above"
        }
        always {
            cleanWs()
        }
    }
}
