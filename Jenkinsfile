pipeline {
    environment {
        AWS_ACCESS_KEY_ID = credentials('AWS_ACCESS_KEY_ID')
        AWS_SECRET_ACCESS_KEY = credentials('AWS_SECRET_ACCESS_KEY')
        AWS_REGION = "ap-south-1"
        ECR_REGISTRY = "123456789.dkr.ecr.ap-south-1.amazonaws.com"
        CLUSTER_NAME = "spring-boot-cluster"
        NAMESPACE = "spring-boot-app"
    }
    
    agent {
        label 'worker'
    }
    
    tools {
        maven "maven"
        helm "helm"
    }
    
    stages {
        stage("Clone Code") {
            steps {
                checkout scm
            }
        }
        
        stage("Build with Maven") {
            steps {
                dir('java-source-code') {
                    sh 'mvn clean package -DskipTests'
                }
            }
        }
        
        stage("Unit Tests") {
            steps {
                dir('java-source-code') {
                    sh 'mvn test'
                }
            }
            post {
                always {
                    junit 'java-source-code/target/surefire-reports/*.xml'
                }
            }
        }
        
        stage("Build Docker Image") {
            steps {
                dir('java-source-code') {
                    sh '''
                    docker build -t spring-boot-app:latest .
                    docker tag spring-boot-app:latest ${ECR_REGISTRY}/spring-boot-app:${BUILD_NUMBER}
                    '''
                }
            }
        }
        
        stage("Push to ECR") {
            steps {
                script {
                    sh """
                    aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${ECR_REGISTRY}
                    docker push ${ECR_REGISTRY}/spring-boot-app:${BUILD_NUMBER}
                    """
                }
            }
        }
        
        stage("Helm Lint") {
            steps {
                dir('helm-charts/myapp') {
                    sh 'helm lint .'
                }
            }
        }
        
        stage("Deploy to EKS with Helm") {
            steps {
                script {
                    sh """
                    aws eks update-kubeconfig --region ${AWS_REGION} --name ${CLUSTER_NAME}
                    kubectl create namespace ${NAMESPACE} --dry-run=client -o yaml | kubectl apply -f -
                    
                    helm upgrade --install spring-boot-app helm-charts/myapp \
                      --namespace ${NAMESPACE} \
                      --set image.repository=${ECR_REGISTRY}/spring-boot-app \
                      --set image.tag=${BUILD_NUMBER} \
                      --set ingress.hosts[0].host=spring-app-${BUILD_NUMBER}.devops-demo.com \
                      --atomic --timeout 10m --wait
                    """
                }
            }
        }
        
        stage("Smoke Tests") {
            steps {
                script {
                    sh """
                    kubectl rollout status deployment/spring-boot-app -n ${NAMESPACE} --timeout=300s
                    echo "Application deployed successfully!"
                    """
                }
            }
        }
    }
    
    post {
        always {
            echo "Pipeline execution completed"
        }
        success {
            echo "✅ Application deployed successfully to EKS!"
        }
        failure {
            echo "❌ Pipeline failed - check logs above"
            script {
                sh """
                helm rollback spring-boot-app 0 -n ${NAMESPACE} || echo "Rollback not available"
                """
            }
        }
    }
}
